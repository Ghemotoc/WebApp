-- Database test: the "More to try" box on the public pages (S1-E11-100).
-- What it proves: the box is live on five pages, just above the last band, in both languages, and
-- each page still passes Publish; its links go only to live pages; Publish refuses an address on
-- another site, a line without words, four links and a different number of links per language.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The live pages, and their box with its place (positions start at 1).
create temporary table live_pages on commit drop as
  select pages.slug, (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages;
create temporary table boxes on commit drop as
  select live_pages.slug, live_pages.content, blocks.block, blocks.place,
         jsonb_array_length(live_pages.content -> 'blocks') as block_count
  from live_pages,
    jsonb_array_elements(live_pages.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = 'more_links'
    -- The page for teachers has a second box, with lists for a lesson (S1-E5-37; test 705).
    and blocks.block ->> 'id' <> 'teachers-reading';

-- Publish's problems after one text of the Plays page's box is changed in one language.
create function pg_temp.problems_with(language_code text, new_links text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(boxes.content, array['blocks', (boxes.place - 1)::text, language_code, 'links'],
      to_jsonb(new_links)))
  from boxes where boxes.slug = 'plays';
$$;

-- 1 to 3. The five pages.
select ok((select array_agg(slug) from boxes) @> array['plays', 'write', 'read', 'together', 'teachers'],
  'the five live pages show the box (pages made later bring their own)');
select is((select count(*)::int from boxes where place <> block_count - 1), 0,
  'the box stands just above each page''s last band');
select is(
  (select count(*)::int from boxes where cardinality(public.landing_page_problems('information', content)) > 0),
  0, 'the five pages pass Publish');

-- 4. Every link to a public page opens one that is live.
select is_empty(
  $$select lines.link_line
    from boxes, unnest(array['en', 'ro']) as languages (code),
      regexp_split_to_table(boxes.block #>> array[languages.code, 'links'], E'\n') as lines (link_line)
    where lines.link_line like '%/c/%'
      and not exists (select 1 from live_pages
        where live_pages.slug = btrim(split_part(lines.link_line, '/c/', 2))
          and live_pages.content is not null)$$,
  'no link opens a public page that is not live');

-- 5 to 8. What Publish refuses.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('en', E'A | b | //elsewhere.example\nB | b | /c/write')) as found
    where found like '%links%bad_line%'),
  'Publish refuses a link to another site');
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('en', E'A | | /c/write\nB | b | /c/write')) as found
    where found like '%links%bad_line%'),
  'Publish refuses a link that does not say what waits there');
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('en', E'A | b | /a\nB | b | /b\nC | b | /c\nD | b | /d')) as found
    where found like '%links:lines_wrong_number'),
  'Publish refuses four links');
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('ro', 'A | b | /c/write')) as found
    where found like '%links:lines_wrong_number'),
  'Publish refuses a different number of links per language');

select * from finish();
rollback;
