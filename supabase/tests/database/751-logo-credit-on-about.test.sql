-- Database test for the illustrator's name on About us (S1-E20-27).
-- What it proves: the line about the sleeping cat names the illustrator once in each of the ten
-- languages, the block keeps its four lines, staff could publish the page, and it is still open in
-- every language.
-- Who runs it: CI's database job. What it checks: migration s1_e20_27_logo_credit_on_about.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- What visitors read now: the block "What's in a name", one row for each language.
create temporary table about_page on commit drop as
select live.* from public.landing_pages as pages
cross join lateral public.landing_page_live_version(pages.id) as live
where pages.slug = 'about';
create temporary table name_lines on commit drop as
select languages.code, blocks.block #>> array[languages.code, 'meanings'] as meanings
from about_page
cross join lateral jsonb_array_elements(about_page.content -> 'blocks') as blocks (block)
cross join unnest(public.interface_language_codes()) as languages (code)
where blocks.block ->> 'id' = 'about-name';

select is(
  (select count(*)::integer from name_lines
   where regexp_count(meanings, 'Nicole Salazar Gomez') = 1
     and meanings ~ 'Nicole Salazar Gomez[^|]*\| cat'),
  10, 'the line about the cat names the illustrator once in every language');
select is(
  (select string_agg(code, ', ') from name_lines where regexp_count(meanings, E'\\n') <> 3),
  null, 'the block still has four lines');
select is(
  (select public.landing_page_problems('information', content) from about_page), array[]::text[],
  'staff could publish the page as it is');
select is(
  (select cardinality(languages) from about_page), 10, 'the page is open in ten languages');

select * from finish();
rollback;
