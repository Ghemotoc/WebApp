-- Database test: the Together page (S1-E11-95).
-- What it proves: the two new blocks have their field rules; the page is live, passes Publish, keeps
-- the drawing's order and its "More to try" box, and never states a joining age or that the forums
-- are busy; Publish refuses a comment before any line, a comment without words, lists of different
-- lengths and a link to another site, and takes the lock and flag pictures.
-- Personas: none. Test data: the live page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('try_comments', 'two_lists')),
  13, 'the two new blocks have their thirteen fields');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table together_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'together';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(together_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from together_live,
    jsonb_array_elements(together_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 4. The page itself.
select is(
  (select cardinality(public.landing_page_problems('information', together_live.content))
   from together_live),
  0, 'the live Together page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from together_live,
     jsonb_array_elements(together_live.content -> 'blocks') with ordinality as blocks (block, place)),
  array['hero', 'try_comments', 'two_lists', 'picture_cards', 'steps', 'questions', 'more_links',
    'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from together_live
   where together_live.content::text
     ~* 'magic coffin|no card needed|from 13|13 and over|busy|thousands|mii de'), 0,
  'the page states no joining age and never says the forums are busy');

-- 5 to 7. The story's lines and their comments.
select ok('blocks.1.en.talk_lines.0:bad_line' = any(pg_temp.problems_with('try_comments',
    array['en', 'talk_lines'], E'bookfox | Nice.\n# One line.')),
  'Publish refuses a comment that comes before any line');
select ok(exists (select 1 from unnest(pg_temp.problems_with('try_comments',
    array['ro', 'talk_lines'], E'# One line.\nbookfox | ')) as found
    where found like 'blocks.1.ro.talk_lines.1:bad_line'),
  'Publish refuses a comment without words');
select is(
  public.landing_together_problems(
    '{"kind": "try_comments", "en": {"talk_lines": "# A. | open\n> ink | B"}, "ro": {"talk_lines": "# A.\nink | B"}}'::jsonb,
    'blocks.1'),
  '{}'::text[], 'a line with its mark and the writer''s answer are fine');

-- 8 to 10. The two lists and the pictures.
select ok(exists (select 1 from unnest(pg_temp.problems_with('two_lists', array['en', 'left_lines'],
    E'One | a\nTwo | b')) as found where found like 'blocks.2%left_lines%'),
  'Publish refuses a list of another length in one language');
select ok('blocks.2.en.right_link:bad_line' = any(pg_temp.problems_with('two_lists',
    array['en', 'right_link'], 'See more | https://example.com')),
  'Publish refuses a link to another site');
select ok(
  (select together_live.content::text like '%| lock | Blocked |%'
     and together_live.content::text like '%| flag | Report |%' from together_live),
  'two cards show the padlock and the report flag');

select * from finish();
rollback;
