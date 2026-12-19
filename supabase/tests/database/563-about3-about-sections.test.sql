-- Database test: the About us page's own sections (ABOUT-3, board v5.8; Robert, 19 Dec 2026,
-- 16:29 UTC). What it proves: the nine new block kinds have field rules; Publish refuses a line
-- that doesn't follow its format (an unknown icon, photo or UN goal, a source that isn't https,
-- a stop without a title) and an unsafe link; the cover wall answers visitors with a list of at
-- most 18 cards, and only its own grants let them call it.
-- Personas: none. Test data: the live About us page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

-- 1. Every new kind has its field rules, so the editor draws its fields.
select is(
  (select count(distinct rules.block_kind)::int
   from public.landing_block_field_rules() as rules
   where rules.block_kind in ('mission_values', 'name_meanings', 'founder_story', 'person_facts',
     'big_numbers', 'goal_cards', 'journey', 'icon_tiles', 'help_band')),
  9, 'the nine About us sections have field rules');

-- The live page's content, and a helper that changes one field and lists Publish's problems.
create temporary table about_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'about';

create function pg_temp.problems_with(block_place int, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(about_live.content, array['blocks', block_place::text] || field_path,
      to_jsonb(new_value)))
  from about_live;
$$;

-- 2. The live page passes as it is.
select is(
  (select cardinality(public.landing_page_problems('information', about_live.content)) from about_live),
  0, 'the live About us page passes Publish');

-- 3. A journey stop with an icon the page doesn't draw is refused.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(7, array['en', 'stops'],
    E'rocket | Age 14 | A forum | words\nspark | Now | The platform | words | now')) as found
    where found like '%stops%bad_line%'),
  'Publish refuses a journey stop with an unknown icon');

-- 4. A stop without a title is refused.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(7, array['en', 'stops'],
    E'pen | Age 14 |  | words\nspark | Now | The platform | words | now')) as found
    where found like '%stops%bad_line%'),
  'Publish refuses a journey stop without a title');

-- 5. A value with a photo the page doesn't have is refused.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(1, array['en', 'values'],
    E'One | words | beach | credit\nTwo | words | road | credit\nThree | words | journal | credit')) as found
    where found like '%values%bad_line%'),
  'Publish refuses a value with an unknown photo');

-- 6. A UN goal the page doesn't support is refused.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(6, array['en', 'goals'],
    E'7 | Clean energy | words')) as found
    where found like '%goals%bad_line%'),
  'Publish refuses a UN goal the page does not support');

-- 7. A source that isn't an https address is refused.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(5, array['en', 'sources'],
    E'Old source | http://example.test/page')) as found
    where found like '%sources%bad_line%'),
  'Publish refuses a source without an https address');

-- 8. Meet Robert's button refuses an unsafe link.
select ok(
  exists (select 1 from unnest(pg_temp.problems_with(4, array['link'], 'javascript:alert(1)')) as found
    where found like '%link%'),
  'Publish refuses an unsafe link on Meet Robert''s button');

-- 9. Visitors and members may call the cover wall; nobody else gets it by default.
select ok(
  has_function_privilege('anon', 'public.about_cover_wall()', 'execute')
  and has_function_privilege('authenticated', 'public.about_cover_wall()', 'execute'),
  'visitors and members may ask for the About us cover wall');

-- 10. The wall is a list of at most 18 cards.
set local role anon;
select ok(
  jsonb_typeof(public.about_cover_wall()) = 'array'
  and jsonb_array_length(public.about_cover_wall()) <= 18,
  'the cover wall answers a visitor with at most 18 story cards');

select * from finish();
rollback;
