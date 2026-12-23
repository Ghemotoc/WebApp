-- Database test: the Read page (S1-E11-94).
-- What it proves: the four new blocks have their field rules; the page is live, passes Publish, keeps
-- the drawing's order and its "More to try" box, and never states a joining age; Publish refuses a
-- passage of two lines, a chapter address that isn't one, a classic without its book, the classics
-- without a link and a picture that does not exist.
-- Personas: none. Test data: the live page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('try_reader', 'classics_languages', 'trending_row', 'completed_row')),
  11, 'the four new blocks have their eleven fields');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table read_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'read';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(read_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from read_live,
    jsonb_array_elements(read_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 4. The page itself.
select is(
  (select cardinality(public.landing_page_problems('information', read_live.content))
   from read_live),
  0, 'the live Read page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from read_live,
     jsonb_array_elements(read_live.content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'try_reader', 'trending_row', 'classics_languages', 'picture_cards',
    'completed_row', 'questions', 'more_links', 'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from read_live
   where read_live.content::text
     ~* 'magic coffin|no card needed|from 13|13 and over|de clasici|{{classicsCount}} de '), 0,
  'the page states no joining age and leaves the Romanian "de" to the count');

-- 5 to 7. The passage.
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_reader', array['en', 'passage_lines'],
    E'One.\nTwo.')) as found where found like 'blocks.1%passage_lines%'),
  'Publish refuses a passage of two lines');
select ok('blocks.1.ro.chapter_path:bad_line' = any(pg_temp.problems_with('try_reader',
    array['ro', 'chapter_path'], 'https://example.com/chapter')),
  'Publish refuses a chapter that is not on the site');
select is(pg_temp.problems_with('try_reader', array['en', 'chapter_path'], '/s/dubliners/abc123'),
  '{}'::text[], 'another chapter of the site is fine');

-- 8 to 10. The classics and the new pictures.
select ok(exists (select 1 from unnest(pg_temp.problems_with('classics_languages',
    array['en', 'classic_lines'], E'en | English | Marley was dead.\nfr | Français | Pendant | Verne'))
    as found where found like 'blocks.3.en.classic_lines.0:bad_line'),
  'Publish refuses a classic without its book');
select ok('blocks.3.link:empty' = any(pg_temp.problems_with('classics_languages', array['link'], '')),
  'the classics need the link their words promise');
select ok(exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    'One | Two | sundial | Three | pink')) as found where found like 'blocks.4.en.cards%'),
  'Publish refuses a picture that does not exist');

select * from finish();
rollback;
