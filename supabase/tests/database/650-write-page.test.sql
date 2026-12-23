-- Database test: the Write page with the editor on top and the Story Atlas's sample map
-- (S1-E11-93).
-- What it proves: the Atlas map block has its field rules; the Write page is live with its editor
-- in the hero, passes Publish and kept its "More to try" box; Publish refuses a tie to someone who
-- isn't in the list, an unknown kind of tie, a tie of kind custom without words, an area without
-- its number, a picture or tint a card can't have, an unknown closing picture and an unsafe link.
-- Personas: none. Test data: the live Write page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind = 'atlas_map'),
  6, 'the Atlas map block has its six fields');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table write_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'write';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(write_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from write_live,
    jsonb_array_elements(write_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 5. The page itself.
select is(
  (select cardinality(public.landing_page_problems('information', write_live.content)) from write_live),
  0, 'the live Write page passes Publish');
select is(
  (select write_live.content #>> '{blocks,0,showcase}' from write_live), 'tool',
  'the hero draws the page''s editor');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from write_live, jsonb_array_elements(write_live.content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'try_editor', 'three_ways', 'atlas_map', 'picture_cards', 'steps', 'questions', 'more_links', 'closing'],
  'the sections are in the drawing''s order, with "More to try" still above the last band');
select is(
  (select count(*)::int from write_live
   where write_live.content::text ~* 'magic coffin|no card needed'), 0,
  'the page says nothing the public pages may not say');

-- 6 to 9. The Atlas map's lines.
select ok('blocks.3.en.ties:bad_line' = any(pg_temp.problems_with('atlas_map', array['en', 'ties'],
    'Mara Rus | loves | Somebody Else')),
  'Publish refuses a tie to someone who is not in the list');
select ok(exists (select 1 from unnest(pg_temp.problems_with('atlas_map', array['ro', 'ties'],
    'Mara Rus | marries | Teo Stan')) as found where found like 'blocks.3.ro.ties.0:bad_line'),
  'Publish refuses a kind of tie the Story Atlas does not have');
select ok(exists (select 1 from unnest(pg_temp.problems_with('atlas_map', array['en', 'ties'],
    'Mara Rus | custom | Teo Stan')) as found where found like 'blocks.3.en.ties.0:bad_line'),
  'a tie of kind custom needs its own words');
select ok(exists (select 1 from unnest(pg_temp.problems_with('atlas_map', array['en', 'areas'],
    E'Characters | ten\nRelationships | 11')) as found where found like 'blocks.3.en.areas.0:bad_line'),
  'Publish refuses an area without its number');

-- 10. The cards' new pictures and tints.
select ok(exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    E'One | words | byline | item | orange\nTwo | words | cover | item | sky')) as found
    where found like '%.en.cards.0:bad_line')
  and not exists (select 1 from unnest(pg_temp.problems_with('picture_cards', array['en', 'cards'],
    E'One | words | byline | item | orange\nTwo | words | cover | item | sky')) as found
    where found like '%.en.cards.1:bad_line'),
  'a card takes one of the five tints and nothing else');

-- 11. The closing band's picture.
select ok('blocks.8.closing_picture:unknown' = any(
    pg_temp.problems_with('closing', array['closing_picture'], 'cat')),
  'Publish refuses a closing picture that is not one of the four');

-- 12 and 13. The map's link.
select ok('blocks.3.link:bad_link' = any(
    pg_temp.problems_with('atlas_map', array['link'], '//elsewhere.example')),
  'Publish refuses an unsafe link under the Atlas map');
select ok('blocks.3.link:empty' = any(pg_temp.problems_with('atlas_map', array['link'], '')),
  'the Atlas map''s link needs its address');

select * from finish();
rollback;
