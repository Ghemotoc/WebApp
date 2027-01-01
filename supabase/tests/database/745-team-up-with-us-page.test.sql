-- Database test: the partners page "Team up with us" (S1-E20-16).
-- What it proves: the page is live at its old address in ten languages, passes Publish, keeps the
-- drawing's order and never says that it already has partners; its links go to our own pages;
-- Publish knows the four new icons and still refuses an unknown one, and a hero with a picture that
-- shows a screen still needs its description.
-- Personas: none. Test data: the live page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create temporary table partners_live on commit drop as
  select live.content, live.languages
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'partners';

create function pg_temp.problems_with(field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(partners_live.content, array['blocks'] || field_path, to_jsonb(new_value)))
  from partners_live;
$$;

-- 1 to 4. The page itself.
select is((select public.landing_page_problems('information', content) from partners_live),
  '{}'::text[], 'the live page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from partners_live, jsonb_array_elements(content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'icon_cards', 'closing'], 'the sections are in the drawing''s order');
select is((select cardinality(languages) from partners_live), 10, 'the page is complete in ten languages');
select is((select content #>> '{blocks,0,en,title}' from partners_live), 'Team up with us',
  'it opens with its new title');

-- 5 and 6. Its words.
select ok((select content::text not ilike '%who we work with%' from partners_live),
  'nothing on it says that it already has partners');
select is(
  (select count(distinct lines.line)::int
   from partners_live,
     unnest(array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as language_code,
     unnest(string_to_array(content #>> array['blocks', '1', language_code, 'icon_lines'], E'\n')) as lines (line)
   where lines.line ~ '> /c/(teachers|book-clubs)$'),
  20, 'two cards link to a page of ours in each of the ten languages');

-- 7. The pages it links to are live.
select is(
  (select count(*)::int from unnest(array['teachers', 'book-clubs']) as slug
   where public.landing_page(slug) ->> 'state' = 'live'),
  2, 'both pages it links to are live');

-- 8 to 10. What Publish accepts.
select is(pg_temp.problems_with(array['1', 'en', 'icon_lines'],
    E'One | Words | cap\nTwo | Words | library\nThree | Words | pen\nFour | Words | megaphone'),
  '{}'::text[], 'the four new icons are known');
select is(pg_temp.problems_with(array['1', 'en', 'icon_lines'],
    E'One | Words | rocket\nTwo | Words | library\nThree | Words | pen\nFour | Words | megaphone'),
  array['blocks.1.en.icon_lines.0:bad_line'], 'an unknown icon is refused');
select ok(pg_temp.problems_with(array['0', 'showcase'], 'editor')
    @> array['blocks.0.ro.showcase_alt:empty', 'blocks.0.en.showcase_alt:empty'],
  'a drawing of one of our screens still needs its description');

select * from finish();
rollback;
