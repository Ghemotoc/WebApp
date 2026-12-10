-- NEWLOOK-7b (board D15, "This poem" in the chapter editor): a poem's line numbers for readers
-- and a poem's own rating.
--
-- What it adds:
-- 1. chapters.show_line_numbers: off by default. The editor always numbers a poem's lines for its
--    writer; readers see the numbers (every fifth line, board B17) only when this is on ("Readers
--    see them only when this is on", board D15). get_chapter() answers it.
-- 2. chapters.own_rating: a poem's own rating, or null for "Same as the book". It can be the book's
--    rating or higher, never lower ("A poem can be rated the same as the book or higher, never
--    lower", board D15). chapter_is_readable() checks it like a story's rating (CLAUDE.md rule
--    18: ratings hide a story from anyone younger, through age_band()), so a poem rated 16+ in an
--    All ages book opens only for readers of 16 or over, is left out of their chapter list and
--    numbering, and its notifications don't show to younger followers (notification_is_shown()
--    reads readable_chapter()). The writer always opens their own.
-- 3. set_chapter_line_numbers(chapter_code, is_on) and set_chapter_rating(chapter_code, rating):
--    the writer's own chapter only. A rating lower than the book's answers 'below_book'.
--
-- Who calls it: the editor's PoemPanel (src/features/writing/api/chapters.ts) and the reader
-- (get_chapter() → ChapterText's line numbers).
-- Tests: supabase/tests/database/483-newlook-7b-poem-settings.test.sql.

-- 1 and 2. The columns ------------------------------------------------------------------------

alter table public.chapters
  add column show_line_numbers boolean not null default false,
  add column own_rating public.story_rating;

comment on column public.chapters.show_line_numbers is
  'Readers see a poem''s line numbers only when this is on (board D15, NEWLOOK-7b). Set with set_chapter_line_numbers().';
comment on column public.chapters.own_rating is
  'A poem''s own rating, never lower than its book''s; null means the same as the book (board D15, NEWLOOK-7b). Checked by chapter_is_readable(). Set with set_chapter_rating().';

-- 2. Who can open a chapter: its own rating counts too ------------------------------------------

/**
 * chapter_is_readable(chapter_id): true when the caller may open a published chapter. As before
 * (published, not deleted or moderated away, the story's class and visibility allow it, a
 * translation only while its source can be read), plus NEWLOOK-7b: a chapter with its own rating
 * opens only for a reader that rating suits (visitor_may_open_rating, as for a story), or for its
 * writer.
 */
create or replace function public.chapter_is_readable(chapter_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = chapter_id
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and stories.deleted_at is null
      and not public.is_moderated_away('chapter', chapters.id)
      and not public.is_moderated_away('story', stories.id)
      -- S1-E8-11: a story shared only with a class opens only for its writer and that class.
      and public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id)
      -- NEW-1: a private story opens only for its writer.
      and public.story_visibility_allows(stories.visibility, stories.user_id)
      -- TRANSLATE-1a: a translated chapter can be read only while the chapter it translates can.
      and (chapters.translation_of_chapter_id is null
           or public.chapter_is_readable(chapters.translation_of_chapter_id))
      -- NEWLOOK-7b (board D15): a poem rated above its book, only for readers its rating suits.
      and (chapters.own_rating is null
           or chapters.user_id = (select auth.uid())
           or public.visitor_may_open_rating(chapters.own_rating))
  );
$$;

-- get_chapter(): the reader's chapter, now with show_line_numbers, and the 18+ answer a visitor
-- gives first also for an 18+ poem in a book rated lower (CALM-9m). Otherwise unchanged.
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
    and greatest(story.rating, coalesce(chapter.own_rating, story.rating)) = '18_plus'
    and not public.visitor_said_adult();
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  open_to_visitors := story.classic_author_id is not null;
  if app_only or awaits_adult_answer then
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
      and not open_to_visitors,
    'app_only', app_only,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', awaits_adult_answer,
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
    'text_continues', not app_only and not awaits_adult_answer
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

-- 3. The writer's two settings -----------------------------------------------------------------

/**
 * set_chapter_line_numbers(chapter_code, is_on): turns a chapter's line numbers for readers on or
 * off. The caller's own live chapter only.
 * Returns 'ok' or 'not_found'. Errors: insufficient_privilege when signed out.
 */
create or replace function public.set_chapter_line_numbers(chapter_code text, is_on boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  update public.chapters set show_line_numbers = coalesce(is_on, false), updated_at = now()
  where chapters.code = chapter_code
    and chapters.user_id = caller_id
    and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  return 'ok';
end;
$$;

comment on function public.set_chapter_line_numbers(text, boolean) is
  'Turns the caller''s own chapter''s line numbers for readers on or off: ok | not_found (board D15, NEWLOOK-7b).';

revoke execute on function public.set_chapter_line_numbers(text, boolean) from public, anon;
grant execute on function public.set_chapter_line_numbers(text, boolean) to authenticated;

/**
 * set_chapter_rating(chapter_code, new_rating): a poem's own rating, or null for "Same as the
 * book". Never lower than the book's (board D15); a rating equal to the book's is stored as null,
 * so the poem follows the book if the book's rating is raised later.
 * Returns 'ok', 'below_book' or 'not_found'. Errors: insufficient_privilege when signed out.
 */
create or replace function public.set_chapter_rating(chapter_code text, new_rating public.story_rating)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  book_rating public.story_rating;
begin
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the caller's own live chapter and its book's rating.
  select stories.rating into book_rating
  from public.chapters join public.stories on stories.id = chapters.story_id
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  -- Step 2: the same as the book or higher, never lower.
  if new_rating is not null and new_rating < book_rating then
    return 'below_book';
  end if;
  update public.chapters
  set own_rating = case when new_rating is null or new_rating = book_rating then null else new_rating end,
      updated_at = now()
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  return 'ok';
end;
$$;

comment on function public.set_chapter_rating(text, public.story_rating) is
  'Sets the caller''s own chapter''s rating, the same as its book''s (null) or higher: ok | below_book | not_found (board D15, NEWLOOK-7b).';

revoke execute on function public.set_chapter_rating(text, public.story_rating) from public, anon;
grant execute on function public.set_chapter_rating(text, public.story_rating) to authenticated;
