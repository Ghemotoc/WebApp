-- Database test: icons beside the rows of two public pages (S1-E20-25).
-- What it proves: For teachers and Together are live with one icon for each row and keep their words
-- and languages; Publish refuses a name that draws nothing and accepts a block without icons.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create temporary table icon_blocks on commit drop as
  select pages.slug, pages.page_type, live.content, live.languages, blocks.block, blocks.place - 1 as place
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where (pages.slug, blocks.block ->> 'kind') in (('teachers', 'facts_table'), ('together', 'two_lists'));

create function pg_temp.problems_with(page_slug text, icon_names text)
returns text[]
language sql
as $$
  select public.landing_page_problems(page_type,
    jsonb_set(content, array['blocks', place::text, 'row_icons'], to_jsonb(icon_names)))
  from icon_blocks where slug = page_slug;
$$;

-- 1 to 4. The two pages.
select is((select block ->> 'row_icons' from icon_blocks where slug = 'teachers'),
  'tag, lock, megaphone, signature, globe', 'For teachers has an icon for each of its five facts');
select is((select jsonb_array_length(block #> '{en,entries}') from icon_blocks where slug = 'teachers'), 5,
  'the facts are still five');
select is((select block ->> 'row_icons' from icon_blocks where slug = 'together'),
  'chats_circle, users_three', 'Together has an icon beside forums and one beside spaces');
select is((select min(cardinality(languages)) from icon_blocks), 10, 'both pages stay complete in ten languages');

-- 5. Nothing but the icons changed: the version before, with the icons, is the live one.
select is(
  (select count(*)::int
   from public.landing_pages as pages
   join icon_blocks on icon_blocks.slug = pages.slug
   cross join lateral (
     select versions.content from public.landing_page_versions as versions
     where versions.page_id = pages.id and versions.status = 'published'
     order by versions.published_at desc offset 1 limit 1
   ) as earlier
   where jsonb_set(earlier.content, array['blocks', icon_blocks.place::text, 'row_icons'],
     icon_blocks.block -> 'row_icons') = icon_blocks.content),
  2, 'both pages keep every word they had');

-- 6 to 8. What Publish accepts.
select is(pg_temp.problems_with('teachers', 'tag, rocket'),
  array[(select 'blocks.' || place || '.row_icons:unknown' from icon_blocks where slug = 'teachers')],
  'an unknown icon is refused');
select is(pg_temp.problems_with('teachers', ''), '{}'::text[], 'a block may have no icons');
select is(pg_temp.problems_with('together', 'globe,scales'), '{}'::text[],
  'the names may stand without a space between them');

select * from finish();
rollback;
