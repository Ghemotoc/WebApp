-- Database test: the Story Atlas page (S1-E11-97).
-- What it proves: the two new blocks have their field rules; the page is live, passes Publish, keeps
-- the drawing's order and promises nothing the Story Atlas doesn't do; the Write and Plays pages
-- link to it and no longer to the Help page; Publish refuses a missing part, an unknown part of a
-- character's page, a chapter without a number, a note of an unknown kind and a shared character
-- without a chapter.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('try_atlas', 'plan_share')
      or (rules.block_kind = 'questions' and rules.field_name = 'note')),
  20, 'the two new blocks have their nineteen fields and questions its line');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table atlas_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'story-atlas';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(atlas_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from atlas_live,
    jsonb_array_elements(atlas_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 5. The page itself, and the links to it.
select is(
  (select cardinality(public.landing_page_problems('information', atlas_live.content))
   from atlas_live),
  0, 'the live Story Atlas page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from atlas_live,
     jsonb_array_elements(atlas_live.content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'try_atlas', 'plan_share', 'picture_cards', 'steps', 'questions', 'more_links',
    'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from atlas_live
   where atlas_live.content::text
     ~* 'magic coffin|no card needed|fills itself|find(s)? mistakes|automatically'), 0,
  'the page promises nothing the Story Atlas does not do');
select is(
  (select array_agg(array[
      regexp_count(live.content::text, '/c/story-atlas') > 0,
      regexp_count(live.content::text, '/help/how-to-story-atlas') > 0])
   from public.landing_pages as pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug in ('write', 'plays')),
  array[array[true, false], array[true, false]],
  'the Write and Plays pages link to it, not to the Help page');

-- The ways on, in every language (S1-E21-04): the guide about a character, and the Help page.
select is(
  (select array_agg(languages.code) from atlas_live, unnest(public.interface_language_codes()) as languages (code)
   where not exists (
     select 1 from jsonb_array_elements(atlas_live.content -> 'blocks') as blocks (block)
     where blocks.block ->> 'kind' = 'more_links' and blocks.block -> languages.code ->> 'links'
       like '%| /guides/characters/making-characters-people-care-about')), null,
  'every language leads to the guide about building a character');
select is(
  (select array_agg(languages.code) from atlas_live, unnest(public.interface_language_codes()) as languages (code)
   where not exists (
     select 1 from jsonb_array_elements(atlas_live.content -> 'blocks') as blocks (block)
     where blocks.block -> languages.code ->> 'note' like '%/help/how-to-story-atlas)')), null,
  'and to the Help page');

-- The sample plan.
select ok('blocks.1.en.areas:count' = any(pg_temp.problems_with('try_atlas', array['en', 'areas'],
    E'Characters | 10\nRelationships | 11')),
  'the plan has its five parts');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_atlas', array['ro', 'sheet_lines'],
    'shoes | Red.')) as found where found like 'blocks.1.ro.sheet_lines.0:bad_line'),
  'Publish refuses a part a character''s page does not have');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_atlas', array['en', 'act_chapters'],
    'Act 1 | one | Fifteen | Mara | 2400 | published')) as found
    where found like 'blocks.1.en.act_chapters.0:bad_line'),
  'Publish refuses a chapter without a number');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_atlas', array['en', 'idea_lines'],
    'dream | Mara | Fly.')) as found where found like 'blocks.1.en.idea_lines.0:bad_line'),
  'Publish refuses a note of an unknown kind');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_atlas', array['en', 'ties'],
    'Mara Rus | Nobody | family')) as found where found like 'blocks.1.en.ties%'),
  'Publish refuses a relationship with somebody who is not on the map');

-- 11 and 12. The shared plan and the new pictures.
select ok(exists (select 1 from unnest(pg_temp.problems_with('plan_share', array['en', 'shared_cast'],
    E'Mara | Alto | 1\nTeo | Friend')) as found where found like 'blocks.2.en.shared_cast.1:bad_line'),
  'Publish refuses a shared character without a chapter');
select ok(exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    'One | Two | sculpture | Three | pink')) as found where found like 'blocks.3.en.cards%'),
  'Publish refuses a picture that does not exist');

-- 15 to 18. The guides lead here, and one of them to the prompts (S1-E21-04).
create temporary table newest_guides on commit drop as
  select distinct on (versions.entry_key, versions.language_code)
    versions.entry_key, versions.language_code, versions.content, public.cms_content_problems(versions) as problems
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.market_code is null and versions.status = 'published'
  order by versions.entry_key, versions.language_code, versions.show_from desc, versions.published_at desc;
select is((select array_agg(distinct linked.languages) from (
    select count(*)::integer as languages from newest_guides
    where regexp_count(content::text, '\]\(/c/story-atlas\)') = 1 group by entry_key) as linked),
  array[cardinality(public.interface_language_codes())], 'a guide that links to the Story Atlas page does so in every language');
select is((select count(distinct entry_key)::integer from newest_guides
           where content::text like '%](/c/story-atlas)%'), 10, 'ten guides link to it');
select is((select count(*)::integer from newest_guides where entry_key = 'finding-a-story-idea'
             and regexp_count(content #>> '{steps,7,body}', '\]\(/prompts\)') = 1),
  cardinality(public.interface_language_codes()), 'the guide on story ideas links to the prompts in every language');
select is((select array_agg(entry_key || ' ' || language_code) from newest_guides
           where cardinality(problems) > 0 and content::text ~ '\]\(/(c/story-atlas|prompts)\)'), null,
  'and every guide with a new link passes Publish in the editor');

select * from finish();
rollback;
