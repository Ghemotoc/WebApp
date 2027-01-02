/*
 * Migration: a writer can put up to three paragraphs of a story into "Guess the title" on the home
 * page (story S1-E11-114; asked by Robert, 25 Dec 2026; privacy rules by Vera and legal rules by
 * Laura, 25 Dec 2026). Built switched off: the flag guess_game_members turns it on.
 *
 * How it works: in Story settings the writer picks the paragraphs, sees how each looks and presses
 * "Show in the game". That press is the yes, for this story and these paragraphs only. The home page
 * asks for a member's paragraph only when a visitor presses "Another one", so member words are never
 * in the page that search engines read.
 *
 * What it adds:
 *   1. the flag guess_game_members (off);
 *   2. the table guess_game_picks: which paragraphs, and the date of the yes. Never the words: the
 *      paragraph is read from the published chapter each time, so an edited or deleted one is gone;
 *   3. guess_game_writer_fits(), guess_game_story_fits(), guess_game_paragraphs(): the rules, each
 *      written once and asked by everything below;
 *   4. my_guess_game(), my_guess_game_paragraphs(), save_my_guess_game_picks() and
 *      stop_my_guess_game(): the writer's side;
 *   5. game_passage(): the next paragraph of the game, a classic's or a member's;
 *   6. the table's rows in account_deletion_rules() and data_export_tables().
 * What it leaves alone: landing_passage() and pick_classic_passage(), which the first page and the
 *   apps use, still answer with classics only.
 * Who calls it: src/features/website/api/landingPassage.ts and src/features/writing/api/guessGame.ts.
 * Personal data: the link between a writer, a story and the date of the yes (docs/retention.md).
 */

/* ---------- 1. The switch ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('guess_game_members', false, true,
   'While on, an adult writer can put paragraphs of a story into Guess the title on the home page (S1-E11-114). Turn it on only after the Privacy notice has its line, Vera has said yes and Robert has seen the writer''s page.')
on conflict (key) do nothing;

/* ---------- 2. The table ---------- */

create table public.guess_game_picks (
  id uuid primary key default gen_random_uuid(),
  -- The writer who said yes.
  user_id uuid not null references public.profiles (id) on delete cascade,
  story_id uuid not null references public.stories (id) on delete cascade,
  chapter_id uuid not null references public.chapters (id) on delete cascade,
  -- paragraph_key_of() the words as the game shows them, so a changed paragraph no longer matches.
  paragraph_key text not null,
  -- When the writer said yes to this paragraph. The download of a member's data sorts by this name.
  created_at timestamptz not null default now(),
  constraint guess_game_picks_key_shape check (paragraph_key ~ '^[0-9a-f]{32}$'),
  constraint guess_game_picks_once unique (story_id, chapter_id, paragraph_key)
);

comment on table public.guess_game_picks is
  'kind: user_action
The paragraphs a writer agreed to show in Guess the title, and when (S1-E11-114). Holds a fingerprint of the paragraph, never its words. Personal data: the link between a writer, a story and the yes.';
comment on column public.guess_game_picks.paragraph_key is
  'A fingerprint of the paragraph (paragraph_key_of()); when the writer changes the paragraph, nothing matches it and it leaves the game.';

create index guess_game_picks_by_writer on public.guess_game_picks (user_id);
create index guess_game_picks_by_chapter on public.guess_game_picks (chapter_id);
create trigger guess_game_picks_refuse_user_id_change
  before update on public.guess_game_picks
  for each row execute function public.refuse_user_id_change();
alter table public.guess_game_picks enable row level security;

/** guess_game_picks_select_own: a writer reads the own picks; writes go through the functions below. */
create policy guess_game_picks_select_own
  on public.guess_game_picks for select to authenticated
  using (user_id = (select auth.uid()));
comment on policy guess_game_picks_select_own on public.guess_game_picks is
  'Allows a writer to read which of their own paragraphs are in the game and since when; nobody else can (S1-E11-114).';
grant select on public.guess_game_picks to authenticated;

/* ---------- 3. The rules ---------- */

/**
 * guess_game_writer_fits: whether a writer's own words may be in the game.
 * Input: person_id. Returns: true only for an adult with an active account. The age is read now, not
 * when the writer said yes, so a corrected age, a ban or a suspension counts at once. "Suggest me to
 * others" is not asked: the yes of this game is its own (Vera and Laura, 25 Dec 2026).
 */
create function public.guess_game_writer_fits(person_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.age_band_of(person_id) = '18_plus'
    and public.account_state(person_id) = 'active'
    and not public.is_classics_account(person_id);
$$;
comment on function public.guess_game_writer_fits(uuid) is
  'Internal: whether a writer''s own words may be in Guess the title: an adult with an active account, checked each time (S1-E11-114).';
revoke all on function public.guess_game_writer_fits(uuid) from public, anon, authenticated;

/**
 * guess_game_is_under_review: whether an open case or an open appeal is about a story or a chapter.
 * Inputs: the kind and the ID. Returns: true while one is open, so a reported text leaves the game
 * until staff decide.
 */
create function public.guess_game_is_under_review(item_kind public.reportable_type, target_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.cases
    where cases.item_type = item_kind and cases.item_id = target_id
      and (cases.status = 'open'
           or exists (select 1 from public.statements_of_reasons
                      join public.appeals on appeals.statement_id = statements_of_reasons.id
                      where statements_of_reasons.case_id = cases.id and appeals.status = 'open')));
$$;
comment on function public.guess_game_is_under_review(public.reportable_type, uuid) is
  'Internal: whether an open report case or appeal is about this story or chapter; while it is, the text stays out of Guess the title (S1-E11-114).';
revoke all on function public.guess_game_is_under_review(public.reportable_type, uuid) from public, anon, authenticated;

/**
 * guess_game_story_fits: whether a member's story may be in the game, whoever is looking.
 * Input: target (the story's row). Returns: true only when the writer fits and the story is public,
 * published, rated All ages or 13+, limited to no class, app or country, not hidden, removed or under
 * review, and not in a genre or with a tag that staff keep out of the game (the same lists as for
 * classics).
 */
create function public.guess_game_story_fits(target public.stories)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.deleted_at is null
    and target.classic_author_id is null
    and target.visibility = 'public'
    and target.first_published_at is not null
    and target.rating in ('all_ages', '13_plus')
    and target.title_hidden_at is null
    and not target.class_only
    and not target.is_app_only
    and cardinality(target.hidden_in_countries) = 0
    and not target.genre_slugs && coalesce(
      (select array_agg(item.slug)
       from jsonb_array_elements_text(public.setting_value('guess_game_hidden_genres')) as item (slug)), '{}')
    and not exists (
      select 1
      from jsonb_array_elements_text(public.setting_value('guess_game_hidden_tags')) as item (name)
      join public.tags on tags.normalised_name = public.normalise_tag(item.name)
      join public.story_tags on story_tags.tag_id = tags.id
      where story_tags.story_id = target.id)
    and not public.is_moderated_away('story', target.id)
    and not public.guess_game_is_under_review('story', target.id)
    and public.guess_game_writer_fits(target.user_id);
$$;
comment on function public.guess_game_story_fits(public.stories) is
  'Internal: the one rule for a member''s story in Guess the title, the same for every visitor: public, All ages or 13+, no limits, not hidden or under review, by an adult with an active account (S1-E11-114).';
revoke all on function public.guess_game_story_fits(public.stories) from public, anon, authenticated;

/**
 * guess_game_chapter_fits: whether a published chapter of a fitting story may be quoted.
 * Input: target (the chapter's row). Returns: true when it is published, rated 13+ at most, not
 * hidden, removed or under review, and its title isn't one of Notes, Preface and the like.
 */
create function public.guess_game_chapter_fits(target public.chapters)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.status = 'published'
    and target.deleted_at is null
    and coalesce(target.own_rating, 'all_ages') in ('all_ages', '13_plus')
    and not exists (
      select 1
      from jsonb_array_elements_text(public.setting_value('guess_game_hidden_chapters')) as item (word)
      where public.words_between_spaces(item.word) ~ '[[:alnum:]]'
        and strpos(public.words_between_spaces(target.published_title), public.words_between_spaces(item.word)) > 0)
    and not public.is_moderated_away('chapter', target.id)
    and not public.guess_game_is_under_review('chapter', target.id);
$$;
comment on function public.guess_game_chapter_fits(public.chapters) is
  'Internal: whether a member''s chapter may be quoted in Guess the title: published, 13+ at most, part of the story itself, not hidden or under review (S1-E11-114).';
revoke all on function public.guess_game_chapter_fits(public.chapters) from public, anon, authenticated;

/**
 * guess_game_paragraphs: the paragraphs of one chapter that the game could show, in reading order.
 * Inputs: the story's and the chapter's rows. Returns: place, the paragraph's fingerprint and its words,
 * unchanged. Left out: a paragraph that is too short or too long, doesn't read alone, names the story
 * or the writer (pen name or username), or is more than one tenth of the whole story (Laura, 25 Dec
 * 2026), so a short poem never appears.
 */
create function public.guess_game_paragraphs(story public.stories, chapter public.chapters)
returns table (place bigint, paragraph_key text, passage text)
language sql
stable
security definer
set search_path = ''
as $$
  with writer as (
    select profiles.handle, public.display_name(profiles.handle, profiles.pen_name) as shown_name
    from public.profiles where profiles.id = story.user_id
  ),
  whole as (
    select coalesce(sum(chapters.published_word_count), 0) as words
    from public.chapters
    where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
  )
  select distinct on (public.paragraph_key_of(found.passage))
    found.place, public.paragraph_key_of(found.passage), found.passage
  from public.landing_paragraphs(chapter.published_body, chapter.layout in ('poem', 'play')) as found
  cross join writer
  cross join whole
  where array_length(regexp_split_to_array(btrim(found.passage), '\s+'), 1) * 10 <= whole.words
    and public.passage_reads_alone(found.passage, story.title, writer.shown_name, chapter.layout = 'poem')
    and strpos(public.words_between_spaces(found.passage), public.words_between_spaces(writer.shown_name)) = 0
    and strpos(public.words_between_spaces(found.passage), public.words_between_spaces(writer.handle)) = 0
  order by public.paragraph_key_of(found.passage), found.place;
$$;
comment on function public.guess_game_paragraphs(public.stories, public.chapters) is
  'Internal: the paragraphs of a chapter that Guess the title could show, word for word: each reads alone, names neither story nor writer, and is at most one tenth of the story (S1-E11-114).';
revoke all on function public.guess_game_paragraphs(public.stories, public.chapters) from public, anon, authenticated;

/**
 * guess_game_picks_now: the picked paragraphs of one story that are still in its chapters.
 * Input: story (its row). Returns: the chapter, the fingerprint, the words as they are now and the
 * date of the yes. A pick whose paragraph changed gives no row. It doesn't ask whether the story itself
 * fits; the callers do.
 */
create function public.guess_game_picks_now(story public.stories)
returns table (chapter_id uuid, chapter_code text, chapter_title text, chapter_position integer, place bigint,
  paragraph_key text, passage text, agreed_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select chapters.id, chapters.code, coalesce(chapters.published_title, ''), chapters.position, found.place,
    found.paragraph_key, found.passage, picks.created_at
  from public.guess_game_picks as picks
  join public.chapters on chapters.id = picks.chapter_id
  cross join lateral public.guess_game_paragraphs(story, chapters) as found
  where picks.story_id = story.id
    -- A yes counts only from the story's own writer.
    and picks.user_id = story.user_id
    and found.paragraph_key = picks.paragraph_key
    and public.guess_game_chapter_fits(chapters);
$$;
comment on function public.guess_game_picks_now(public.stories) is
  'Internal: the paragraphs a writer agreed to that are still in the story word for word, read from the chapters now (S1-E11-114).';
revoke all on function public.guess_game_picks_now(public.stories) from public, anon, authenticated;

/* ---------- 4. The writer's side ---------- */

/**
 * my_guess_game: what the writer's settings row and page need to know about one own story.
 * Input: story_slug. Returns: null when the choice isn't there for the caller (the switch is off, not
 *   their story, not an adult with an active account, or a story that can't be in the game and has no
 *   picks); else {state, picked, since, left, chapters, picks}:
 *   state 'ready', 'too_short' (no paragraph fits one tenth yet) or 'not_now' (there are picks, but the
 *   story can't be shown at the moment); picked = how many show now; since = the first yes; left = how
 *   many left because the chapter changed; chapters = those with a paragraph to pick, in order; picks =
 *   the paragraphs picked, with their words.
 * Flow: GuessGameRow and GuessGamePage → useGuessGame → api/guessGame.ts → this function.
 */
create function public.my_guess_game(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  story_fits boolean;
  all_picks integer;
  open_chapters jsonb;
  live_picks jsonb;
begin
  -- Step 1: the switch, the writer and the story.
  select stories.* into story from public.stories
  where stories.slug = story_slug and stories.user_id = (select auth.uid()) and stories.deleted_at is null;
  if story.id is null or not public.is_feature_enabled('guess_game_members')
     or not public.guess_game_writer_fits(story.user_id) then
    return null;
  end if;
  story_fits := public.guess_game_story_fits(story);
  select count(*) into all_picks from public.guess_game_picks where guess_game_picks.story_id = story.id;
  if not story_fits and all_picks = 0 then
    return null;
  end if;
  -- Step 2: the chapters with something to pick, and the picks that are still word for word there.
  select coalesce(jsonb_agg(jsonb_build_object('code', chapters.code, 'title', coalesce(chapters.published_title, ''),
      'position', chapters.position) order by chapters.position), '[]'::jsonb)
  into open_chapters
  from public.chapters
  where chapters.story_id = story.id and story_fits and public.guess_game_chapter_fits(chapters)
    and exists (select 1 from public.guess_game_paragraphs(story, chapters));
  select coalesce(jsonb_agg(jsonb_build_object('chapter_code', now_there.chapter_code,
      'paragraph_key', now_there.paragraph_key, 'passage', now_there.passage)
      order by now_there.chapter_position, now_there.place), '[]'::jsonb)
  into live_picks
  from public.guess_game_picks_now(story) as now_there;
  -- Step 3: the answer.
  return jsonb_build_object(
    'state', case when not story_fits then 'not_now'
                  when open_chapters = '[]'::jsonb then 'too_short'
                  else 'ready' end,
    'picked', case when story_fits then jsonb_array_length(live_picks) else 0 end,
    'since', (select min(guess_game_picks.created_at) from public.guess_game_picks
              where guess_game_picks.story_id = story.id),
    'left', all_picks - jsonb_array_length(live_picks),
    'chapters', open_chapters,
    'picks', live_picks);
end;
$$;
comment on function public.my_guess_game(text) is
  'The caller''s own story in Guess the title: whether it can be there, what shows now and since when. Null when the choice isn''t there for them, writers under 18 included (S1-E11-114).';
revoke all on function public.my_guess_game(text) from public, anon;
grant execute on function public.my_guess_game(text) to authenticated;

/**
 * my_guess_game_paragraphs: the paragraphs of one chapter of an own story that the writer can pick.
 * Inputs: story_slug, chapter_code. Returns: the fingerprint and the words, in reading order; no rows
 *   when the switch is off, or the story, the chapter or the writer doesn't fit.
 * Flow: GuessGamePage → useGuessGame → api/guessGame.ts → this function.
 */
create function public.my_guess_game_paragraphs(story_slug text, chapter_code text)
returns table (paragraph_key text, passage text)
language sql
stable
security definer
set search_path = ''
as $$
  select found.paragraph_key, found.passage
  from public.stories
  join public.chapters on chapters.story_id = stories.id
  cross join lateral public.guess_game_paragraphs(stories, chapters) as found
  where stories.slug = story_slug and stories.user_id = (select auth.uid())
    and chapters.code = my_guess_game_paragraphs.chapter_code
    and public.is_feature_enabled('guess_game_members')
    and public.guess_game_story_fits(stories)
    and public.guess_game_chapter_fits(chapters)
  order by found.place;
$$;
comment on function public.my_guess_game_paragraphs(text, text) is
  'The paragraphs of an own chapter that the writer can pick for Guess the title, in reading order (S1-E11-114).';
revoke all on function public.my_guess_game_paragraphs(text, text) from public, anon;
grant execute on function public.my_guess_game_paragraphs(text, text) to authenticated;

/**
 * save_my_guess_game_picks: the writer's yes ("Show in the game") to one to three paragraphs.
 * Inputs: story_slug; picks, a list of {"chapter_code", "paragraph_key"}. It replaces the story's earlier
 *   picks; a paragraph that stays keeps the date of its first yes.
 * Returns: {"outcome"}: 'ok', 'not_available' (switch off, not their story, or the writer or the story
 *   doesn't fit), 'pick_one_to_three', or 'paragraph_changed' (one is no longer there; nothing is saved).
 * Flow: GuessGamePage → useGuessGame → api/guessGame.ts → this function.
 */
create function public.save_my_guess_game_picks(story_slug text, picks jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  story public.stories;
  wanted integer;
  found_ids jsonb;
begin
  -- Step 1: the writer, the story and the switch. The row lock makes two presses wait for each other.
  select stories.* into story from public.stories
  where stories.slug = story_slug and stories.user_id = (select auth.uid()) and stories.deleted_at is null
  for update;
  if story.id is null or not public.is_feature_enabled('guess_game_members')
     or not public.guess_game_story_fits(story) then
    return jsonb_build_object('outcome', 'not_available');
  end if;
  -- Step 2: one to three different paragraphs. The type is asked first and alone: the order of the
  -- parts of an "or" isn't promised, and counting something that isn't a list is an error.
  if jsonb_typeof(picks) is distinct from 'array' then
    return jsonb_build_object('outcome', 'pick_one_to_three');
  end if;
  select count(distinct (item ->> 'chapter_code', item ->> 'paragraph_key')) into wanted
  from jsonb_array_elements(picks) as item;
  if wanted not between 1 and 3 then
    return jsonb_build_object('outcome', 'pick_one_to_three');
  end if;
  -- Step 3: each must be one the game could show right now.
  select coalesce(jsonb_agg(distinct jsonb_build_object('chapter_id', chapters.id, 'paragraph_key', found.paragraph_key)), '[]')
  into found_ids
  from jsonb_array_elements(picks) as item
  join public.chapters on chapters.code = item ->> 'chapter_code' and chapters.story_id = story.id
  cross join lateral public.guess_game_paragraphs(story, chapters) as found
  where found.paragraph_key = item ->> 'paragraph_key' and public.guess_game_chapter_fits(chapters);
  if jsonb_array_length(found_ids) <> wanted then
    return jsonb_build_object('outcome', 'paragraph_changed');
  end if;
  -- Step 4: the picks left out go, the new ones get today's date.
  delete from public.guess_game_picks
  where guess_game_picks.story_id = story.id
    and not exists (select 1 from jsonb_array_elements(found_ids) as item
                    where item ->> 'chapter_id' = guess_game_picks.chapter_id::text
                      and item ->> 'paragraph_key' = guess_game_picks.paragraph_key);
  insert into public.guess_game_picks (user_id, story_id, chapter_id, paragraph_key)
  select story.user_id, story.id, (item ->> 'chapter_id')::uuid, item ->> 'paragraph_key'
  from jsonb_array_elements(found_ids) as item
  on conflict (story_id, chapter_id, paragraph_key) do nothing;
  return jsonb_build_object('outcome', 'ok');
end;
$$;
comment on function public.save_my_guess_game_picks(text, jsonb) is
  'Saves a writer''s yes to one to three paragraphs of an own story in Guess the title, with the date; only adults with an active account (S1-E11-114; GDPR art. 7).';
revoke all on function public.save_my_guess_game_picks(text, jsonb) from public, anon;
grant execute on function public.save_my_guess_game_picks(text, jsonb) to authenticated;

/**
 * stop_my_guess_game: takes the yes back for one own story ("Stop showing").
 * Input: story_slug. Returns: nothing. It works for every writer at any time, also while the switch is
 *   off or the account can't write: taking a yes back is as easy as giving it (GDPR art. 7(3)).
 * Flow: GuessGameRow → useGuessGame → api/guessGame.ts → this function.
 */
create function public.stop_my_guess_game(story_slug text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.guess_game_picks
  using public.stories
  where stories.id = guess_game_picks.story_id
    and stories.slug = story_slug
    and guess_game_picks.user_id = (select auth.uid());
$$;
comment on function public.stop_my_guess_game(text) is
  'Takes the caller''s own paragraphs of a story out of Guess the title at once; always allowed (S1-E11-114; GDPR art. 7(3)).';
revoke all on function public.stop_my_guess_game(text) from public, anon;
grant execute on function public.stop_my_guess_game(text) to authenticated;

/* ---------- 5. The game ---------- */

/**
 * pick_member_passage: one paragraph that a member agreed to show, for the person looking now.
 * Inputs: wanted_language; skip_slug, the story shown now. Returns: the same shape as
 *   pick_classic_passage(), plus is_member and chapter_id (for the Report button), and with an empty list
 *   of choices, which game_passage() fills; null when nothing fits.
 * Who sees it: rating and blocks, both ways, are asked for the person looking. Every story has the same
 *   chance, however many paragraphs it has.
 */
create function public.pick_member_passage(wanted_language text, skip_slug text)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select jsonb_build_object(
      'passage', picked.passage,
      'story_slug', shuffled.slug,
      'story_title', shuffled.title,
      'author', public.display_name(profiles.handle, profiles.pen_name),
      'chapter_code', picked.chapter_code,
      'chapter_title', picked.chapter_title,
      'chapter_id', picked.chapter_id,
      'is_member', true,
      'choices', '[]'::jsonb)
  from (
    -- Step 1: the stories with a yes, shuffled. "offset 0" keeps Postgres from asking every rule below
    -- of every story before it sorts.
    select stories.* from public.stories
    where stories.language_code = wanted_language
      and stories.slug is distinct from skip_slug
      and exists (select 1 from public.guess_game_picks where guess_game_picks.story_id = stories.id)
    order by random() offset 0
  ) as shuffled
  join public.profiles on profiles.id = shuffled.user_id
  join public.stories as story on story.id = shuffled.id
  -- Step 2: one of its picked paragraphs, read from the chapter now.
  cross join lateral (
    select * from public.guess_game_picks_now(story) order by random() limit 1
  ) as picked
  -- Step 3: the story's rule, then the rule for the person looking.
  where public.guess_game_story_fits(story)
    and public.visitor_may_open_rating(story.rating)
    and not public.is_blocked_with(story.user_id)
  limit 1;
$$;
comment on function public.pick_member_passage(text, text) is
  'Internal: one random paragraph that a member agreed to show in Guess the title, read live and only for somebody who may open the story (S1-E11-114).';
revoke all on function public.pick_member_passage(text, text) from public, anon, authenticated;

/**
 * game_passage: the next paragraph of "Guess the title", after a press on "Another one".
 * Inputs: wanted_language; skip_slug, the story shown now. Returns: the shape of landing_passage(); for a
 *   member's paragraph also is_member and chapter_id. Null when nothing fits.
 * While the switch is on, about half the turns ask for a member's paragraph first. Its two wrong titles
 * come from classics, or one of them from another story with the same yes. Everything else is a classic.
 * Open to visitors, like landing_passage(). The first paragraph of the home page never comes from here,
 * so member words are never in the page that search engines and AI crawlers read (Laura and Vera).
 * Flow: LandingPassagePanel → useLandingPassage → api/landingPassage.ts → this function.
 */
create function public.game_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  classic jsonb := public.pick_classic_passage(wanted_language, skip_slug, false);
  member jsonb;
  other jsonb;
begin
  -- Step 1: a classic, unless the switch is on and the coin says a member.
  if not public.is_feature_enabled('guess_game_members') or (classic is not null and random() < 0.5) then
    return classic;
  end if;
  member := public.pick_member_passage(wanted_language, skip_slug);
  if member is null then
    return classic;
  end if;
  -- Step 2: the wrong titles. Another member's story comes first, then the classics; never a title
  -- that is the same as the right one.
  other := public.pick_member_passage(wanted_language, member ->> 'story_slug');
  return member || jsonb_build_object('choices', (
    -- is_member says whose name it is: a member's name is never translated, a classic's may be a
    -- description ("Anonymous") that the page shows in its own language.
    select jsonb_agg(jsonb_build_object('title', choice.title, 'author', choice.author,
      'is_member', choice.turn = 0) order by random())
    from (
      select member ->> 'story_title' as title, member ->> 'author' as author, 0 as turn
      union all
      (select wrong.title, wrong.author, wrong.turn
       from (select distinct on (given.title) given.title, given.author, given.turn
             from (select other ->> 'story_title', other ->> 'author', 0
                   union all
                   select item ->> 'title', item ->> 'author', 1
                   from jsonb_array_elements(coalesce(classic -> 'choices', '[]'::jsonb)) as item)
               as given (title, author, turn)
             where given.title is not null and given.title <> member ->> 'story_title'
             order by given.title, given.turn) as wrong
       order by wrong.turn, random()
       limit 2)
    ) as choice));
end;
$$;
comment on function public.game_passage(text, text) is
  'The next paragraph of Guess the title: a classic''s, or one a member agreed to show while the switch is on. Open to visitors; asked only after a press on Another one (S1-E11-114).';
revoke all on function public.game_passage(text, text) from public;
grant execute on function public.game_passage(text, text) to anon, authenticated;

/* ---------- 6. The account's deletion and the data copy ---------- */

/** account_deletion_rules: what happens to each table when an account is deleted, as before, with guess_game_picks added (S1-E11-114). */
CREATE OR REPLACE FUNCTION public.account_deletion_rules()
 RETURNS TABLE(table_name text, action text, step integer, why text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('phone_addresses', 'delete', 1, null),
    ('push_outbox', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('first_reader_answers', 'own_step', 0, 'deleted both ways, unless a report holds them (S1-E3-24)'),
    ('first_reader_copies', 'own_step', 0, 'deleted unless a report holds the copy (S1-E3-24)'),
    ('first_readers', 'own_step', 0, 'deleted both ways: whom the person shared with and who shared with them'),
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'earlier versions are deleted with the account, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'kept, shown as "Deleted account" (Robert, 16 Oct 2026, Q47); one the person or staff had already taken down loses its words, unless under an open case'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'kept, its starter shown as "Deleted account" (Q47); one already taken down, with nobody else''s posts, is deleted unless under an open case'),
    ('guess_game_picks', 'delete', 1, null),
    ('historical_document_acceptances', 'delete', 1, null),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('kept_sketches', 'delete', 1, null),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('case_messages', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_goals', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('joined_tag_stories', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$;

/** data_export_tables: which tables go into a member's copy of their data, as before, with guess_game_picks added (S1-E11-114). */
CREATE OR REPLACE FUNCTION public.data_export_tables()
 RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', true, null),
    ('phone_addresses', true, null),
    ('push_outbox', false, 'a notification waiting to be sent, deleted once it left; the notification itself is in the copy'),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('case_messages', true, null),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('first_reader_answers', true, null),
    ('first_reader_copies', true, null),
    ('first_readers', true, null),
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('guess_game_picks', true, null),
    ('historical_document_acceptances', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('kept_sketches', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_hints', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_goals', true, null),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('joined_tag_stories', false, 'which stories had a tag before it was joined into another one; the file lists the tags each story has now'),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$;
