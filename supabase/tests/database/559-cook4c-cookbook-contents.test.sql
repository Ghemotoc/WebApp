-- Database tests for COOK-4c: a cookbook's contents (board K05, cookbooks plan
-- YFJRH3naopEcA5ej2SaAQG).
-- What it proves:
-- - get_story_page()'s chapter list carries each chapter's layout and, for a recipe or a how-to,
--   a summary of the published fields for readers: a recipe's total minutes and diet, a guide's
--   total minutes and difficulty; prose carries a null summary;
-- - the writer's own list sums up the draft fields instead;
-- - layout_fields_summary() is internal: no client role can call it.
-- No new table or policy.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, a reader).
-- Test data: chapters inserted directly on the second seed story; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- The chapter list's row for one chapter code, as the caller sees it.
create function pg_temp.listed(chapter_code text) returns jsonb language sql as $$
  select chapter from jsonb_array_elements(
      public.get_story_page('the-girl-who-fixed-radios-seed02') -> 'chapters') as chapter
  where chapter ->> 'code' = chapter_code;
$$;
grant execute on function pg_temp.listed(text) to authenticated, anon;

-- A published recipe (with a different draft), a published how-to and a published prose chapter.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout,
  draft_layout_fields, published_layout_fields)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4c01', 1,
   'Dumplings', 'x', 2, 'published', 'Dumplings', 'Boil them.', 2, now(), 'recipe',
   '{"prep_minutes": 10, "diet": []}',
   '{"prep_minutes": 30, "cook_minutes": 15, "diet": ["vegetarian"], "ingredients": [{"item": "plums"}]}'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4c02', 2,
   'A stool', 'x', 2, 'published', 'A stool', 'Saw it.', 2, now(), 'how_to',
   null, '{"total_minutes": 240, "difficulty": "some_practice", "steps": [{"text": "Saw it."}]}'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4c03', 3,
   'After', 'x', 3, 'published', 'After', 'The lift stopped.', 3, now(), 'prose', null, null);
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. What readers get ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.listed('cook4c01') -> 'layout_summary',
  '{"total_minutes": 45, "diet": ["vegetarian"]}'::jsonb,
  'a reader gets a recipe''s total minutes and diet from the published fields');
select is(pg_temp.listed('cook4c02') -> 'layout_summary',
  '{"total_minutes": 240, "difficulty": "some_practice"}'::jsonb,
  'a reader gets a how-to''s time and difficulty');
select is(pg_temp.listed('cook4c03') ->> 'layout', 'prose', 'every chapter says its layout');
select is(pg_temp.listed('cook4c03') -> 'layout_summary', 'null'::jsonb, 'prose carries no summary');

/* ---------- 2. What the writer gets ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.listed('cook4c01') -> 'layout_summary', '{"total_minutes": 10, "diet": []}'::jsonb,
  'the writer''s own list sums up the draft');

/* ---------- 3. Internal only ---------- */

select throws_ok($$ select public.layout_fields_summary('recipe', '{}') $$, '42501', null,
  'a member can''t call the internal summary');

select * from finish();

rollback;
