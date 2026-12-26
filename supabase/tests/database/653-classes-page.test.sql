-- Database test: the Classes page (S1-E11-96).
-- What it proves: the three new blocks have their field rules; the page is live at /c/teachers,
-- passes Publish, keeps the drawing's order and its "More to try" box and never says class spaces
-- are free; Publish refuses a student without a state, more than 3 points for a chapter, more than
-- 10 points in all, and a closing button without a link.
-- Personas: none. Test data: the live page, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- 1. The field rules, so the editor draws the fields.
select is(
  (select count(*)::int from public.landing_block_field_rules() as rules
   where rules.block_kind in ('class_room', 'class_points', 'try_certificate')),
  15, 'the three new blocks have their fifteen fields');

-- The live page's content, and a helper that changes one place and lists Publish's problems.
create temporary table classes_live on commit drop as
  select (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages where pages.slug = 'teachers';

create function pg_temp.problems_with(block_kind text, field_path text[], new_value text)
returns text[]
language sql
as $$
  select public.landing_page_problems('information',
    jsonb_set(classes_live.content,
      array['blocks', (blocks.place - 1)::text] || field_path, to_jsonb(new_value)))
  from classes_live,
    jsonb_array_elements(classes_live.content -> 'blocks') with ordinality as blocks (block, place)
  where blocks.block ->> 'kind' = block_kind;
$$;

-- 2 to 4. The page itself.
select is(
  (select public.landing_page_problems('information', classes_live.content) from classes_live),
  '{}'::text[], 'the live Classes page passes Publish');
select is(
  (select array_agg(blocks.block ->> 'kind' order by blocks.place)
   from classes_live,
     jsonb_array_elements(classes_live.content -> 'blocks') with ordinality as blocks (block, place)
   -- The box with lists for a lesson came later (S1-E5-37; test 705).
   where blocks.block ->> 'id' <> 'teachers-reading'),
  array['hero', 'class_room', 'timeline', 'class_points', 'try_certificate', 'facts_table',
    'questions', 'more_links', 'closing'],
  'the sections are in the drawing''s order');
select is(
  (select count(*)::int from classes_live
   where classes_live.content::text
     ~* 'magic coffin|no card needed|from 13|13 and over|free for schools\.|pupil'), 0,
  'the page states no joining age and never says that schools join free');

-- 5 to 8. The students and the points.
select ok('blocks.1.en.student_lines.1:bad_line' = any(pg_temp.problems_with('class_room',
    array['en', 'student_lines'], E'Wren Moss | Handed in\nTeo Vale\nInk & Ivy | Draft')),
  'Publish refuses a student without what they did');
select ok('blocks.4.en.point_lines.0:bad_line' = any(pg_temp.problems_with('class_points',
    array['en', 'point_lines'], E'One | A | 4\nTwo | B | 1\nThree | C | 0')),
  'Publish refuses more than 3 points for one chapter');
select is(
  public.landing_class_problems(
    '{"kind": "class_points", "en": {"point_lines": "A | a | 3\nB | b | 3\nC | c | 3\nD | d | 2"}, "ro": {"point_lines": "A | a | 3\nB | b | 3\nC | c | 3\nD | d | 1"}}'::jsonb,
    'blocks.3'),
  array['blocks.3.en.point_lines:bad_line'], 'Publish refuses more than the week''s 10 points');
select is(public.landing_class_problems('{"kind": "words"}'::jsonb, 'blocks.0'), '{}'::text[],
  'a block of another kind has no such problems');

-- 9. The closing band's own button.
select ok('blocks.9.link:empty' = any(pg_temp.problems_with('closing', array['link'], '')),
  'Publish refuses a closing button without a link');

select * from finish();
rollback;
