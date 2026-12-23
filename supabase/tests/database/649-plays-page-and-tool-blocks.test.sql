-- Database test: the Plays page and the product pages' own blocks (S1-E11-92).
-- What it proves: the four new block kinds have field rules; the Plays page is live in both
-- languages with a try box in its hero; Publish refuses a card line the page can't draw, a
-- different number of cards per language, an unknown tint and an unsafe or missing second link; a
-- hero with a try box needs no picture description; visitors can't call the internal checks.
-- Personas: none. Test data: the live Plays page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- 1. Every new kind has its field rules, so the editor draws its fields.
select is(
  (select count(distinct rules.block_kind)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('picture_cards', 'closing', 'try_play', 'rename_cast')),
  4, 'the four product page blocks have field rules');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table plays_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'plays';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(plays_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from plays_live,
    jsonb_array_elements(plays_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 4. The page is live, passes the checks and opens with its try box.
select is(public.landing_page('plays') ->> 'state', 'live', 'the Plays page is live');
select is(
  (select cardinality(public.landing_page_problems('information', plays_live.content)) from plays_live),
  0, 'the live Plays page passes Publish, with no picture description in its hero');
select is(
  (select plays_live.content #>> '{blocks,0,showcase}' from plays_live), 'tool',
  'the hero draws the page''s try box');

-- 5 and 6. The cards' lines.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    E'One | words | film | item\nTwo | words | list | item')) as found
    where found like '%cards%bad_line%'),
  'Publish refuses a card with a picture the page does not draw');
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    E'One | words | list | item\nTwo | words | list | item')) as found
    where found like '%cards:lines_wrong_number'),
  'Publish refuses a different number of cards per language');

-- 7. The tint.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('closing', array['tint'], 'orange')) as found
    where found like '%.tint:unknown'),
  'Publish refuses a tint that is not one of the five');

-- 8 to 10. The closing band's second link.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('closing', array['link'], '//elsewhere.example')) as found
    where found like '%.link:bad_link'),
  'Publish refuses an unsafe second link');
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('closing', array['link'], '')) as found
    where found like '%.link:empty'),
  'Publish asks for the address of a second link that has words');
select is(
  cardinality(pg_temp.problems_with('closing', array['link'], '/discover/all/classics?category=plays')),
  0, 'one of our own pages with a query is a fine second link');

-- 11. A character's name longer than the box takes.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with('rename_cast', array['ro', 'name'], repeat('a', 25))) as found
    where found like '%.ro.name:too_long'),
  'Publish refuses a name longer than 24 letters');

-- 12. The checks are internal: visitors have no way to call them.
set local role anon;
select throws_ok(
  $$select public.landing_tool_problems('{}'::jsonb, 'blocks.1')$$, '42501', null,
  'a visitor can''t call the internal check');
reset role;

select * from finish();
rollback;
