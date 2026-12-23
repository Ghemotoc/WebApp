-- Database tests for pictures inside recipes and how-to guides (story S1-E3-14, COOK-4g).
-- What it proves:
-- - clean_layout_fields() keeps a picture of the dish or finished piece and one on each step,
--   and refuses a wrong ID and a picture without alt text;
-- - a step with a picture and no words is kept in a draft but doesn't count as a step for
--   publishing;
-- - save_chapter_layout_fields(): the writer's own picture saves, another member's is refused;
-- - readers get the pictures with the fields, and each one's state through the chapter's text, as
--   in a written chapter: a picture taken down never comes with a file.
-- No new table or policy: the storage rules read the chapter's text and are tested in 185.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, another member).
-- Test data: chapters and picture rows inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'none', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

/* ---------- 1. Tidying ---------- */

select is(public.clean_layout_fields('recipe',
    '{"picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "  Dumplings on a plate ", "junk": 1},
      "steps": [{"text": "Mash.", "picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "Mash"}}]}') - array['ingredients', 'tips', 'allergens', 'diet'],
  '{"picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "Dumplings on a plate"},
    "steps": [{"text": "Mash.", "picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "Mash"}}]}'::jsonb,
  'a recipe keeps the photo of the dish and a step''s picture, tidied');
select is(public.clean_layout_fields('how_to',
    '{"picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "The stool"},
      "steps": [{"text": "Saw.", "check": "It stands.", "picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "A saw"}}]}') - array['materials', 'tools'],
  '{"picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "The stool"},
    "steps": [{"text": "Saw.", "check": "It stands.", "picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "A saw"}}]}'::jsonb,
  'a how-to keeps the photo of the finished piece and a step''s picture');
select is(public.clean_layout_fields('recipe', '{"picture": null, "steps": [{"text": "Boil."}]}') -> 'picture', null,
  'no picture leaves no field');
select throws_ok($$ select public.clean_layout_fields('recipe', '{"picture": {"id": "not-a-picture", "alt": "x"}}') $$,
  '23514', null, 'a picture without a well-formed ID is refused');
select throws_ok($$ select public.clean_layout_fields('recipe',
    '{"steps": [{"text": "Boil.", "picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "  "}}]}') $$,
  '23514', 'Every picture needs alt text.', 'a picture without alt text is refused');
select throws_ok($$ select public.clean_layout_fields('recipe', '{"picture": "60600000-0000-4000-8000-000000000001"}') $$,
  '23514', null, 'a picture that isn''t an object is refused');

/* ---------- 2. A step with a picture alone ---------- */

select is(jsonb_array_length(public.clean_layout_fields('recipe',
    '{"steps": [{"text": ""}, {"text": "", "picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "Dough"}}]}') -> 'steps'), 1,
  'a step with a picture and no words is kept, an empty one is dropped');
select ok('steps' = any(public.layout_fields_missing('recipe',
    '{"steps": [{"text": "", "picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "Dough"}}]}')),
  'a step without words doesn''t count when publishing');

/* ---------- 3. Saving: the writer's own pictures only ---------- */

update public.feature_flags set is_enabled = true where key = 'recipe_templates';
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, layout)
values ('60600000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000001',
  '00000000-0000-4000-8000-000000000001', 'cookpic1', 96, 'Dumplings', 'Boil them.', 'recipe');
insert into public.picture_checks (id, user_id, kind, chapter_id, bucket, path, status)
values
  ('60600000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'chapter_picture',
   '60600000-0000-4000-9000-000000000001', 'chapter-images', '60600000-0000-4000-9000-000000000001/11111111-1111-4111-8111-606000000001.webp', 'passed'),
  ('60600000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000007', 'chapter_picture',
   '60600000-0000-4000-9000-000000000001', 'chapter-images', '60600000-0000-4000-9000-000000000001/22222222-2222-4222-8222-606000000002.webp', 'passed');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.save_chapter_layout_fields('cookpic1',
    '{"picture": {"id": "60600000-0000-4000-8000-000000000001", "alt": "Dumplings"}}',
    (select draft_version from public.chapters where code = 'cookpic1')) ->> 'status', 'saved',
  'allowed: the writer''s own picture saves with the recipe');
select throws_ok($$ select public.save_chapter_layout_fields('cookpic1',
    '{"picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "Dumplings"}}',
    (select draft_version from public.chapters where code = 'cookpic1')) $$,
  '23514', 'That picture isn''t one of yours (S1-E3-14).', 'denied: another member''s picture as the photo of the dish');
select throws_ok($$ select public.save_chapter_layout_fields('cookpic1',
    '{"steps": [{"text": "Boil.", "picture": {"id": "60600000-0000-4000-8000-000000000002", "alt": "Pot"}}]}',
    (select draft_version from public.chapters where code = 'cookpic1')) $$,
  '23514', 'That picture isn''t one of yours (S1-E3-14).', 'denied: another member''s picture on a step');
select pg_temp.as_owner();
select is((select draft_layout_fields #>> '{picture,id}' from public.chapters where code = 'cookpic1'),
  '60600000-0000-4000-8000-000000000001', 'a refused save changes nothing');

/* ---------- 4. What readers get ---------- */

update public.chapters set status = 'published', published_title = 'Dumplings',
  published_body = '![Dumplings](picture:60600000-0000-4000-8000-000000000001)' || E'\n\nBoil them.',
  published_word_count = 2, first_published_at = now(), published_layout_fields = draft_layout_fields,
  story_id = '00000000-0000-4000-9000-000000000002'
where code = 'cookpic1';
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'cookpic1') #>> '{layout_fields,picture,alt}',
  'Dumplings', 'a reader gets the picture''s place and alt text with the fields');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'cookpic1') #>> '{pictures,60600000-0000-4000-8000-000000000001,state}',
  'visible', 'and its state with the chapter');
select pg_temp.as_owner();
update public.picture_checks set status = 'removed' where id = '60600000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'cookpic1') #>> '{pictures,60600000-0000-4000-8000-000000000001,path}',
  null, 'a picture taken down comes without a file');

select * from finish();

rollback;
