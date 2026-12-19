-- Database tests for COOK-4d: print a whole cookbook (board K07b, cookbooks plan
-- YFJRH3naopEcA5ej2SaAQG).
-- What it proves:
-- - cookbook_print() gives a signed-in reader the story's title, the writer's @username and the
--   published recipes and how-tos in book order, each with its number among the readable
--   chapters and its published fields;
-- - prose chapters and drafts never print, not even for the writer;
-- - a signed-out visitor gets nothing (visitors read only a teaser of a writer's chapters), and
--   anon can't call the function at all.
-- No new table or policy.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, a reader).
-- Test data: chapters inserted directly on the second seed story; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- A published recipe, a published prose chapter, a published how-to and a draft recipe.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout,
  draft_layout_fields, published_layout_fields)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4d01', 1,
   'Dumplings', 'x', 2, 'published', 'Dumplings', 'Boil them.', 2, now(), 'recipe',
   '{"prep_minutes": 10}', '{"prep_minutes": 30, "steps": [{"text": "Boil them."}]}'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4d02', 2,
   'After', 'x', 3, 'published', 'After', 'The lift stopped.', 3, now(), 'prose', null, null),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4d03', 3,
   'A stool', 'x', 2, 'published', 'A stool', 'Saw it.', 2, now(), 'how_to',
   null, '{"total_minutes": 240, "steps": [{"text": "Saw it."}]}');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, layout, draft_layout_fields)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4d04', 4,
   'Plum jam', 'x', 2, 'draft', 'recipe', '{"prep_minutes": 20}');
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. A signed-in reader ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(
  (select jsonb_agg(chapter ->> 'code') from jsonb_array_elements(
     public.cookbook_print('the-girl-who-fixed-radios-seed02') -> 'chapters') as chapter),
  '["cook4d01", "cook4d03"]'::jsonb,
  'a reader gets the published recipes and how-tos in book order, without prose or drafts');
select is(
  (public.cookbook_print('the-girl-who-fixed-radios-seed02') -> 'chapters' -> 1 ->> 'number')::integer,
  3, 'each chapter keeps its number among the readable chapters');
select is(
  public.cookbook_print('the-girl-who-fixed-radios-seed02') -> 'chapters' -> 0 -> 'fields' -> 'prep_minutes',
  '30'::jsonb, 'the fields are the published ones');
select is(
  public.cookbook_print('the-girl-who-fixed-radios-seed02') ->> 'writer_handle',
  -- A literal: a signed-in reader can't read profiles.handle directly (members read people
  -- through the public profile view), so the seed handle of adult_writer is spelled out.
  'adult_writer',
  'the book names the writer''s @username');

/* ---------- 2. The writer ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  jsonb_array_length(public.cookbook_print('the-girl-who-fixed-radios-seed02') -> 'chapters'), 2,
  'the writer''s own draft recipe doesn''t print');

/* ---------- 3. Visitors ---------- */

select set_config('request.jwt.claims', '', true);
select is(public.cookbook_print('the-girl-who-fixed-radios-seed02'), null,
  'a signed-out caller gets nothing');
select set_config('role', 'anon', true);
select throws_ok($$ select public.cookbook_print('the-girl-who-fixed-radios-seed02') $$, '42501', null,
  'anon can''t call cookbook_print');

select * from finish();

rollback;
