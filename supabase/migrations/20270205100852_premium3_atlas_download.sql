-- PREMIUM-3: Download the Atlas (Robert, 30 Nov 2026; board E43).
--
-- What it adds: one function, atlas_download(), that hands the writer every Story Atlas row of one
-- story, or of every book of its series in order, so the browser can build the PDF (pdfmake,
-- src/lib/pdf/planToPdf.ts). Nothing is stored: the file is made on the writer's device.
-- Who calls it: src/features/atlas/api/atlasDownload.ts. What it calls: my_live_story_id(),
-- can_use_premium('atlas_pdf') (PREMIUM-1) and picture_state_json() for the character pictures.
-- No new table, so no new policy: the function reads only the caller's own rows.

/*
 * atlas_download_story_rows(): the Story Atlas rows of one story, table by table, the same
 * tables Download my data puts in a story's plan (src/features/data-export/lib/planForWord.ts),
 * without the user ID (the file may go to an editor; CLAUDE.md rule 15). Internal: only
 * atlas_download() calls it, after checking the story is the caller's.
 *
 * @param target_story_id - one of the caller's live stories
 * @returns { table name: [rows] }
 */
create function public.atlas_download_story_rows(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'story_plans', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_plans as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_plan_acts', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_plan_acts as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_characters', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_characters as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_character_fields', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_character_fields as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_character_relationships', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_character_relationships as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_bible_sections', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_bible_sections as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_bible_entries', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_bible_entries as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_events', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_events as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_plans', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_plans as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_plan_characters', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_plan_characters as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'chapter_scenes', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.chapter_scenes as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_ideas', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_ideas as rows where rows.story_id = target_story_id), '[]'::jsonb),
    'story_marketing', coalesce((select jsonb_agg(to_jsonb(rows) - 'user_id')
      from public.story_marketing as rows where rows.story_id = target_story_id), '[]'::jsonb),
    -- Chapter names only: the plan prints "Chapter 3: The storm", never the chapter's text.
    'chapters', coalesce((select jsonb_agg(jsonb_build_object('id', chapters.id,
        'story_id', chapters.story_id, 'position', chapters.position,
        'draft_title', chapters.draft_title, 'deleted_at', chapters.deleted_at))
      from public.chapters where chapters.story_id = target_story_id
        and chapters.deleted_at is null), '[]'::jsonb));
$$;

comment on function public.atlas_download_story_rows(uuid) is
  'PREMIUM-3: one story''s Story Atlas rows for the Atlas PDF, without user IDs. Internal.';

revoke execute on function public.atlas_download_story_rows(uuid) from public, anon, authenticated;

/*
 * atlas_download(): what the Atlas PDF holds (board E43, "Download the Atlas").
 *
 * The writer picks "This book" or "Whole series"; the series is every book in the order the
 * writer set (PREMIUM-2a). Premium closed and a free writer: refused with the hint 'premium', and
 * the screen shows the Premium note instead (board E44). Download my data keeps the plan file for
 * everyone (PREMIUM-3: "Download my data keeps plan file for everyone"), so nothing is lost.
 *
 * @param story_slug - one of the caller's live stories
 * @param whole_series - true for every book of the story's series; a story in no series gives
 *   the one book either way
 * @returns { outcome: 'ok', series: { name, slug } or null, books: [{ id, slug, title,
 *   language_code, tables, pictures: { character ID: picture state } }] } or { outcome: 'not_found' }
 * @raises insufficient_privilege when signed out, or with hint 'premium' when the writer can't
 *   use the Atlas download
 */
create function public.atlas_download(story_slug text, whole_series boolean)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
  target_series public.story_series;
begin
  -- Step 1: a signed-in writer, their own live story, and the premium check (PREMIUM-1).
  if (select auth.uid()) is null then
    raise exception 'Sign in to download your Atlas.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  if not public.can_use_premium('atlas_pdf') then
    raise exception 'Downloading the Atlas is part of premium.'
      using errcode = 'insufficient_privilege', hint = 'premium';
  end if;

  -- Step 2: the story's series, when the writer asked for the whole series and it has one.
  if coalesce(whole_series, false) then
    select series.* into target_series from public.story_series as series
    join public.story_series_stories as books on books.series_id = series.id
    where books.story_id = target_story_id and series.user_id = (select auth.uid());
  end if;

  -- Step 3: the books, in the series' order or the one book, each with its rows and the states
  -- of its characters' pictures (only a picture that passed the picture check is drawn).
  return jsonb_build_object(
    'outcome', 'ok',
    'series', case when target_series.id is null then null
      else jsonb_build_object('name', target_series.name, 'slug', target_series.slug) end,
    'books', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', stories.id, 'slug', stories.slug, 'title', stories.title,
          'language_code', stories.language_code,
          'tables', public.atlas_download_story_rows(stories.id),
          'pictures', coalesce((select jsonb_object_agg(characters.id,
              public.picture_state_json(picture_checks))
            from public.story_characters as characters
            join public.picture_checks on picture_checks.id = characters.picture_id
              and picture_checks.deleted_at is null
            where characters.story_id = stories.id), '{}'::jsonb))
        order by book_order.position)
      from public.stories
      join (
        select books.story_id, books.position from public.story_series_stories as books
        where books.series_id = target_series.id
        union all
        select target_story_id, 1 where target_series.id is null
      ) as book_order on book_order.story_id = stories.id
      where stories.user_id = (select auth.uid()) and stories.deleted_at is null), '[]'::jsonb));
end;
$$;

comment on function public.atlas_download(text, boolean) is
  'PREMIUM-3: the Story Atlas rows of one story or its whole series for the Atlas PDF (board E43). '
  'Owner only; premium atlas_pdf, else hint premium.';

revoke execute on function public.atlas_download(text, boolean) from public, anon;
grant execute on function public.atlas_download(text, boolean) to authenticated;
