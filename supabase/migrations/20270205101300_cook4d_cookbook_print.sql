-- COOK-4d: print a whole cookbook (board K07b, cookbooks plan YFJRH3naopEcA5ej2SaAQG; cookbooks go
-- live now, Robert, 18 Dec 2026, 21:34 UTC, via the cookbooks thread).
--
-- What it adds:
-- 1. cookbook_print(story_slug): everything the "Print the book" button needs in one call: the
--    story's title, the writer's @username and every published recipe and how-to the caller may
--    read, in book order, each with its code, its number among the readable chapters (the same
--    number a single printed recipe shows, "Recipe 3"), its title, its layout and its published
--    fields. Drafts never print, not even for the writer (board K07b: "only published recipes").
-- Who may call it: a signed-in reader who may read the story's whole text, the same rules as
-- get_chapter(): the story must be readable here (age, blocks, deleted, moderated, country), not
-- "In the app only" for anyone but its writer, and past the mature gate. A visitor gets null,
-- because a visitor reads only a teaser of a writer's chapters.
-- No new table, column or policy. Personal data: none beyond what the chapters already show.
-- Who calls it: the story page's Print the book button (src/features/reading/api/cookbookPrint.ts).
-- Tests: supabase/tests/database/560-cook4d-cookbook-print.test.sql.

/**
 * cookbook_print: a cookbook's published recipes and how-tos, for printing the whole book.
 *
 * Inputs: the story's address (slug).
 * Returns: {"title", "writer_handle", "chapters": [{"code", "number", "title", "layout", "fields"}]}
 *   in book order, with only readable recipe and how-to chapters (prose, poems and plays are left
 *   out); null when the caller is signed out or may not read the story's whole text.
 * Raises nothing. Where it fits: the Print the book button on the story page (K05 hero).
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
  select * into story from public.reader_visible_story(story_slug);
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

comment on function public.cookbook_print(text) is
  'A cookbook''s published recipes and how-tos with their fields, in book order, for printing the whole book; null for visitors and for readers who may not read the whole text (COOK-4d, board K07b).';

revoke all on function public.cookbook_print(text) from public;
grant execute on function public.cookbook_print(text) to authenticated;
