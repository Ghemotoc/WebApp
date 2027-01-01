-- Database test: the page "Where to post your writing online" (S1-E20-22).
-- What it proves: the new block has its field rules; the page is live in ten languages, passes
-- Publish and keeps the drawing's order; every link on it goes to one of our own pages; Write and
-- the Help page on who can read a story link to it in every language, and what stood there stays;
-- Publish refuses an unknown icon, a link to another site, one card alone, a card with a writer's
-- choice without its words, and a fifth link in a "More to try" box.
-- Personas: none. Test data: the live pages, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select array_agg(rules.field_name order by rules.field_name) from public.landing_block_field_rules() as rules
   where rules.block_kind = 'icon_cards'),
  array['body', 'heading', 'icon_lines'], 'the new block has its three fields');

-- The live pages' content, and helpers that change one place and list Publish's problems.
create temporary table where_live on commit drop as
  select pages.slug, live.content, live.languages
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug in ('where-to-post-your-writing', 'write');

create function pg_temp.problems_with(field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(where_live.content, array['blocks'] || field_path, to_jsonb(new_value)))
  from where_live where where_live.slug = 'where-to-post-your-writing';
$$;

-- 2 to 5. The page itself.
select is(
  (select public.landing_page_problems('information', where_live.content)
   from where_live where where_live.slug = 'where-to-post-your-writing'),
  '{}'::text[], 'the live page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from where_live,
     jsonb_array_elements(where_live.content -> 'blocks') with ordinality as blocks (block, place)
   where where_live.slug = 'where-to-post-your-writing'),
  array['hero', 'icon_cards', 'facts_table', 'icon_cards', 'questions', 'closing'],
  'the sections are in the drawing''s order');
select is(
  (select cardinality(where_live.languages) from where_live
   where where_live.slug = 'where-to-post-your-writing'),
  10, 'the page is complete in ten languages');
select is(
  (select where_live.content #>> '{search,en,title}' from where_live
   where where_live.slug = 'where-to-post-your-writing'),
  'Where to post your writing online: 4 things to check', 'search engines get their own title');

-- 6. The forums and the guide it links to are there.
select is(
  (select count(*)::int from public.forums
   where forums.slug in ('feedback-swap', 'poetry-swaps')),
  2, 'both forums it links to exist');

-- 7 to 9. The links to it, and what already stood there.
select is(
  (select blocks.block #>> '{en,links}'
   from where_live, jsonb_array_elements(where_live.content -> 'blocks') as blocks (block)
   where where_live.slug = 'write' and blocks.block ->> 'kind' = 'more_links'),
  E'Story Atlas | Keep track of characters and places | /c/story-atlas\nPlays | Type a scene and the layout follows | /c/plays\nCookbooks | Recipes and how-to guides, step by step | /c/cookbooks\nWhere to post your writing online | Four things to check before you post | /c/where-to-post-your-writing',
  'Write links to it, after the three links it had');
select is(
  (select count(*)::int
   from where_live, jsonb_array_elements(where_live.content -> 'blocks') as blocks (block),
     unnest(where_live.languages) as codes (language_code)
   where where_live.slug = 'write' and blocks.block ->> 'kind' = 'more_links'
     and cardinality(public.landing_plan_lines(blocks.block #>> array[codes.language_code, 'links'])) = 4),
  10, 'Write has the fourth link in ten languages');
select is(
  (select count(*)::int from public.cms_live_versions('help_page') as live
   where live.entry_key = 'how-to-choose-who-reads'
     and live.content ->> 'body' like E'%.\n\n[%](/c/where-to-post-your-writing)\n\n## %'),
  10, 'the Help page links to it at the end of its first section, in ten languages');

-- 10 to 16. What Publish refuses, and what it lets through.
select ok(exists (select 1 from unnest(pg_temp.problems_with(array['1', 'en', 'icon_lines'],
    E'One | Words | key\nTwo | Words | rocket\nThree | Words | chat\nFour | Words | tag')) as found
    where found like 'blocks.1.en.icon_lines.1:bad_line'),
  'Publish refuses an icon the page can''t draw');
select ok(cardinality(pg_temp.problems_with(array['3', 'en', 'icon_lines'],
    E'One | Words | key | sky | There > https://other.test\nTwo | Words | eye\nThree | Words | chat')) > 0,
  'Publish refuses a card''s link to another site');
select ok(cardinality(pg_temp.problems_with(array['3', 'en', 'icon_lines'],
    E'One | Words | key | sky | There > //other.test\nTwo | Words | eye\nThree | Words | chat')) > 0,
  'Publish refuses a card''s link that starts with two slashes');
select is(pg_temp.problems_with(array['3', 'en', 'icon_lines'],
    E'One | Words | key | | Plays > /c/plays\nTwo | Words | eye\nThree | Words | chat | pink'),
  '{}'::text[], 'a card may leave out its tint or its links');
select ok(cardinality(pg_temp.problems_with(array['1', 'ro', 'icon_lines'], 'Unul | Cuvinte | key')) > 0,
  'Publish refuses one card alone');
select ok(exists (select 1 from unnest(pg_temp.problems_with(array['0', 'ro', 'showcase_text'], '')) as found
    where found = 'blocks.0.ro.showcase_text:empty'),
  'Publish refuses the card with a writer''s choice without its words');
select ok(cardinality(public.landing_tool_problems(
    '{"kind": "more_links",
      "en": {"links": "A | a | /a\nB | b | /b\nC | c | /c\nD | d | /d\nE | e | /e"},
      "ro": {"links": "A | a | /a\nB | b | /b\nC | c | /c\nD | d | /d\nE | e | /e"}}'::jsonb, 'blocks.0')) > 0,
  'Publish refuses a fifth link in a "More to try" box');

select * from finish();
rollback;
