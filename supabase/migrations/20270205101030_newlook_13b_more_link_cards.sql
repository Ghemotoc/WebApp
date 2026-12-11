-- NEWLOOK-13b, part 2: link preview cards for chapters, public spaces and their threads, and the
-- cards that name nothing for private spaces and classes (boards P02, P04 and P07; handover doc
-- "New look: builder handover", bundle NEWLOOK-13b).
--
-- Why: part 1 (20270205101029) draws the story, classic and writer cards. A shared chapter, a
-- public space and a thread in one are the next links people send, and a private space or a class
-- must still show a card, one that names nothing (P07: "Schools, classes, teachers and pupils,
-- private spaces, messages and drafts" never go on a card).
--
-- What it adds:
--   link_cards kinds              chapter, space, thread, private_space, class
--   link_card_fixed_subject()     the one subject ID a card that names nothing has in each
--                                 language (private_space and class are drawn once a language)
--   link_card_*_details()         what each new card may show, by the P07 rules
--   triggers                      chapters, stories, profiles, spaces, forum_threads and
--                                 moderated_items mark the new cards due
--   get_link_preview()            a chapter's link gets the chapter's card (the story's until it
--                                 is drawn, and always for a classic's chapter)
--   space_search_head()           takes a thread number too, and adds `card`: the space's or the
--                                 thread's card, or the no-name card for a private space or class
--
-- Left out on purpose: a classic's chapters (thousands of them; their links show the classic's
-- card) and threads in the staff-run forums (their names are translated per language; a
-- follow-up), and the passage card (a reader picks any passage, so it would have to be drawn on
-- each visit, which P07 rules out). docs/board-fixes.md has a row for each.

/* ---------- 1. The new kinds ---------- */

alter table public.link_cards drop constraint link_cards_kind_known;
alter table public.link_cards add constraint link_cards_kind_known
  check (subject_kind in ('story', 'writer', 'chapter', 'space', 'thread', 'private_space', 'class'));

comment on table public.link_cards is
  'kind: platform. One link preview card a story, writer, chapter, public space or thread, plus the no-name cards for private spaces and classes (one a language): the drawn file in the public link-cards bucket, its alt text and whether it is due again (NEWLOOK-13b). Never read by visitors directly: get_link_preview(), profile_search_head() and space_search_head() give the file.';

/**
 * link_card_fixed_subject: the subject ID of a card that names nothing (a private space, a class)
 * in one language. Those cards are the same for every space or class, so each language has one,
 * under a made-up ID worked out from the language (it points at no row).
 * Inputs: 'ro' or 'en'. Returns: the ID. Internal.
 */
create or replace function public.link_card_fixed_subject(card_language text)
returns uuid
language sql
immutable
set search_path = ''
as $$
  select md5('link-card-fixed:' || card_language)::uuid;
$$;

revoke all on function public.link_card_fixed_subject(text) from public, anon, authenticated;

/* ---------- 2. What the new cards may show ---------- */

/**
 * link_card_chapter_details: what a chapter's card shows (board P02, sky): the story's title,
 * writer and cover, the chapter's place ("Chapter 15 of 15", "Prologue"), its title, minutes and
 * the genre. Never a word of the chapter's text (P07).
 * Inputs: the chapter's ID.
 * Returns: { kind 'chapter', language, story_title, writer, genre, rating, cover, chapter_kind,
 *   kind_number, last_kind_number, is_poem, title, minutes }, or null when visitors can't open the
 *   chapter, the story has no public preview, or it is a classic (a classic's chapter shares the
 *   classic's card).
 * Internal: link_card_details().
 */
create or replace function public.link_card_chapter_details(target_chapter_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  chapter public.chapters;
  source_chapter public.chapters;
  story_details jsonb;
begin
  -- Step 1: a chapter visitors may open (published, live, not hidden by moderators).
  select * into chapter from public.chapters where chapters.id = target_chapter_id;
  if not found or not public.chapter_is_readable(chapter.id) then
    return null;
  end if;
  -- Step 2: its story by the story card's rules; a classic's chapters get no card of their own.
  story_details := public.link_card_story_details(chapter.story_id);
  if story_details is null or story_details ->> 'kind' <> 'story' then
    return null;
  end if;
  -- Step 3: the chapter's place counts in the first edition, as the reader does (get_chapter()),
  -- so a translated chapter has the same number as the chapter it translates.
  select * into source_chapter from public.chapters
  where chapters.id = coalesce(chapter.translation_of_chapter_id, chapter.id);
  return jsonb_build_object(
    'kind', 'chapter',
    'language', story_details -> 'language',
    'story_title', story_details -> 'title',
    'writer', story_details -> 'writer',
    'genre', story_details -> 'genre',
    'rating', story_details -> 'rating',
    'cover', story_details -> 'cover',
    'chapter_kind', source_chapter.kind,
    'kind_number', case when source_chapter.kind = 'chapter' then
      public.chapter_kind_number_through(source_chapter.story_id, source_chapter.position) end,
    -- CALM-6: "of N" only while the writer has marked a last chapter.
    'last_kind_number', public.story_last_kind_number(source_chapter.story_id),
    'is_poem', chapter.is_poem,
    'title', nullif(btrim(chapter.published_title), ''),
    -- 200 words a minute, at least one, as get_chapter() works it out.
    'minutes', greatest(1, ceil(coalesce(chapter.published_word_count, chapter.word_count)::numeric / 200))::integer);
end;
$$;

revoke all on function public.link_card_chapter_details(uuid) from public, anon, authenticated;

/**
 * link_card_space_details: what a public space's card shows (board P04, green): its name, its
 * description and who may post. Only a fully public space (open, 16 and over, live, not hidden:
 * space_is_searchable(), GROWTH-4) has one; never a member's name.
 * Inputs: the space's ID.
 * Returns: { kind 'space', language, name, line, posting }, or null.
 * Internal: link_card_details().
 */
create or replace function public.link_card_space_details(target_space_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  -- A space has no language of its own; its card is drawn in its owner's interface language.
  select case when public.space_is_searchable(spaces.id) then jsonb_build_object(
      'kind', 'space',
      'language', public.link_card_language(profiles.locale),
      'name', spaces.name,
      'line', nullif(btrim(spaces.description), ''),
      'posting', spaces.posting) end
  from public.spaces
  join public.profiles on profiles.id = spaces.user_id
  where spaces.id = target_space_id;
$$;

revoke all on function public.link_card_space_details(uuid) from public, anon, authenticated;

/**
 * link_card_thread_details: what a thread's card shows (board P04, green): its title and its
 * space's name. Never a post's text or who wrote it (P07).
 * Inputs: the thread's ID.
 * Returns: { kind 'thread', language, title, space_name }, or null for a thread outside a fully
 *   public space, deleted or hidden by moderators.
 * Internal: link_card_details().
 */
create or replace function public.link_card_thread_details(target_thread_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case
      when forum_threads.deleted_at is null
        and public.space_is_searchable(spaces.id)
        and not public.is_moderated_away('forum_thread', forum_threads.id)
      then jsonb_build_object(
        'kind', 'thread',
        'language', public.link_card_language(profiles.locale),
        'title', forum_threads.title,
        'space_name', spaces.name) end
  from public.forum_threads
  join public.forums on forums.id = forum_threads.forum_id
  join public.spaces on spaces.id = forums.space_id
  join public.profiles on profiles.id = spaces.user_id
  where forum_threads.id = target_thread_id;
$$;

revoke all on function public.link_card_thread_details(uuid) from public, anon, authenticated;

/**
 * link_card_fixed_details: what a card that names nothing shows: only its kind and language.
 * Inputs: kind ('private_space' or 'class') and subject (link_card_fixed_subject() of 'ro' or
 * 'en'). Returns: { kind, language }, or null for any other subject. Internal.
 */
create or replace function public.link_card_fixed_details(kind text, subject uuid)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case
    when subject = public.link_card_fixed_subject('ro') then jsonb_build_object('kind', kind, 'language', 'ro')
    when subject = public.link_card_fixed_subject('en') then jsonb_build_object('kind', kind, 'language', 'en')
  end;
$$;

revoke all on function public.link_card_fixed_details(text, uuid) from public, anon, authenticated;

/**
 * link_card_details: as in part 1, with the new kinds.
 * Inputs: kind and subject, as in link_cards. Internal: the worker's claim and save.
 */
create or replace function public.link_card_details(kind text, subject uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case kind
    when 'story' then public.link_card_story_details(subject)
    when 'writer' then public.link_card_writer_details(subject)
    when 'chapter' then public.link_card_chapter_details(subject)
    when 'space' then public.link_card_space_details(subject)
    when 'thread' then public.link_card_thread_details(subject)
    when 'private_space' then public.link_card_fixed_details(kind, subject)
    when 'class' then public.link_card_fixed_details(kind, subject)
  end;
$$;

/* ---------- 3. Marking the new cards due ---------- */

/**
 * link_card_mark_story_chapters: every chapter card of a story and of its other language editions
 * is due again. Their details are worked out afresh by the worker's claim, and a card whose
 * details didn't change is only marked done, so this costs no drawing.
 * Inputs: the story's ID. Internal: the triggers below.
 */
create or replace function public.link_card_mark_story_chapters(target_story_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.link_cards set stale = true
  where link_cards.subject_kind = 'chapter' and not link_cards.stale
    and link_cards.subject_id in (
      select chapters.id from public.chapters
      join public.stories on stories.id = chapters.story_id
      where stories.id = target_story_id or stories.edition_of_story_id = target_story_id);
$$;

revoke all on function public.link_card_mark_story_chapters(uuid) from public, anon, authenticated;

/**
 * link_card_mark_story_change: as in part 1, plus the story's chapter cards (they carry its title,
 * writer, genre and cover). Internal: trigger link_card_on_story_change.
 */
create or replace function public.link_card_mark_story_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('story', new.id, new.first_published_at is not null);
  perform public.link_card_mark('writer', new.user_id, new.first_published_at is not null);
  perform public.link_card_mark_story_chapters(new.id);
  return null;
end;
$$;

/**
 * link_card_mark_chapter_change: as in part 1, plus the chapter's own card (made when it is first
 * published, except in a classic) and its siblings' cards, because a chapter published, moved,
 * deleted or marked last changes the others' numbers and their "of N".
 * Internal: trigger link_card_on_chapter_change.
 */
create or replace function public.link_card_mark_chapter_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  may_have_card boolean;
begin
  perform public.link_card_mark('story', new.story_id, false);
  perform public.link_card_mark('writer', new.user_id, false);
  -- A classic's chapters share the classic's card, so they get no row (there are thousands).
  may_have_card := new.status = 'published' and new.deleted_at is null and not exists (
    select 1 from public.stories
    where stories.id = new.story_id and stories.classic_author_id is not null);
  perform public.link_card_mark('chapter', new.id, may_have_card);
  perform public.link_card_mark_story_chapters(new.story_id);
  return null;
end;
$$;

drop trigger link_card_on_chapter_change on public.chapters;
create trigger link_card_on_chapter_change
  after insert or update of status, deleted_at, published_title, position, kind, is_last, is_poem,
    published_word_count, own_rating on public.chapters
  for each row execute function public.link_card_mark_chapter_change();

/**
 * link_card_mark_profile_change: as in part 1, plus the chapter cards of the writer's stories
 * (they carry the byline). Internal: trigger link_card_on_profile_change.
 */
create or replace function public.link_card_mark_profile_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('writer', new.id, false);
  update public.link_cards set stale = true
  where not link_cards.stale
    and ((link_cards.subject_kind = 'story'
          and link_cards.subject_id in (select stories.id from public.stories where stories.user_id = new.id))
      or (link_cards.subject_kind = 'chapter'
          and link_cards.subject_id in (select chapters.id from public.chapters where chapters.user_id = new.id)));
  return null;
end;
$$;

/**
 * link_card_mark_space_threads: every thread card of a space is due again, and a space that is
 * fully public gets a card for each of its live threads (a space that turns public).
 * Inputs: the space's ID. Internal: the triggers below.
 */
create or replace function public.link_card_mark_space_threads(target_space_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.link_cards set stale = true
  where link_cards.subject_kind = 'thread' and not link_cards.stale
    and link_cards.subject_id in (
      select forum_threads.id from public.forum_threads
      join public.forums on forums.id = forum_threads.forum_id
      where forums.space_id = target_space_id);
  if public.space_is_searchable(target_space_id) then
    insert into public.link_cards (subject_kind, subject_id)
    select 'thread', forum_threads.id from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id
    where forums.space_id = target_space_id and forum_threads.deleted_at is null
    on conflict on constraint link_cards_one_per_subject do nothing;
  end if;
end;
$$;

revoke all on function public.link_card_mark_space_threads(uuid) from public, anon, authenticated;

/**
 * link_card_mark_space_change: a space renamed, described again, opened, closed, deleted or handed
 * over changes its card and its threads' cards. Internal: trigger link_card_on_space_change.
 */
create or replace function public.link_card_mark_space_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('space', new.id, public.space_is_searchable(new.id));
  perform public.link_card_mark_space_threads(new.id);
  return null;
end;
$$;

revoke all on function public.link_card_mark_space_change() from public, anon, authenticated;

create trigger link_card_on_space_change
  after insert or update of name, description, kind, age_group, readers, posting, deleted_at,
    archived_at, user_id on public.spaces
  for each row execute function public.link_card_mark_space_change();

/**
 * link_card_mark_thread_change: a thread started, renamed or deleted changes its card; a thread
 * in a fully public space gets one. Internal: trigger link_card_on_thread_change.
 */
create or replace function public.link_card_mark_thread_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('thread', new.id, new.deleted_at is null and exists (
    select 1 from public.forums
    where forums.id = new.forum_id and forums.space_id is not null
      and public.space_is_searchable(forums.space_id)));
  return null;
end;
$$;

revoke all on function public.link_card_mark_thread_change() from public, anon, authenticated;

create trigger link_card_on_thread_change
  after insert or update of title, deleted_at on public.forum_threads
  for each row execute function public.link_card_mark_thread_change();

/**
 * link_card_mark_moderation_change: as in part 1, plus chapters, spaces and threads: hidden,
 * removed or restored by moderators, each loses or gets back its card on the next run.
 * Internal: trigger link_card_on_moderation_change.
 */
create or replace function public.link_card_mark_moderation_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed public.moderated_items;
begin
  changed := coalesce(new, old);
  if changed.item_type = 'story' then
    perform public.link_card_mark('story', changed.item_id, false);
    perform public.link_card_mark_story_chapters(changed.item_id);
  elsif changed.item_type = 'profile' then
    perform public.link_card_mark('writer', changed.item_id, false);
  elsif changed.item_type = 'chapter' then
    perform public.link_card_mark('chapter', changed.item_id, false);
  elsif changed.item_type = 'space' then
    perform public.link_card_mark('space', changed.item_id, false);
    perform public.link_card_mark_space_threads(changed.item_id);
  elsif changed.item_type = 'forum_thread' then
    perform public.link_card_mark('thread', changed.item_id, false);
  end if;
  return null;
end;
$$;

/* ---------- 4. Pointing pages at the new cards ---------- */

/**
 * get_link_preview: as in part 1, plus a chapter's own card for a chapter's link (board P02, sky);
 * the story's card until the chapter's is drawn, and always for a classic's chapter.
 * Who calls it: server/link-preview.ts and the app's story page and reader.
 */
create or replace function public.get_link_preview(story_slug text, chapter_code text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', story.rating,
    'language_code', story.language_code,
    'hides_text', story.rating in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    'is_listed', story.visibility = 'public',
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end)
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- 13b-2: a chapter's link shows its own card (board P02, sky); a classic's chapter, or a
    -- chapter whose card isn't drawn yet, the story's.
    'card', case
      when chapter.id is not null then coalesce(public.link_card_of('chapter', chapter.id),
                                                public.link_card_of('story', story.id))
      else public.link_card_of('story', story.id) end);
end;
$$;
comment on function public.get_link_preview(text, text) is
  'S1-E4-04, S1-E11-36, CALM-9s, NEWLOOK-13b: a story''s public details and drawn link card (a chapter''s own card for a chapter''s link) for link previews, search tags and the story footer, the same for every rating; never the user ID, an age or chapter text.';

/**
 * space_search_head: as in GROWTH-4 (whether a space's pages may be listed), plus `card` for its
 * link previews (NEWLOOK-13b, board P04): a fully public space's card, or its thread's card when
 * the address names a thread (the space's until that is drawn); a private space or class gets the
 * card that names nothing, in Romanian (a space's address carries no language, and the interface
 * opens in Romanian for everyone, decided 17 Oct 2026). A space moderators hid, or none, gets no
 * card.
 * Inputs: wanted_slug (the space's slug), wanted_thread_number (a thread's number in the space's
 *   forum, or null for the space's own pages).
 * Returns: { indexable, card: { path, alt } or null }.
 * Who calls it: server/space-head.ts, for /spaces/<slug>… and /forums/space-<slug>/<number>.
 */
drop function public.space_search_head(text);
create or replace function public.space_search_head(wanted_slug text, wanted_thread_number bigint default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  space public.spaces;
  is_searchable boolean;
  card jsonb;
begin
  -- Step 1: the live space behind the slug; none has no card and stays out of search.
  select * into space from public.spaces
  where spaces.slug = wanted_slug and spaces.deleted_at is null
  limit 1;
  if not found then
    return jsonb_build_object('indexable', false, 'card', null);
  end if;
  is_searchable := public.space_is_searchable(space.id);
  -- Step 2: a fully public space: the thread's card, else the space's.
  if is_searchable then
    if wanted_thread_number is not null then
      select public.link_card_of('thread', forum_threads.id) into card
      from public.forum_threads
      join public.forums on forums.id = forum_threads.forum_id
      where forums.space_id = space.id and forum_threads.thread_number = wanted_thread_number
        and forum_threads.deleted_at is null
      limit 1;
    end if;
    card := coalesce(card, public.link_card_of('space', space.id));
  -- Step 3: any other live space: the card that names nothing (P07).
  elsif not public.is_moderated_away('space', space.id) then
    card := public.link_card_of(
      case when space.kind = 'class' then 'class' else 'private_space' end,
      public.link_card_fixed_subject('ro'));
  end if;
  return jsonb_build_object('indexable', is_searchable, 'card', card);
end;
$$;

comment on function public.space_search_head(text, bigint) is
  'Whether a space''s pages may be listed by search engines, and the link card its links show (the space''s or thread''s, or one that names nothing for a private space or class), by slug (GROWTH-4, NEWLOOK-13b).';
revoke all on function public.space_search_head(text, bigint) from public;
grant execute on function public.space_search_head(text, bigint) to anon, authenticated;

/* ---------- 5. The cards that exist today ---------- */

-- Every chapter visitors may open in a member's story, every fully public space and each of its
-- live threads, and the two cards that name nothing in Romanian and English get a card, due at
-- once; the worker draws them a batch at a time (link_card_worker_claim() skips the ones whose
-- details say "no card" without drawing).
insert into public.link_cards (subject_kind, subject_id)
select 'chapter', chapters.id from public.chapters
join public.stories on stories.id = chapters.story_id
where chapters.status = 'published' and chapters.deleted_at is null
  and stories.deleted_at is null and stories.first_published_at is not null
  and stories.classic_author_id is null
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select 'space', spaces.id from public.spaces
where public.space_is_searchable(spaces.id)
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select 'thread', forum_threads.id from public.forum_threads
join public.forums on forums.id = forum_threads.forum_id
where forums.space_id is not null and forum_threads.deleted_at is null
  and public.space_is_searchable(forums.space_id)
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select fixed.kind, public.link_card_fixed_subject(fixed.card_language)
from (values ('private_space'), ('class')) as fixed_kinds (kind)
cross join (values ('ro'), ('en')) as fixed_languages (card_language)
cross join lateral (select fixed_kinds.kind, fixed_languages.card_language) as fixed
on conflict on constraint link_cards_one_per_subject do nothing;
