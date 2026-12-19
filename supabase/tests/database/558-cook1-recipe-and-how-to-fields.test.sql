-- Database tests for COOK-1: recipe and how-to chapters (cookbooks and guides, brief
-- YFJRH3naopEcA5ej2SaAQG "Build plan").
-- What it proves:
-- - recipe and how_to are offered only on a Non-fiction story and only while the
--   recipe_templates flag is on; the old layouts still work everywhere;
-- - clean_layout_fields() tidies the fields, drops unknown keys and refuses a bad value;
--   layout_fields_missing() lists what publishing needs;
-- - save_chapter_layout_fields(): only the writer, only a recipe or how-to, with the draft
--   version check;
-- - publishing a recipe with a required field empty is refused; once filled, readers get the
--   fields through get_chapter(), and a prose chapter carries none.
-- No new table or policy: chapters' policies are tested elsewhere; the new functions check the
-- owner themselves.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, another member).
-- Test data: chapters inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- Back to the test's own role, for set-up only staff or the database may do (flags, a story's
-- category) and for the internal helpers, which no client role may call.
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'none', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- A chapter of the first seed story, as the editor's "New chapter" makes it.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
        'cookrec1', 96, 'Plum dumplings', 'My grandmother made these every September.');

/* ---------- 1. Where the two layouts are offered ---------- */

update public.feature_flags set is_enabled = false where key = 'recipe_templates';
update public.stories set category_id = (select id from public.categories where slug = 'nonfiction_essays')
where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_layout('cookrec1', 'recipe'), 'not_allowed',
  'while recipe_templates is off, a recipe isn''t offered');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'recipe_templates';
update public.stories set category_id = (select id from public.categories where slug = 'fiction')
where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_layout('cookrec1', 'how_to'), 'not_allowed',
  'a Fiction story gets no how-to');
select is(public.set_chapter_layout('cookrec1', 'poem'), 'ok', 'the old layouts still work on any story');
select pg_temp.as_owner();
update public.stories set category_id = (select id from public.categories where slug = 'nonfiction_essays')
where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_layout('cookrec1', 'recipe'), 'ok',
  'a Non-fiction story''s chapter becomes a recipe while the flag is on');

/* ---------- 2. Tidying and the required fields ---------- */

select pg_temp.as_owner();
select is(public.clean_layout_fields('recipe',
    '{"serves": {"amount": 4, "unit": " people "}, "ingredients": [{"heading": "For the dough"}, {}], "junk": 1}'),
  '{"serves": {"amount": 4, "unit": "people"}, "ingredients": [{"heading": "For the dough"}], "steps": [], "tips": [], "allergens": [], "diet": []}'::jsonb,
  'fields are tidied: spaces trimmed, empty rows and unknown keys dropped');
select throws_ok($$ select public.clean_layout_fields('recipe', '{"allergens": ["bacon"]}') $$, '23514', null,
  'an allergen that isn''t on the EU list is refused');
select throws_ok($$ select public.clean_layout_fields('how_to', '{"difficulty": "hard"}') $$, '23514', null,
  'a difficulty that isn''t easy, some practice or advanced is refused');
select is(public.layout_fields_missing('recipe', '{"serves": {"amount": 4}, "ingredients": [{"heading": "x"}]}'),
  array['time', 'ingredients', 'steps'], 'a heading alone isn''t an ingredient; time and steps are missing too');
select is(public.layout_fields_missing('how_to', '{}'), array['difficulty', 'time', 'materials', 'steps'],
  'a how-to needs difficulty, time, materials and steps');
select is(public.layout_fields_missing('how_to',
    public.clean_layout_fields('how_to', '{"difficulty": "easy", "total_minutes": 60, "risky_work": true,
      "materials": [{"item": "pine batten"}], "steps": [{"text": "Saw it."}]}')),
  array['safety_notes'], 'a how-to with sharp or power tools, heat or chemicals needs safety notes');

/* ---------- 3. Saving the fields ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.save_chapter_layout_fields('cookrec1', '{"serves": {"amount": 4}}',
    (select draft_version from public.chapters where code = 'cookrec1')) ->> 'status', 'saved',
  'the writer saves part of the recipe');
select is(public.save_chapter_layout_fields('cookrec1', '{}', -1) ->> 'status', 'conflict',
  'a stale version changes nothing');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.save_chapter_layout_fields('cookrec1', '{}',
    (select draft_version from public.chapters where code = 'cookrec1')) ->> 'status', 'not_found',
  'another member can''t save someone else''s fields');
select pg_temp.sign_out();
select throws_ok($$ select public.save_chapter_layout_fields('cookrec1', '{}', 1) $$, '42501', null,
  'a visitor who isn''t signed in can''t save fields');

/* ---------- 4. Publishing and reading ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.publish_chapter('cookrec1') $$, '23514', null,
  'a recipe with required fields empty can''t be published');
select is(public.save_chapter_layout_fields('cookrec1',
    '{"serves": {"amount": 4, "unit": "people"}, "prep_minutes": 20, "cook_minutes": 15,
      "ingredients": [{"quantity": 12, "item": "plums"}], "steps": [{"text": "Boil them.", "timer_minutes": 15}]}',
    (select draft_version from public.chapters where code = 'cookrec1')) -> 'missing', '[]'::jsonb,
  'once filled in, nothing is missing');
select lives_ok($$ select public.publish_chapter('cookrec1') $$, 'and the recipe is published');
select pg_temp.as_owner();
select is((select published_layout_fields #> '{ingredients,0,item}' from public.chapters where code = 'cookrec1'),
  '"plums"'::jsonb, 'publishing copies the draft fields to the published ones');

-- A published recipe and a published prose chapter on the second seed story, as the play reader
-- test (429) lays them out, for what readers get.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout,
  draft_layout_fields, published_layout_fields)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cookrd01', 1,
   'Dumplings', 'x', 2, 'published', 'Dumplings', 'Boil them.', 2, now(), 'recipe',
   '{}', '{"ingredients": [{"quantity": 12, "item": "plums"}]}'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cookrd02', 2,
   'After', 'x', 3, 'published', 'After', 'The lift stopped.', 3, now(), 'prose', null, null);
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'cookrd01') #> '{layout_fields,ingredients,0,item}',
  '"plums"'::jsonb, 'a reader gets the recipe''s fields with the chapter');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'cookrd02') -> 'layout_fields', 'null'::jsonb,
  'a prose chapter carries no fields');

select * from finish();

rollback;
