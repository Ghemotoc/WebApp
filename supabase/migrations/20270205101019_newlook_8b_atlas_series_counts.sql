-- NEWLOOK-8b, the database part (boards E34 and E40 of the website new look).
--
-- What it adds:
--   1. series_atlas(): "Shared by the series" (board E40), how many characters, relationships,
--      world entries and notes the series shares, with up to three names for characters and
--      world entries; and on each book "8 series characters, 2 only in this book".
--   2. search_story(): relationships join the search (board E34, "Search in" › Relationships),
--      one result per relationship the book shows, named "Mara & Ion".
-- Who calls it: the series Atlas home (SeriesAtlasPage, fetchSeriesAtlas) and the Atlas search
-- (AtlasSearchPage, fetchStorySearch). Nothing new is stored: both read existing rows.
-- Tests: supabase/tests/database/488-newlook-8b-atlas-series-counts.test.sql.

-- Step 1: what one series shares, for "Shared by the series".
/**
 * Internal: what a series shares across its books (board E40): for characters, relationships,
 * world entries and notes, how many there are and up to three names (characters and entries
 * only; relationships and notes are counted, as the board lists them).
 *
 * @param target_series_id - the series
 * @returns {characters, relationships, world, ideas}, each {count, names}
 */
create or replace function public.series_shared_json(target_series_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'characters', jsonb_build_object(
      'count', (select count(*) from public.story_characters as cast_member
                where cast_member.series_id = target_series_id),
      'names', coalesce((select jsonb_agg(firsts.name order by firsts.name)
                         from (select cast_member.name from public.story_characters as cast_member
                               where cast_member.series_id = target_series_id
                               order by cast_member.name limit 3) as firsts), '[]'::jsonb)),
    'relationships', jsonb_build_object(
      'count', (select count(*) from public.story_character_relationships as links
                where links.series_id = target_series_id),
      'names', '[]'::jsonb),
    'world', jsonb_build_object(
      'count', (select count(*) from public.story_bible_entries as entries
                where entries.series_id = target_series_id),
      'names', coalesce((select jsonb_agg(firsts.title order by firsts.title)
                         from (select entries.title from public.story_bible_entries as entries
                               where entries.series_id = target_series_id
                               order by entries.title limit 3) as firsts), '[]'::jsonb)),
    'ideas', jsonb_build_object(
      'count', (select count(*) from public.story_ideas as ideas
                where ideas.series_id = target_series_id),
      'names', '[]'::jsonb));
$$;

comment on function public.series_shared_json(uuid) is
  'Internal: what a series shares across its books, counted with up to three names (NEWLOOK-8b, board E40).';

-- Only series_atlas() reads it, as the definer; nobody calls it directly.
revoke execute on function public.series_shared_json(uuid) from public, anon, authenticated;

-- Step 2: the series Atlas home, now with what the series shares and each book's characters.
/**
 * The writer's series Atlas home (PREMIUM-2a, board E40): the series, its books in order and,
 * since NEWLOOK-8b, "Shared by the series" and, on each book, how many series characters it
 * shows and how many characters are its own.
 *
 * @param series_slug - the series' address
 * @returns {outcome 'ok', series, books, shared} or {outcome 'not_found'}
 * @throws insufficient_privilege when nobody is signed in
 */
create or replace function public.series_atlas(series_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_series_id uuid;
begin
  -- Step 1: a signed-in writer and their own series.
  if (select auth.uid()) is null then
    raise exception 'Sign in to see your series.' using errcode = 'insufficient_privilege';
  end if;
  target_series_id := public.my_series_id(series_slug);
  if target_series_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the series, its books in order with their character counts, and what it shares.
  return (select jsonb_build_object(
    'outcome', 'ok',
    'series', jsonb_build_object('id', series.id, 'slug', series.slug, 'name', series.name,
      'showsOnReaderPage', series.shows_on_reader_page),
    'books', coalesce((
      select jsonb_agg(jsonb_build_object(
          'storyId', stories.id, 'slug', stories.slug, 'title', stories.title,
          'position', books.position, 'completionStatus', stories.completion_status,
          'rating', stories.rating,
          'chapterCount', (select count(*) from public.chapters
                           where chapters.story_id = stories.id and chapters.deleted_at is null
                             and chapters.translation_of_chapter_id is null),
          -- "8 series characters, 2 only in this book": the cast the book shows, split by
          -- whether a character belongs to the series or to the book alone.
          'seriesCharacterCount', (select count(*) from public.book_characters(stories.id) as shown
                                   where shown.series_id is not null),
          'ownCharacterCount', (select count(*) from public.book_characters(stories.id) as shown
                                where shown.series_id is null))
        order by books.position)
      from public.story_series_stories as books
      join public.stories on stories.id = books.story_id and stories.deleted_at is null
      where books.series_id = series.id), '[]'::jsonb),
    'shared', public.series_shared_json(series.id))
    from public.story_series as series where series.id = target_series_id);
end;
$$;

comment on function public.series_atlas(text) is
  'The writer''s series Atlas home: the series, its books in order with their character counts, and what the series shares (PREMIUM-2a; NEWLOOK-8b, board E40).';

-- Step 3: relationships in the Atlas search.
/**
 * Internal: every searchable item of one story, with the text to search (S1-E17-30). Since
 * NEWLOOK-8b (board E34) it includes the relationships the book shows (its own and the series
 * ones between characters it shows, book_relationships()): titled "Mara & Ion", searched by both
 * names, the custom labels and the note.
 *
 * @param target_story_id - the story
 * @returns one row per item: kind, ref, title, chapter (for a scene) and the text to search
 */
create or replace function public.story_search_texts(target_story_id uuid)
returns table (kind text, ref text, title text, chapter text, haystack text)
language sql
stable
security definer
set search_path = ''
as $$
  -- Characters: the name, every sheet field and the writer's own fields (S1-E17-30).
  select 'character', cast_member.id::text, cast_member.name, null::text,
    concat_ws(' ', cast_member.name, public.jsonb_values_text(cast_member.sheet),
      public.jsonb_values_text(cast_member.custom_values))
  from public.book_characters(target_story_id) as cast_member
  union all
  -- Relationships (NEWLOOK-8b): "Mara & Ion", both names, the custom labels and the note.
  select 'relationship', links.id::text, concat(from_character.name, ' & ', to_character.name), null,
    concat_ws(' ', from_character.name, to_character.name, links.custom_label,
      links.reverse_label, links.note)
  from public.book_relationships(target_story_id) as links
  join public.story_characters as from_character on from_character.id = links.from_character_id
  join public.story_characters as to_character on to_character.id = links.to_character_id
  union all
  -- Bible entries: the title, the tags and the text.
  select 'entry', entries.id::text, entries.title, null,
    concat_ws(' ', entries.title, array_to_string(entries.tags, ' '), entries.body)
  from public.book_bible_entries(target_story_id) as entries
  union all
  -- Chapters: the title and the manuscript, then the plan's place, date and summary.
  select 'chapter', chapters.code, chapters.draft_title, null,
    concat_ws(' ', chapters.draft_title, chapters.draft_body, plans.location, plans.world_date,
      plans.summary)
  from public.chapters
  left join public.chapter_plans as plans on plans.chapter_id = chapters.id
  where chapters.story_id = target_story_id and chapters.deleted_at is null
  union all
  -- Scenes: the title and summary, with their chapter so the result opens it.
  select 'scene', scenes.id::text, scenes.title, chapters.code,
    concat_ws(' ', scenes.title, scenes.summary)
  from public.chapter_scenes as scenes
  join public.chapters on chapters.id = scenes.chapter_id
  where scenes.story_id = target_story_id and chapters.deleted_at is null
  union all
  -- Questions and ideas: the line and its outcome.
  select 'idea', ideas.id::text, ideas.body, null, concat_ws(' ', ideas.body, ideas.outcome)
  from public.book_ideas(target_story_id) as ideas
  union all
  -- Timeline events: the title, the date as shown and the description.
  select 'event', events.id::text, events.title, null,
    concat_ws(' ', events.title, events.display_date, events.description)
  from public.story_events as events where events.story_id = target_story_id
  union all
  -- Marketing notes: one result per field, named by the field.
  select 'marketing', notes.key, notes.key, null, notes.value
  from public.story_marketing as marketing,
    jsonb_each_text(to_jsonb(marketing)
      - array['story_id', 'user_id', 'created_at', 'updated_at', 'own_details']) as notes
  where marketing.story_id = target_story_id
  union all
  -- The writer's own marketing details (GAPS-2b): one result each, named by the detail's name;
  -- the ref is "detail-<id>", the detail's place on the Marketing page.
  select 'marketing', 'detail-' || (detail ->> 'id'), detail ->> 'name', null,
    concat_ws(' ', detail ->> 'name', detail ->> 'text')
  from public.story_marketing as marketing, jsonb_array_elements(marketing.own_details) as detail
  where marketing.story_id = target_story_id;
$$;

comment on function public.story_search_texts(uuid) is
  'Internal: every searchable item of one story, with the text to search (S1-E17-30; relationships since NEWLOOK-8b).';

-- Step 4: search_story() lists relationships right after characters.
/**
 * One search across the caller's story (S1-E17-30; story 6.15): characters, relationships (since
 * NEWLOOK-8b), the world, chapters, scenes, ideas, events and marketing, at most 20 of each,
 * with a chapter's number and a snippet that doesn't repeat the title.
 *
 * @param story_slug - the story's address
 * @param query - what was typed; under two letters answers no results
 * @returns {outcome 'ok', results} or {outcome 'not_found'}
 * @throws insufficient_privilege when nobody is signed in
 */
create or replace function public.search_story(story_slug text, query text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
  -- One space between words, as atlas_snippet() reads the text.
  wanted text := left(btrim(regexp_replace(coalesce(query, ''), '\s+', ' ', 'g')), 200);
begin
  -- Step 1: a signed-in writer and their own story.
  if (select auth.uid()) is null then
    raise exception 'Sign in to search your story.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_planned_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: one letter would match nearly everything; the screen asks for two.
  if char_length(wanted) < 2 then
    return jsonb_build_object('outcome', 'ok', 'results', '[]'::jsonb);
  end if;
  -- Step 3: every match, grouped by kind, with a chapter's number and a snippet that doesn't
  -- repeat the title.
  return jsonb_build_object('outcome', 'ok', 'results', coalesce((
    select jsonb_agg(jsonb_build_object('kind', ranked.kind, 'ref', ranked.ref,
        'title', ranked.title, 'chapter', ranked.chapter,
        'number', case when ranked.kind = 'chapter' then (
          select chapters.position from public.chapters
          where chapters.code = ranked.ref and chapters.story_id = target_story_id) end,
        'snippet', public.atlas_snippet(
          public.search_snippet_source(ranked.haystack, ranked.title, wanted), wanted))
      order by array_position(array['character', 'relationship', 'entry', 'chapter', 'scene',
        'idea', 'event', 'marketing'], ranked.kind), ranked.place)
    from (
      select texts.*, row_number() over (partition by texts.kind
        order by public.atlas_fold(texts.title), texts.ref) as place
      from public.story_search_texts(target_story_id) as texts
      where strpos(public.atlas_fold(regexp_replace(texts.haystack, '\s+', ' ', 'g')),
        public.atlas_fold(wanted)) > 0
    ) as ranked
    where ranked.place <= 20
  ), '[]'::jsonb));
end;
$$;

comment on function public.search_story(text, text) is
  'One search across the caller''s story: characters, relationships, bible, chapters, scenes, ideas, events, marketing, with a chapter''s number (S1-E17-30; story 6.15; NEWLOOK-8b).';
