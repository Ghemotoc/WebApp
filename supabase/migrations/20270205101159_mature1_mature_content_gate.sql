/*
 * MATURE-1: the frosted mature-content gate (boards B23 and B23b; Robert approved them on
 * 16 Dec 2026, 18:15 to 18:16 UTC, canvas V1797445144-6e60).
 *
 * The rule: an Adult (18+) work that staff flag as mature content (the Marquis de Sade first)
 * opens behind one question. The page behind it is frosted and the chapters' text is never sent
 * until the reader goes on. A signed-in adult answers once for the account; a visitor who isn't
 * logged in answers on each visit. Where the law asks us to check age first (the countries in the
 * mature_check_countries setting, empty while the list is OPEN), a member passes the Didit age
 * check instead (B23b) and a visitor logs in or joins first. Under-18 accounts never see the
 * gate: an Adult work never opens for them at all (rule 18).
 *
 * What changes:
 * 1. stories.mature_content: staff's flag. It asks only while the story is rated Adult, so a
 *    lowered rating never leaves a stray gate (and an 18+ rating is what keeps under-18s out).
 * 2. profiles.mature_content_ok_at: when the account answered "I'm 18 or over, open it". Private.
 * 3. setting mature_check_countries: where B23b's age check comes first (OPEN, empty).
 * 4. visitor_said_mature(), mature_gate_for(), confirm_mature_content(): new.
 * 5. get_story_page() adds labels.mature_content and mature_gate; get_chapter() adds mature_gate
 *    and sends no text while it is not null.
 * 6. admin_story_settings_json() and admin_apply_story_settings() carry mature_content, so staff
 *    set it through admin_change_story_settings() with a reason, versioned and audited.
 * Who calls them: the story page and the reader (src/features/reading), MatureGate's button
 * (confirm_mature_content) and the classics loader (scripts/classics/load-classic.sql).
 */

/* ---------- 1 to 3. The flag, the account's answer and the countries ---------- */

alter table public.stories
  add column mature_content boolean not null default false;
comment on column public.stories.mature_content is
  'Mature content (MATURE-1, boards B23 and B23b): set by staff or the classics loader; while the story is Adult (18+) its pages open behind the frosted mature question.';

alter table public.profiles
  add column mature_content_ok_at timestamptz;
comment on column public.profiles.mature_content_ok_at is
  'When this adult account answered "I''m 18 or over, open it" on a mature work (MATURE-1); asked once per account. Private to the member.';

insert into public.settings (key, value, is_public, description) values
  ('mature_check_countries', '[]'::jsonb, false,
   'Countries (ISO 3166, two letters) where a mature work opens only after the Didit age check (MATURE-1, board B23b). Which countries is OPEN, so the list starts empty.')
on conflict (key) do nothing;

/* ---------- 4. The gate ---------- */

/**
 * visitor_said_mature: whether a visitor who isn't logged in answered the mature question during
 * this visit (the X-Visitor-Mature header, which src/lib/visitorMature.ts sends; it is kept in
 * sessionStorage, so a new visit asks again).
 * Returns: true only for a signed-out caller whose request carries X-Visitor-Mature: yes.
 * Where it fits: mature_gate_for().
 */
create function public.visitor_said_mature()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select auth.uid()) is null
    and coalesce(
      nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-visitor-mature', '') = 'yes';
$$;
comment on function public.visitor_said_mature() is
  'Internal: a visitor answered the mature question during this visit (X-Visitor-Mature header; MATURE-1).';
revoke all on function public.visitor_said_mature() from public, anon, authenticated;

/**
 * mature_check_needed_here: whether the reader's country asks for the age check before a mature
 * work opens (board B23b).
 * Returns: true when the country of the connection (else the member's own) is in the
 *   mature_check_countries setting; false while the list is empty or the country is unknown.
 * Where it fits: mature_gate_for() and confirm_mature_content().
 */
create function public.mature_check_needed_here()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.setting_value('mature_check_countries'), '[]'::jsonb)
    ? upper(coalesce(public.viewer_country(), ''));
$$;
comment on function public.mature_check_needed_here() is
  'Internal: the reader''s country asks for the age check before a mature work opens (MATURE-1, board B23b).';
revoke all on function public.mature_check_needed_here() from public, anon, authenticated;

/**
 * mature_gate_for: what the mature gate asks this caller first, for one story.
 * Input: the story row.
 * Returns: null when nothing is asked (not a mature Adult work, the writer, or already answered);
 *   'answer' for the question (B23); 'age_check' for a member who must pass the Didit check first
 *   (B23b); 'log_in' for a visitor where the check is needed (they log in or join first).
 * Where it fits: get_story_page() and get_chapter(). Under-18 accounts never reach it, because an
 * Adult story doesn't open for them.
 */
create function public.mature_gate_for(story public.stories)
returns text
language plpgsql stable security definer set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  needs_check boolean;
  member public.profiles;
begin
  -- Step 1: only a mature work rated Adult asks, and never its own writer.
  if not story.mature_content or story.rating is distinct from '18_plus' then
    return null;
  end if;
  if caller_id is not null and caller_id = story.user_id then
    return null;
  end if;
  needs_check := public.mature_check_needed_here();
  -- Step 2: a visitor answers on each visit; where the check is needed, they log in first.
  if caller_id is null then
    if needs_check then
      return 'log_in';
    end if;
    return case when public.visitor_said_mature() then null else 'answer' end;
  end if;
  -- Step 3: a member passes the age check where it is needed, then answers once for the account.
  select * into member from public.profiles where profiles.id = caller_id;
  if needs_check and member.age_check_result is distinct from '18_or_over' then
    return 'age_check';
  end if;
  return case when member.mature_content_ok_at is null then 'answer' end;
end;
$$;
comment on function public.mature_gate_for(public.stories) is
  'Internal: null, answer, age_check or log_in: what the frosted mature gate asks this caller first (MATURE-1, boards B23 and B23b).';
revoke all on function public.mature_gate_for(public.stories) from public, anon, authenticated;

/**
 * confirm_mature_content: the signed-in adult answers "I'm 18 or over, open it" (board B23). It is
 * kept for the account, so no mature work asks again.
 * Returns nothing.
 * Errors: insufficient_privilege when signed out (hint signed_out), under 18 (hint under_18), or
 *   where the age check comes first and hasn't passed (hint age_check_needed).
 * Where it fits: MatureGate's main button → this → profiles.mature_content_ok_at; the page then
 * asks get_story_page() and get_chapter() again.
 */
create function public.confirm_mature_content()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in adult only (rule 18: an Adult work never opens under 18).
  if caller_id is null then
    raise exception 'Log in to answer for this account.'
      using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  if public.age_band() is distinct from '18_plus' then
    raise exception 'Mature works are for adults only.'
      using errcode = 'insufficient_privilege', hint = 'under_18';
  end if;
  -- Step 2: where the law asks for the age check first, the click alone isn't enough (B23b).
  if public.mature_check_needed_here() and exists (select 1 from public.profiles
       where profiles.id = caller_id and profiles.age_check_result is distinct from '18_or_over') then
    raise exception 'Check your age first.'
      using errcode = 'insufficient_privilege', hint = 'age_check_needed';
  end if;
  -- Step 3: keep the first answer; a second click changes nothing.
  update public.profiles
  set mature_content_ok_at = coalesce(mature_content_ok_at, now()), updated_at = now()
  where profiles.id = caller_id;
end;
$$;
comment on function public.confirm_mature_content() is
  'The signed-in adult answers the mature question once for the account (MATURE-1, board B23).';
revoke all on function public.confirm_mature_content() from public, anon;
grant execute on function public.confirm_mature_content() to authenticated;

/* ---------- 5. The story page and the reader ---------- */

-- 5a. get_story_page(): labels.mature_content and mature_gate (MATURE-1).
CREATE OR REPLACE FUNCTION "public"."get_story_page"("story_slug" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  story public.stories;
  caller_id uuid := (select auth.uid());
  is_owner boolean;
begin
  -- Step 1: the story, if it exists and isn't deleted.
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return null;
  end if;
  is_owner := caller_id is not null and caller_id = story.user_id;
  -- S1-E11-08: a hidden title or cover is masked for readers.
  story := public.story_as_shown(story);

  -- Step 2: readers see it only while a chapter is readable, if their age allows the rating
  -- (rule 18), no moderator hid it and neither side blocks the other (S1-E5-05).
  if not is_owner then
    if not public.story_has_readable_chapter(story.id) then
      return null;
    end if;
    -- CALM-9m: a visitor who isn't logged in also opens an 18+ story's page.
    if not public.visitor_may_open_rating(story.rating) then
      return null;
    end if;
    if public.is_moderated_away('story', story.id) then
      return null;
    end if;
    if public.is_blocked_with(story.user_id) then
      return null;
    end if;
    -- COUNTRY-3: a story hidden in the reader's country (COUNTRY-1) still answers here, so the
    -- book page opens and search engines read it; 'unavailable_here' below tells the page to
    -- refuse the chapters, which get_chapter() refuses anyway.
  end if;

  -- Step 3: the page, with the real author of a classic, else the writer's pen name or
  -- username, and never the user ID.
  return jsonb_build_object(
    'id', story.id,
    'slug', story.slug,
    'title', story.title,
    'blurb', story.blurb,
    'language_code', story.language_code,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'tags', coalesce((
      select jsonb_agg(tags.name order by story_tags.created_at)
      from public.story_tags join public.tags on tags.id = story_tags.tag_id
      -- CMS-1e: readers see only approved tags; a waiting one shows only in the writer's settings.
      where story_tags.story_id = story.id and tags.status = 'approved'), '[]'::jsonb),
    'completion_status', story.completion_status,
    -- CALM-6: "of N" only while a last chapter is marked, and the next scheduled chapter.
    'last_chapter_number', public.story_last_chapter_number(story.id),
    'next_chapter', public.next_chapter_json(story.id),
    'comments_enabled', story.comments_enabled,
    -- CALM-8: the end of a running pause of new comments; null when none runs or it has passed.
    'comments_paused_until', public.running_comment_pause(story),
    'cover', jsonb_build_object('kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'labels', jsonb_build_object('rating', story.rating, 'is_fan_fiction', story.is_fan_fiction,
      'is_parody', story.is_parody, 'deals_with_abuse_or_coercion', story.deals_with_abuse_or_coercion,
      'content_note', story.content_note, 'ai_disclosure', story.ai_disclosure,
      'ai_undisclosed_labelled', story.ai_undisclosed_labelled_at is not null,
      -- MATURE-1: an Adult work staff flagged as mature content (boards B23, B23b).
      'mature_content', story.mature_content and story.rating = '18_plus'),
    -- MATURE-1: null, or what the frosted mature gate asks first: answer, age_check or log_in.
    -- Never for the owner; the chapters' text waits in get_chapter() as well.
    'mature_gate', public.mature_gate_for(story),
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle, 'bio', public.bio_for_caller(profiles),
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id),
    'first_published_at', story.first_published_at,
    'last_chapter_published_at', story.last_chapter_published_at,
    'is_public', public.story_has_readable_chapter(story.id),
    -- TRANSLATE-1a: a reader of a later edition sees every chapter of the story, in order.
    'chapters', case when story.edition_of_story_id is not null and not is_owner
      then public.edition_page_chapters(story.id, story.edition_of_story_id)
      else public.story_page_chapters(story.id, is_owner) end,
    'editions', public.story_editions_json(story),
    'edition', public.story_edition_json(story),
    'is_owner', is_owner,
    -- COUNTRY-3: true when the story is hidden in the reader's country; never for the owner.
    'unavailable_here', not is_owner
      and public.story_hidden_here(story.hidden_in_countries, story.user_id),
    -- GAPS-15: the "In the app only" notice (S1-E3-08), only once the apps exist.
    'app_only', public.story_app_only_applies(story.is_app_only),
    'stats', jsonb_build_object(
      -- BOOKS-B2 (board B01, Robert's "As drawn on the canvas", 24 Nov 2026): the reads total is
      -- public, and the likes are the story's own Likes (story_likes), not its chapters'.
      'reads', public.story_read_total(story.id),
      'likes', public.story_like_total(story.id),
      'comments', public.story_comment_total(story.id))
  );
end;
$$;

-- 5b. get_chapter(): no text while the mature gate asks (MATURE-1).
CREATE OR REPLACE FUNCTION "public"."get_chapter"("story_slug" "text", "chapter_code" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  story public.stories;
  first_edition public.stories;
  chapter public.chapters;
  source_chapter public.chapters;
  source_ids uuid[];
  place integer;
  earlier_place integer;
  kind_number integer;
  story_json jsonb;
  editions_json jsonb;
  text_to_send text;
  teaser_words integer;
  app_only boolean;
  open_to_visitors boolean;
  awaits_adult_answer boolean;
  mature_gate text;
begin
  -- Step 1: the story, if this caller may read it (age, blocks, deleted, moderated).
  select * into story from public.reader_visible_story(story_slug);
  if not found then
    return null;
  end if;
  select * into first_edition from public.stories
  where stories.id = coalesce(story.edition_of_story_id, story.id);

  -- Step 2: the chapter, published and not moderated away. `source_chapter` is the first
  -- edition's chapter it stands for (itself, in a story with one language).
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.story_id = story.id;
  if found and public.chapter_is_readable(chapter.id) then
    select * into source_chapter from public.chapters
    where chapters.id = coalesce(chapter.translation_of_chapter_id, chapter.id);
  elsif story.edition_of_story_id is not null then
    -- A chapter of the first edition asked for under this edition's address: the reader switched
    -- language or followed "next" onto a chapter that may not be translated yet.
    select * into source_chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = first_edition.id;
    if not found or not public.chapter_is_readable(source_chapter.id) then
      return null;
    end if;
    select * into chapter from public.chapters
    where chapters.story_id = story.id and chapters.translation_of_chapter_id = source_chapter.id
      and public.chapter_is_readable(chapters.id);
    if not found then
      chapter := null;
    end if;
  else
    return null;
  end if;

  -- Step 3: its place among the story's chapters readers can open, for "Chapter n of N" and the
  -- arrows. Every edition counts in the first edition's chapters, so the number stays the same
  -- when the reader changes language.
  select array_agg(others.id order by others.position) into source_ids
  from public.chapters as others
  where others.story_id = first_edition.id and public.chapter_is_readable(others.id);
  place := array_position(source_ids, source_chapter.id);
  -- CHAPTER-KINDS: the number readers see counts only the chapters of the kind "chapter", so a
  -- prologue before chapter one leaves chapter one as chapter one. The kind is the first edition's.
  kind_number := case when source_chapter.kind = 'chapter' then (
    select count(*)::integer
    from unnest(source_ids[1:place]) as earlier (source_id)
    join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
    where earlier_chapters.kind = 'chapter') end;

  story_json := jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'language_code', story.language_code,
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle,
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id));

  editions_json := public.story_editions_json(story, source_chapter.id);

  -- Step 4: this edition doesn't have the chapter yet (handoff, "A chapter that isn't translated").
  -- The answer names the original to read instead and the nearest earlier chapter this edition has.
  if chapter.id is null then
    select max(earlier.spot) into earlier_place
    from unnest(source_ids) with ordinality as earlier (source_id, spot)
    where earlier.spot < place and exists (
      select 1 from public.chapters as translations
      where translations.story_id = story.id and translations.translation_of_chapter_id = earlier.source_id
        and public.chapter_is_readable(translations.id));
    return jsonb_build_object(
      'missing_translation', true,
      'story', story_json,
      'number', place,
      -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
      -- "number" stays the place among everything readers can open, for the arrows.
      'kind', source_chapter.kind,
      'kind_number', kind_number,
      'last_kind_number', public.story_last_kind_number(first_edition.id),
      'total', array_length(source_ids, 1),
      'original', jsonb_build_object(
        'slug', first_edition.slug,
        'language_code', first_edition.language_code,
        'code', source_chapter.code,
        'title', source_chapter.published_title),
      -- "Ana Vlad has translated chapters 1 to 4": the unbroken run from chapter one, and the
      -- translator of a classic (a member's story is translated by its writer).
      'translated_through', coalesce((
        select min(gaps.spot) - 1
        from unnest(source_ids) with ordinality as gaps (source_id, spot)
        where not exists (
          select 1 from public.chapters as translations
          where translations.story_id = story.id and translations.translation_of_chapter_id = gaps.source_id
            and public.chapter_is_readable(translations.id))), 0),
      -- CALM-6: "of N" only while a last chapter is marked, counted in the first edition.
      'last_chapter_number', public.story_last_chapter_number(first_edition.id),
      'translator_name', (select works.translator_name from public.classic_works as works
        where works.story_id = story.id),
      'previous_number', earlier_place,
      'previous_code', case when earlier_place is not null then
        public.edition_chapter_code(story.id, first_edition.id, source_ids[earlier_place]) end,
      'editions', editions_json);
  end if;

  -- Step 5: the text. GAPS-15: none on the web while "In the app only" applies, except for the
  -- writer; otherwise all of it for a signed-in reader and the teaser for a signed-out visitor.
  app_only := public.story_app_only_applies(story.is_app_only)
    and story.user_id is distinct from caller_id;
  -- CALM-9m (Robert, 23 Nov 2026, 09:04 UTC): a visitor opens an 18+ story's page, but its text
  -- only once they have said in this browser that they are 18 or over.
  -- NEWLOOK-7b (board D15): a poem rated above its book counts with its own rating.
  awaits_adult_answer := caller_id is null
    and greatest(story.rating, coalesce(chapter.own_rating, story.rating)) in ('16_plus', '18_plus')
    and not public.visitor_said_adult();
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  -- MATURE-1 (boards B23, B23b; Robert, 16 Dec 2026, 18:15 UTC): an Adult work staff flagged
  -- as mature content sends no text until the reader answers the mature question (once a
  -- signed-in account, each visit a visitor), or passes the age check where the law asks for it.
  mature_gate := public.mature_gate_for(story);
  open_to_visitors := story.classic_author_id is not null;
  if app_only or awaits_adult_answer or mature_gate is not null then
    text_to_send := '';
  elsif caller_id is not null or open_to_visitors then
    text_to_send := chapter.published_body;
  else
    select coalesce((settings.value #>> '{}')::integer, 600) into teaser_words
    from public.settings where settings.key = 'teaser_length';
    text_to_send := public.teaser_of(chapter.published_body, coalesce(teaser_words, 600));
  end if;

  -- Step 6: the answer, with the pictures and cards in the text that is sent.
  return jsonb_build_object(
    'story', story_json,
    'id', chapter.id,
    'code', chapter.code,
    'title', chapter.published_title,
    'number', place,
    -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
    -- "number" stays the place among everything readers can open, for the arrows.
    'kind', source_chapter.kind,
    'kind_number', kind_number,
    'last_kind_number', public.story_last_kind_number(first_edition.id),
    'total', array_length(source_ids, 1),
    -- CALM-6: "of N" only while a last chapter is marked (null otherwise), and the next
    -- scheduled chapter for "Next chapter Thursday". Numbers count in the first edition.
    'last_chapter_number', public.story_last_chapter_number(first_edition.id),
    'next_chapter', public.next_chapter_json(first_edition.id),
    'previous_code', case when place > 1 then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place - 1]) end,
    -- CHAPTER-KINDS: what the next one is, for "Next: Chapter 2" or "Next: Epilogue".
    'next_kind', (select next_chapters.kind from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1]),
    'next_kind_number', (select (
        select count(*)::integer
        from unnest(source_ids[1:place]) as earlier (source_id)
        join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
        where earlier_chapters.kind = 'chapter') + 1
      from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1] and next_chapters.kind = 'chapter'),
    'next_code', case when place < array_length(source_ids, 1) then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place + 1]) end,
    'published_at', chapter.first_published_at,
    'edited_at', chapter.edited_at,
    'minutes_to_read', greatest(1, ceil(coalesce(chapter.published_word_count, 0) / 200.0))::integer,
    'is_owner', story.user_id = caller_id,
    'needs_sign_in', caller_id is null and not app_only and not open_to_visitors,
    'is_teaser', caller_id is null and not app_only and not awaits_adult_answer
      and mature_gate is null and not open_to_visitors,
    'app_only', app_only,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', awaits_adult_answer,
    -- MATURE-1: null, or what the mature gate asks first: answer, age_check or log_in.
    'mature_gate', mature_gate,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
    'text_continues', not app_only and not awaits_adult_answer and mature_gate is null
      and public.word_total(text_to_send) < public.word_total(chapter.published_body),
    'body', text_to_send,
    'pictures', public.chapter_picture_states(text_to_send, story.user_id),
    'embeds', public.chapter_embed_states(text_to_send, story.user_id),
    -- TRANSLATE-1a: the "Read in" switch, each language with its address for this same chapter;
    -- empty for a story in one language (Robert, 16 Nov 2026, 12:23 UTC).
    'editions', editions_json,
    -- The language the story was written in and a classic's translator, for the credit under
    -- the title; only for a story in several languages.
    'edition', case when jsonb_array_length(editions_json) > 0 then public.story_edition_json(story) end);
end;
$$;

/* ---------- 6. Staff set the flag with a reason (S1-E11-08) ---------- */

CREATE OR REPLACE FUNCTION "public"."admin_story_settings_json"("target" "public"."stories") RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select jsonb_build_object(
    'rating', target.rating,
    'completion_status', target.completion_status,
    'comments_enabled', target.comments_enabled,
    'category_slug', (select categories.slug from public.categories where categories.id = target.category_id),
    'language_code', target.language_code,
    'is_fan_fiction', target.is_fan_fiction,
    'is_parody', target.is_parody,
    'deals_with_abuse_or_coercion', target.deals_with_abuse_or_coercion,
    'rating_reasons', to_jsonb(target.rating_reasons),
    -- MATURE-1: the mature-content gate (boards B23, B23b).
    'mature_content', target.mature_content,
    'tag_names', coalesce((
      select jsonb_agg(tags.name order by tags.name)
      from public.story_tags join public.tags on tags.id = story_tags.tag_id
      where story_tags.story_id = target.id), '[]'::jsonb));
$$;

CREATE OR REPLACE FUNCTION "public"."admin_apply_story_settings"("story_row" "public"."stories", "changes" "jsonb") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  new_language text := coalesce(changes ->> 'language_code', story_row.language_code);
  new_category_id uuid;
  new_labels jsonb;
begin
  -- Step 1: category and language, checked as when the writer saves (S1-E3-01).
  new_category_id := public.check_story_basics(story_row.title, story_row.blurb, new_language,
    coalesce(changes ->> 'category_slug',
      (select categories.slug from public.categories where categories.id = story_row.category_id)));
  -- Step 2: the labels, filled from the row and checked together (S1-E3-06).
  new_labels := jsonb_build_object('rating', story_row.rating, 'is_fan_fiction', story_row.is_fan_fiction,
    'is_parody', story_row.is_parody, 'deals_with_abuse_or_coercion', story_row.deals_with_abuse_or_coercion,
    'content_note', story_row.content_note, 'ai_disclosure', story_row.ai_disclosure,
    'rating_reasons', to_jsonb(story_row.rating_reasons))
    || jsonb_strip_nulls(jsonb_build_object('rating', changes -> 'rating', 'rating_reasons', changes -> 'rating_reasons',
      'is_fan_fiction', changes -> 'is_fan_fiction', 'is_parody', changes -> 'is_parody',
      'deals_with_abuse_or_coercion', changes -> 'deals_with_abuse_or_coercion'));
  perform public.check_story_labels(new_labels);
  -- Step 3: save.
  update public.stories set
    language_code = new_language,
    category_id = new_category_id,
    completion_status = coalesce((changes ->> 'completion_status')::public.completion_status, completion_status),
    comments_enabled = coalesce((changes ->> 'comments_enabled')::boolean, comments_enabled),
    rating = (new_labels ->> 'rating')::public.story_rating,
    is_fan_fiction = (new_labels ->> 'is_fan_fiction')::boolean,
    is_parody = (new_labels ->> 'is_parody')::boolean,
    deals_with_abuse_or_coercion = (new_labels ->> 'deals_with_abuse_or_coercion')::boolean,
    -- Staff may add a reason; sexual content, nudity or graphic violence turn network ads off.
    rating_reasons = public.story_rating_reasons_from(new_labels),
    -- MATURE-1: staff flag an Adult work as mature content; the gate asks only while it is Adult.
    mature_content = coalesce((changes ->> 'mature_content')::boolean, mature_content)
  where stories.id = story_row.id;
  -- Step 4: the tags, when given, through the writer's own tag rules (new names wait for staff).
  if changes ? 'tag_names' then
    if jsonb_array_length(changes -> 'tag_names') > 10 then
      raise exception 'A story can have at most 10 tags (S1-E3-01).' using errcode = 'check_violation';
    end if;
    perform public.set_story_tags(story_row.id, story_row.user_id,
      array(select jsonb_array_elements_text(changes -> 'tag_names')));
  end if;
end;
$$;
