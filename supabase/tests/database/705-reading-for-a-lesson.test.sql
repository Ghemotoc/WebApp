-- Database test: the box with three lists for a lesson on the page for teachers (S1-E5-37).
-- What it proves: the box stands once on the live page, under the first four weeks; it links to the
-- three lists in every language the page has; the lists are genres that exist; and the page passes
-- Publish.
-- Personas: none. Test data: the live page.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- The live page's blocks with their place (from 1).
create temporary table teacher_blocks on commit drop as
  select live.content, blocks.block, blocks.place
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = 'teachers';

-- Each language's lines of the box.
create temporary table reading_lines on commit drop as
  select words.key as language_code, btrim(split_part(line, '|', 3)) as address, line
  from teacher_blocks
  cross join lateral jsonb_each(teacher_blocks.block) as words (key, value)
  cross join lateral regexp_split_to_table(words.value ->> 'links', E'\n') as line
  where teacher_blocks.block ->> 'id' = 'teachers-reading' and jsonb_typeof(words.value) = 'object';

select is((select count(*)::integer from teacher_blocks where block ->> 'id' = 'teachers-reading'), 1,
  'the page for teachers has the box once');
select is(
  (select place from teacher_blocks where block ->> 'id' = 'teachers-reading'),
  (select place + 1 from teacher_blocks where block ->> 'kind' = 'timeline'),
  'the box stands under the first four weeks');
select is(
  (select count(distinct language_code)::integer from reading_lines
   where language_code in ('en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt')), 10,
  'the box has its words in the ten languages of the site');
select is_empty(
  $$select language_code from reading_lines group by language_code
    having array_agg(address order by address)
      <> array['/discover/g/fables', '/discover/g/fairy_tales', '/discover/g/short_stories']$$,
  'every language links to the same three lists');
select is(
  (select count(*)::integer from public.genres
   where slug in ('fables', 'fairy_tales', 'short_stories')), 3,
  'the three lists are genres of the site');
select is(
  (select cardinality(public.landing_page_problems('information', content)) from teacher_blocks limit 1), 0,
  'the page passes Publish');

select * from finish();
rollback;
