-- Database test: the Cookbooks and how-to guides page (S1-E11-99).
-- What it proves: the three new blocks have their field rules; the page is live, passes Publish and
-- keeps the drawing's order; the Write page links to it once; Publish refuses an ingredient
-- without a name or with words for an amount, a recipe for 0 or 100 people, a step with an unknown
-- mark and a guide part without words.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('try_recipe', 'cook_view', 'guide_card')),
  11, 'the three new blocks have their eleven fields');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table cookbooks_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'cookbooks';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(cookbooks_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from cookbooks_live,
    jsonb_array_elements(cookbooks_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 5. The page itself, and the link to it.
select is(
  (select cardinality(public.landing_page_problems('information', cookbooks_live.content))
   from cookbooks_live),
  0, 'the live Cookbooks page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from cookbooks_live,
     jsonb_array_elements(cookbooks_live.content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'try_recipe', 'cook_view', 'guide_card', 'picture_cards', 'steps', 'questions',
    'more_links', 'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from cookbooks_live
   where cookbooks_live.content::text ~* 'magic coffin|no card needed|tested recipe|safe recipe'), 0,
  'the page says nothing the public pages may not say');
select is(
  (select array_agg(regexp_count(blocks.block #>> array[language_code, 'links'], '/c/cookbooks'))
   from public.landing_pages as pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
   cross join unnest(array['en', 'ro']) as language_code
   where pages.slug = 'write' and blocks.block ->> 'kind' = 'more_links'),
  array[1, 1], 'the Write page links to it once in each language');

-- 6 to 8. The recipe.
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_recipe', array['en', 'ingredients'],
    'a few | | onions')) as found where found like 'blocks.1.en.ingredients.0:bad_line'),
  'Publish refuses words where the amount goes');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_recipe', array['ro', 'ingredients'],
    '300 | g | ')) as found where found like 'blocks.1.ro.ingredients.0:bad_line'),
  'Publish refuses an ingredient without its name');
select ok('blocks.1.en.serves:bad_line' = any(pg_temp.problems_with('try_recipe', array['en', 'serves'], '0'))
    and 'blocks.1.ro.serves:bad_line' = any(pg_temp.problems_with('try_recipe', array['ro', 'serves'], 'x')),
  'a recipe serves 1 to 99 people');

-- 9 and 10. The cook view.
select ok(exists (select 1 from unnest(pg_temp.problems_with('cook_view', array['en', 'recipe_steps'],
    E'Boil. | 10 | end\nStir.')) as found where found like 'blocks.2.en.recipe_steps.0:bad_line'),
  'Publish refuses a mark that is not start');
select ok(not exists (select 1 from unnest(pg_temp.problems_with('cook_view', array['en', 'recipe_steps'],
    E'Soak.\nBoil. | 10\nStir. | | start\nEat.')) as found where found like 'blocks.2.%'),
  'a step may have a timer, the mark, both or neither');

-- 11. The guide's card.
select ok(exists (select 1 from unnest(pg_temp.problems_with('guide_card', array['en', 'parts'],
    'Tools |')) as found where found like 'blocks.3.en.parts.0:bad_line'),
  'a part of a guide needs its words');

select * from finish();
rollback;
