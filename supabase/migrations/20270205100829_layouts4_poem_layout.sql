/*
 * LAYOUTS-4: the poem editor and reader (Robert, 27 Nov 2026, 17:34 UTC: "Yes, as drawn"; boards
 * D15-EditorPoem and B17-ReaderPoem).
 *
 * How it works:
 * - chapters.poem_alignment says how a poem's lines sit: 'left' (the default, indents kept) or
 *   'centre' (every line in the middle, indents ignored). Board D15's "This poem" panel sets it.
 *   It only matters while the chapter's layout is 'poem'; a prose or play chapter keeps the value
 *   so switching back restores it.
 * - set_chapter_poem_alignment(code, alignment): the writer changes their own chapter.
 * - get_chapter() answers 'poem_alignment', so the reader centres a centred poem.
 * The words stay the chapter's Markdown subset (CLAUDE.md rule 8): lines are hard breaks, stanzas
 * paragraphs, indents non-breaking spaces and a poem title a level-3 heading (MUST-2, LAYOUTS-1).
 * No new table, policy or user-content type: the column is part of the chapter, read through the
 * existing chapters_select_own policy and get_chapter()'s reader checks.
 * Who calls it: src/features/writing/ (the "This poem" panel) and src/features/reading/ (the
 *   reader). Tests: supabase/tests/database/430-poem-alignment.test.sql.
 */

/* ---------- 1. The data ---------- */

alter table public.chapters
  add column poem_alignment text not null default 'left'
  constraint chapters_poem_alignment_known check (poem_alignment in ('left', 'centre'));
comment on column public.chapters.poem_alignment is
  'How a poem''s lines sit: left (indents kept) or centre (indents ignored), LAYOUTS-4. Set with set_chapter_poem_alignment().';

/* ---------- 2. Changing it ---------- */

/**
 * set_chapter_poem_alignment: the writer changes their own chapter's poem alignment. The words
 * aren't touched, only how the lines sit.
 * Inputs: chapter_code (the chapter's 8-character code); alignment ('left' or 'centre').
 * Returns: 'ok', 'not_found' when the caller has no live chapter with that code (someone else's
 *   included, so nothing is given away), or 'unknown_alignment'.
 * Errors: insufficient_privilege when signed out.
 * Flow: the "This poem" panel beside the editor (src/features/writing/hooks/usePoemAlignment.ts).
 */
create function public.set_chapter_poem_alignment(chapter_code text, alignment text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in writer, and one of the two alignments.
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if alignment is null or alignment not in ('left', 'centre') then
    return 'unknown_alignment';
  end if;
  -- Step 2: only their own live chapter.
  update public.chapters set poem_alignment = alignment, updated_at = now()
  where chapters.code = chapter_code
    and chapters.user_id = caller_id
    and chapters.deleted_at is null;
  if not found then
    return 'not_found';
  end if;
  return 'ok';
end;
$$;
comment on function public.set_chapter_poem_alignment(text, text) is
  'Changes the caller''s own chapter''s poem alignment: left or centre (LAYOUTS-4).';
revoke all on function public.set_chapter_poem_alignment(text, text) from public, anon;
grant execute on function public.set_chapter_poem_alignment(text, text) to authenticated;

/* ---------- 3. The reader ---------- */

-- get_chapter(): as in LAYOUTS-3, plus 'poem_alignment'.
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
  awaits_adult_answer := caller_id is null and story.rating = '18_plus'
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
    'total', array_length(source_ids, 1),
    -- CALM-6: "of N" only while a last chapter is marked (null otherwise), and the next
    -- scheduled chapter for "Next chapter Thursday". Numbers count in the first edition.
    'last_chapter_number', public.story_last_chapter_number(first_edition.id),
    'next_chapter', public.next_chapter_json(first_edition.id),
    'previous_code', case when place > 1 then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place - 1]) end,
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

comment on function public.get_chapter(text, text) is
  'A chapter as readers see it, the teaser for signed-out visitors; null when the reader may not (rating, blocks, deleted, moderated, unpublished). A play also carries its layout and the story''s cast, a poem its alignment (S1-E4-01a, S1-E4-04, S1-E6-03, LAYOUTS-3, LAYOUTS-4).';
