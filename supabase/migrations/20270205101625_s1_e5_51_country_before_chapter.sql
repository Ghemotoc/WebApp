-- s1_e5_51_country_before_chapter: a chapter opens once the reader's country is known (S1-E5-51;
-- COUNTRY-1, Robert, 21 November 2026: a story can be closed in chosen countries).
--
-- Why: a story's list of countries is checked against the country of the connection. That country
-- can arrive a moment after the page. A chapter now waits for it instead of guessing.
-- What changes: functions only, no table and no row. Two small new ones (reader_open_story and
-- story_needs_country) and seven that ask them. The book page, the lists, search, the Library and
-- the notices stay as they are (COUNTRY-3: a book page opens everywhere), so they keep
-- reader_visible_story().
-- Who calls it: the reader (src/features/reading), downloads, printing and sharing.

/**
 * country_settles_story: whether enough is known about the reader's country for this story.
 *
 * Inputs: the story's list of countries and its writer.
 * Returns: true for a story that is open in every country, for its own writer, and whenever
 *   viewer_country() knows the country (the connection's, or else the member's own); false
 *   otherwise. Whether that country is on the list is story_hidden_here()'s question.
 * Errors: none. Where it fits: reader_open_story() and story_needs_country().
 */
create function public.country_settles_story(hidden_in_countries text[], writer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when cardinality(hidden_in_countries) = 0 then true
    when writer_id = (select auth.uid()) then true
    else public.viewer_country() is not null
  end;
$$;

comment on function public.country_settles_story(text[], uuid) is
  'Internal: whether the reader''s country is known, when the story needs it (S1-E5-51).';
revoke all on function public.country_settles_story(text[], uuid) from public;

/**
 * reader_open_story: the story behind an address when its text may be given to this reader.
 *
 * Inputs: the story's address. Returns: the story, or no row. Errors: none.
 * Where it fits: every function that gives a chapter's text. reader_visible_story() decides age,
 *   blocks, moderation and the country; this adds that the country must be known.
 */
create function public.reader_open_story(story_slug text)
returns setof public.stories
language sql
stable
security definer
set search_path = ''
as $$
  select story.* from public.reader_visible_story(story_slug) as story
  where public.country_settles_story(story.hidden_in_countries, story.user_id);
$$;

comment on function public.reader_open_story(text) is
  'Internal: the story behind an address when its text may be given to the caller (S1-E5-51).';
revoke all on function public.reader_open_story(text) from public;

/**
 * story_needs_country: whether a chapter stayed closed only because the country isn't known yet.
 *
 * Inputs: the story's address. Returns: true only then; false for a story that opens, doesn't
 *   exist or is closed for another reason, so the page says what it said before.
 * Errors: none. Where it fits: the reader's ChapterMissing, which then says "try again" instead of
 *   "not available".
 */
create function public.story_needs_country(story_slug text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.reader_visible_story(story_slug) as story
    where not public.country_settles_story(story.hidden_in_countries, story.user_id));
$$;

comment on function public.story_needs_country(text) is
  'True when a story''s chapters wait for the reader''s country, for the reader''s "try again" (S1-E5-51).';
revoke all on function public.story_needs_country(text) from public;
grant execute on function public.story_needs_country(text) to anon, authenticated;

/**
 * get_chapter: one published chapter as readers see it (S1-E4-01a; as of ADULT-18).
 * New in S1-E5-51: Step 1 asks reader_open_story(). Everything else is as it was.
 * Inputs: the story's address and the chapter's code. Returns: the chapter as JSON, or null when
 *   the caller may not read it. Errors: none.
 * Where it fits: ChapterReaderPage through src/features/reading/api/chapter.ts.
 */
create or replace function public.get_chapter(story_slug text, chapter_code text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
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
  adult_gate text;
  mature_gate text;
begin
  -- Step 1: the story, if this caller may read it (age, blocks, deleted, moderated).
  select * into story from public.reader_open_story(story_slug);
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
    -- HISTDOC-1 (board B25): the context note above chapter 1 and the side note on every chapter.
    'historical_document', public.historical_document_json(story),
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
  -- S1-E10-15 (Robert, 22 Dec 2026, 23:46 UTC): a visitor gets no text of a member's Adult work, and
  -- an Adult classic only after the question, or after logging in where the law asks for a check.
  adult_gate := public.visitor_adult_gate(story, chapter);
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  -- MATURE-1 (boards B23, B23b; Robert, 16 Dec 2026, 18:15 UTC): an Adult work staff flagged
  -- as mature content sends no text until the reader answers the mature question (once a
  -- signed-in account, each visit a visitor), or passes the age check where the law asks for it.
  -- One ask at a time: the mature question can't open what needs an account.
  mature_gate := case when adult_gate in ('log_in', 'check_log_in') then null
    else public.mature_gate_for(story) end;
  open_to_visitors := story.classic_author_id is not null;
  if app_only or adult_gate is not null or mature_gate is not null then
    text_to_send := '';
  elsif caller_id is not null or open_to_visitors then
    text_to_send := chapter.published_body;
  else
    select coalesce((settings.value #>> '{}')::integer, 600) into teaser_words
    from public.settings where settings.key = 'teaser_length';
    text_to_send := public.teaser_of(chapter.published_body, coalesce(teaser_words, 600));
  end if;

  -- An Adult classic that opens for a visitor whose country we don't know: counted in the log, with
  -- no address and no name of the work (S1-E10-15; CLAUDE.md rule 12).
  if caller_id is null and open_to_visitors and text_to_send <> '' and story.rating = '18_plus'
     and public.viewer_country() is null then
    raise log 'adult_classic_opened_country_unknown';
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
    'needs_sign_in', caller_id is null and not app_only
      and (not open_to_visitors or adult_gate is not distinct from 'check_log_in'),
    'is_teaser', caller_id is null and not app_only and adult_gate is null
      and mature_gate is null and not open_to_visitors,
    'app_only', app_only,
    -- S1-E10-15: null, or what a visitor is asked before the text: answer, log_in or check_log_in.
    'adult_gate', adult_gate,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', adult_gate is not distinct from 'answer',
    -- MATURE-1: null, or what the mature gate asks first: answer, age_check or log_in.
    'mature_gate', mature_gate,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' and adult_gate is null then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
    -- COOK-1: a recipe's or how-to's fields (serves, times, ingredients, steps…), only with the
    -- whole text: a visitor's teaser and a gated chapter carry none.
    'layout_fields', case when chapter.layout in ('recipe', 'how_to') and text_to_send = chapter.published_body
                          and text_to_send <> '' then chapter.published_layout_fields end,
    'text_continues', not app_only and adult_gate is null and mature_gate is null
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

/**
 * readable_chapter: the chapter behind an address when the caller may read it (S1-E6-03).
 * New in S1-E5-51: it asks reader_open_story().
 * Returns: one row or none. Errors: none.
 * Where it fits: the comments and passage comments of a chapter.
 */
create or replace function public.readable_chapter(story_slug text, chapter_code text)
returns SETOF public.chapters
language sql stable security definer
set search_path = ''
as $$
  select chapters.* from public.chapters
  join public.reader_open_story(story_slug) as story on story.id = chapters.story_id
  where chapters.code = chapter_code
    and public.chapter_is_readable(chapters.id)
    and public.visitor_adult_gate(story, chapters) is null;
$$;

/**
 * readable_chapter_for: a chapter the caller may read, for the place they stopped (S1-E4-03).
 * New in S1-E5-51: it asks reader_open_story(). Returns: one row or none. Errors: none.
 */
create or replace function public.readable_chapter_for(story_slug text, chapter_code text)
returns setof public.chapters
language sql
stable
security definer
set search_path = ''
as $$
  select chapters.* from public.chapters
  join public.reader_open_story(story_slug) as story on story.id = chapters.story_id
  where chapters.code = chapter_code and public.chapter_is_readable(chapters.id);
$$;

/**
 * shareable_chapter: a chapter the caller may read, with its writer and whether passages may be
 * shared (S1-E4-05, S1-E4-07, S1-E4-11). New in S1-E5-51: it asks reader_open_story().
 * Returns: one row or none. Errors: none.
 */
create or replace function public.shareable_chapter(story_slug text, chapter_code text)
returns TABLE(chapter_id uuid, writer_id uuid, quote_cards_enabled boolean)
language sql stable security definer
set search_path = ''
as $$
  select chapters.id, story.user_id,
    story.quote_cards_enabled and public.story_shares_content(public.chapter_rating_shown(story, chapters))
  from public.reader_open_story(story_slug) as story
  join public.chapters on chapters.story_id = story.id and chapters.code = chapter_code
  where public.chapter_is_readable(chapters.id);
$$;

/**
 * classic_download: the facts of a classic's publisher's page when it can be downloaded
 * (S1-E5-31, S1-E5-40). New in S1-E5-51: Step 1 asks reader_open_story().
 * Returns: the facts as JSON, or null. Errors: none.
 */
create or replace function public.classic_download(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  works public.classic_works;
  source public.classic_download_sources;
begin
  -- Step 1: the switch, then the book as this reader may open it now: country, age, blocks, hidden.
  if not public.is_feature_enabled('classic_downloads') then
    return null;
  end if;
  select * into story from public.reader_open_story(story_slug);
  if not found or story.classic_author_id is null or story.visibility <> 'public' then
    return null;
  end if;
  -- Step 2: the check, the rights, and every chapter open to this reader.
  if not public.classic_download_is_checked(story.id)
     or public.classic_download_rights_problem(story.id) is not null
     or not public.classic_book_is_whole_here(story.id) then
    return null;
  end if;
  -- Step 3: the facts.
  select * into works from public.classic_works where classic_works.story_id = story.id;
  select * into source from public.classic_download_sources as sources
  where sources.id = public.classic_download_source_id(works.source_url);
  return jsonb_build_object(
    'version', public.classic_text_stamp(story.id),
    'page_text', source.page_text,
    'source_title', case when source.page_text <> 'unnamed' then works.source_title end,
    'source_url', case when source.page_text <> 'unnamed' then works.source_url end,
    'licence_name', source.licence_name,
    'licence_url', source.licence_url,
    'author', (select jsonb_build_object('name', classic_authors.name, 'is_collection', classic_authors.is_collection)
               from public.classic_authors where classic_authors.id = story.classic_author_id),
    'is_translation', not public.is_language_of_original(story.language_code, works.original_language),
    'original_language', works.original_language,
    'translator_name', works.translator_name,
    -- S1-E5-40: the license of the translation itself, for the publisher's page.
    'translation_licence_name', public.open_licence_name(works.translation_licence_url),
    'translation_licence_url', works.translation_licence_url,
    'first_published_year', works.first_published_year);
end;
$$;

/**
 * cookbook_print: a cookbook's published recipes and how-tos for printing the whole book
 * (COOK-4d). New in S1-E5-51: Step 2 asks reader_open_story().
 * Returns: the book as JSON, or null. Errors: none.
 */
create or replace function public.cookbook_print(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  story public.stories;
begin
  -- Step 1: a signed-in reader only (visitors read a teaser of a writer's chapters, never all of it).
  if caller_id is null then
    return null;
  end if;

  -- Step 2: the story, if this caller may read it (age, blocks, deleted, moderated, country).
  select * into story from public.reader_open_story(story_slug);
  if not found then
    return null;
  end if;

  -- Step 3: the same text gates as get_chapter(): GAPS-15 "In the app only" (except for the
  -- writer) and MATURE-1's mature question or age check.
  if (public.story_app_only_applies(story.is_app_only) and story.user_id is distinct from caller_id)
     or public.mature_gate_for(story) is not null then
    return null;
  end if;

  -- Step 4: the book. Numbers count every readable chapter, as the reader's "Recipe 3" does, and
  -- only then are the chapters without fields left out.
  return jsonb_build_object(
    'title', story.title,
    'writer_handle', (select profiles.handle from public.profiles where profiles.id = story.user_id),
    'chapters', coalesce((
      select jsonb_agg(jsonb_build_object(
          'code', readable.code,
          'number', readable.number,
          'title', readable.published_title,
          'layout', readable.layout,
          'fields', readable.published_layout_fields
        ) order by readable.number)
      from (
        select chapters.code,
          row_number() over (order by chapters.position) as number,
          chapters.published_title,
          chapters.layout,
          chapters.published_layout_fields
        from public.chapters
        where chapters.story_id = story.id
          and public.chapter_is_readable(chapters.id)
      ) as readable
      where readable.layout in ('recipe', 'how_to')
        and readable.published_layout_fields is not null), '[]'::jsonb));
end;
$$;

/**
 * get_shared_passage: the paragraphs a shared passage's link shows to anyone (S1-E4-11, S1-E10-15).
 * New in S1-E5-51: the link preview is made by our server, which has no reader and so no
 *   country, so a story that isn't offered everywhere gets its usual preview without the passage.
 *   get_shared_picture() asks this function first, so it follows.
 * Returns: { blocks } or null. Errors: none.
 */
create or replace function public.get_shared_passage(story_slug text, chapter_code text, first_block integer, last_block integer)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  shared_blocks jsonb;
begin
  -- Step 1: a chapter a visitor may see a preview of, from a story that shares content.
  if first_block < 1 or last_block < first_block or last_block - first_block > 4
     or public.get_link_preview(story_slug, chapter_code) is null then
    return null;
  end if;
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  -- S1-E5-51: no passage from a story that isn't offered in every country.
  if cardinality(story.hidden_in_countries) > 0 then
    return null;
  end if;
  select * into chapter from public.chapters where chapters.story_id = story.id and chapters.code = chapter_code;
  if not public.story_shares_content(public.chapter_rating_shown(story, chapter)) then
    return null;
  end if;
  -- GAPS-15 (S1-E3-08): no chapter text in a link preview while "In the app only" applies.
  if public.story_app_only_applies(story.is_app_only) then
    return null;
  end if;
  -- Step 2: each block in the range: a lone picture as its alt text, anything else as text.
  select jsonb_agg(block.shared order by block.block_number) into shared_blocks
  from (
    select blocks.block_number, public.shared_block(blocks.block_text, story, chapter.id) as shared
    from public.chapter_blocks(chapter.published_body) as blocks
    where blocks.block_number between first_block and last_block
  ) as block
  where block.shared is not null;
  if shared_blocks is null then
    return null;
  end if;
  return jsonb_build_object('blocks', shared_blocks);
end;
$$;
