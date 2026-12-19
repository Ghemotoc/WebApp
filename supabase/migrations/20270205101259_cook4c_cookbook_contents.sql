-- COOK-4c: a cookbook's contents (board K05, cookbooks plan YFJRH3naopEcA5ej2SaAQG; cookbooks go
-- live now, Robert, 18 Dec 2026, 21:34 UTC, via the cookbooks thread).
--
-- What it changes:
-- 1. layout_fields_summary() reads the few facts a contents row shows from a recipe's or a
--    how-to's fields: the total time in minutes, a recipe's diet ticks and a guide's difficulty.
-- 2. story_page_chapters() (the story page's chapter list inside get_story_page()) adds each
--    chapter's layout and that summary, so the story page can list a cookbook's recipes with their
--    times and diet words and filter them (Vegetarian, Under 30 min) without opening each one.
--    Readers get the summary of what is published; the writer, of the draft. Prose, poems and
--    plays carry a null summary.
-- The summary holds no words of the writer's (numbers and fixed ticks only), so it shows wherever
-- the chapter's title already shows. Language editions keep their list as it is (cookbooks are
-- written in one language today).
-- Who calls it: get_story_page() through story_page_chapters(); the story page's contents (K05).
-- Tests: supabase/tests/database/559-cook4c-cookbook-contents.test.sql.

/**
 * layout_fields_summary: what a contents row shows about a recipe or a how-to.
 *
 * Inputs: the chapter's layout and its fields (as clean_layout_fields() keeps them).
 * Returns: {"total_minutes": n or null, "diet": [...]} for a recipe (prep + cook + rest, null when
 *   the writer gave none), {"total_minutes": n or null, "difficulty": "easy" | ... or null} for a
 *   how-to, and null for any other layout or missing fields.
 * Raises nothing. Where it fits: story_page_chapters().
 */
create or replace function public.layout_fields_summary(chapter_layout text, fields jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case
    when fields is null or jsonb_typeof(fields) <> 'object' then null
    -- A recipe: its times added up, as the reader's Total does (totalRecipeMinutes), and its diet.
    when chapter_layout = 'recipe' then jsonb_build_object(
      'total_minutes', case
        when coalesce(fields ->> 'prep_minutes', fields ->> 'cook_minutes', fields ->> 'rest_minutes') is not null then
          coalesce((fields ->> 'prep_minutes')::numeric, 0)
          + coalesce((fields ->> 'cook_minutes')::numeric, 0)
          + coalesce((fields ->> 'rest_minutes')::numeric, 0) end,
      'diet', coalesce(fields -> 'diet', '[]'::jsonb))
    -- A how-to: the time the writer gave and the difficulty.
    when chapter_layout = 'how_to' then jsonb_build_object(
      'total_minutes', (fields ->> 'total_minutes')::numeric,
      'difficulty', fields ->> 'difficulty')
  end;
$$;

comment on function public.layout_fields_summary(text, jsonb) is
  'Internal: a recipe''s total minutes and diet, or a how-to''s total minutes and difficulty, for a cookbook''s contents (COOK-4c).';

revoke all on function public.layout_fields_summary(text, jsonb) from public, anon, authenticated;

/**
 * story_page_chapters: the story page's chapter list, readable chapters for readers and every
 * live one for the owner (S1-E3-03). COOK-4c adds each chapter's layout and, for a recipe or a
 * how-to, layout_fields_summary() of the fields the caller may see (the draft's for the owner,
 * the published ones for readers).
 *
 * Inputs: the story's id; whether the caller owns it. Returns: a JSON array in reading order.
 * Raises nothing. Where it fits: get_story_page().
 */
create or replace function public.story_page_chapters(target_story_id uuid, is_owner boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'code', listed.code,
      'number', listed.number,
      'kind', listed.kind,
      'kind_number', listed.kind_number,
      'title', listed.title,
      'status', listed.status,
      'published_at', listed.first_published_at,
      'edited_at', listed.edited_at,
      'word_count', listed.word_count,
      'layout', listed.layout,
      'layout_summary', public.layout_fields_summary(listed.layout, listed.layout_fields)
    ) order by listed.number), '[]'::jsonb)
  from (
    select chapters.code,
      row_number() over (order by chapters.position) as number,
      chapters.kind,
      case when chapters.kind = 'chapter' then
        count(*) filter (where chapters.kind = 'chapter') over (order by chapters.position) end as kind_number,
      case when is_owner then chapters.draft_title else chapters.published_title end as title,
      chapters.status,
      chapters.first_published_at,
      chapters.edited_at,
      case when is_owner then chapters.word_count else chapters.published_word_count end as word_count,
      chapters.layout,
      case when is_owner then chapters.draft_layout_fields else chapters.published_layout_fields end as layout_fields
    from public.chapters
    where chapters.story_id = target_story_id
      and chapters.deleted_at is null
      and (is_owner or public.chapter_is_readable(chapters.id))
  ) as listed;
$$;
