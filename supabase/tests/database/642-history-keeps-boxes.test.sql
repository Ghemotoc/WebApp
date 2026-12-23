-- Database tests for History in recipes and how-to guides (S1-E3-18; CLAUDE.md rules 1 and 15).
-- What it proves:
-- - every version keeps the boxes beside its words: a save, a publish, an update, a restore and
--   the version a writer doesn't pick;
-- - a restore brings boxes and words back together, and what was there before stays in History;
-- - a version without boxes, or with the boxes of the other layout, changes nothing in a recipe;
-- - a photo deleted since then leaves its place empty, in the boxes and in the words, and nothing
--   else is lost;
-- - only the writer sees and restores the boxes (allowed and denied), and nobody calls the helpers.
-- No new table or policy: chapter_revisions_select_own is S1-E3-02a's.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, another member).
begin;

create extension if not exists pgtap with schema extensions;

select plan(32);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- A recipe with one ingredient and one step, and a photo of the dish when a picture ID is given.
create function pg_temp.recipe(item text, step text, picture_id text default null) returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'serves', '{"amount": 4, "unit": "people"}'::jsonb, 'prep_minutes', 10,
    'ingredients', jsonb_build_array(jsonb_build_object('item', item)),
    'steps', jsonb_build_array(jsonb_build_object('text', step)),
    'picture', case when picture_id is not null then jsonb_build_object('id', picture_id, 'alt', 'The dish') end));
$$;
-- The newest version with these words, as the caller sees it: only the columns a writer may read (S1-E10-32).
create function pg_temp.version_saying(words text, out id uuid, out layout_fields jsonb) language sql as $$
  select id, layout_fields from public.chapter_revisions where body = words order by created_at desc limit 1;
$$;
-- The writer's draft version now, which a save and a restore must name.
create function pg_temp.draft_version(chapter_code text) returns integer language sql as $$
  select chapters.draft_version from public.chapters where chapters.code = chapter_code;
$$;
-- One save as the editor makes it: the words first, then the boxes.
create function pg_temp.save_recipe(chapter_code text, words text, boxes jsonb) returns text language plpgsql as $$
begin
  perform public.save_chapter_draft(chapter_code, 'Supa', words, pg_temp.draft_version(chapter_code));
  return public.save_chapter_layout_fields(chapter_code, boxes, pg_temp.draft_version(chapter_code)) ->> 'status';
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

update public.feature_flags set is_enabled = true where key = 'recipe_templates';
-- adult_writer's (…01) seed story gets a recipe in draft, and two photos of the writer's own.
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, layout, draft_version)
values ('64200000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000001',
  '00000000-0000-4000-8000-000000000001', 'boxes001', 97, '', '', 'recipe', 1);
-- Recipes are for Non-fiction stories (COOK-1).
update public.stories set category_id = (select id from public.categories where slug = 'nonfiction_essays')
where id = '00000000-0000-4000-9000-000000000001';
insert into public.picture_checks (id, user_id, kind, chapter_id, bucket, path, status)
values
  ('64200000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'chapter_picture',
   '64200000-0000-4000-9000-000000000001', 'chapter-images', '64200000-0000-4000-9000-000000000001/11111111-1111-4111-8111-642000000001.webp', 'passed'),
  ('64200000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001', 'chapter_picture',
   '64200000-0000-4000-9000-000000000001', 'chapter-images', '64200000-0000-4000-9000-000000000001/11111111-1111-4111-8111-642000000002.webp', 'passed');

/* ---------- 1. A save keeps the boxes with the words it replaces ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.save_recipe('boxes001', 'Boxes: cartofi.', pg_temp.recipe('Cartofi', 'Fierbe cartofii.')),
  'saved', 'the writer saves the first recipe');
select is(pg_temp.save_recipe('boxes001', 'Boxes: linte.', pg_temp.recipe('Linte', 'Fierbe lintea.')),
  'saved', 'then changes it');
select is((pg_temp.version_saying('Boxes: cartofi.')).layout_fields #>> '{ingredients,0,item}', 'Cartofi',
  'the version of the first words holds the first boxes');

/* ---------- 2. A restore brings both back ---------- */

create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;
insert into named select 'cartofi', (pg_temp.version_saying('Boxes: cartofi.')).id;
create temporary table answers (label text primary key, answer jsonb) on commit drop;
grant all on answers to anon, authenticated;
insert into answers select 'cartofi',
  public.restore_chapter_version((select id from named where label = 'cartofi'), pg_temp.draft_version('boxes001'));
select is((select answer ->> 'status' from answers where label = 'cartofi'), 'saved', 'the first recipe is restored');
select is((select draft_layout_fields #>> '{ingredients,0,item}' from public.chapters where code = 'boxes001'), 'Cartofi',
  'its boxes are back in the draft');
select is((select draft_body from public.chapters where code = 'boxes001'), 'Boxes: cartofi.', 'and its words');
select is((select answer #>> '{layout_fields,steps,0,text}' from answers where label = 'cartofi'), 'Fierbe cartofii.',
  'the answer holds the boxes for the screen');
select is((select answer ->> 'body' from answers where label = 'cartofi'), 'Boxes: cartofi.', 'and the words');
select is((pg_temp.version_saying('Boxes: linte.')).layout_fields #>> '{ingredients,0,item}', 'Linte',
  'what was there before stays in History, boxes included');

/* ---------- 3. Publishing keeps them too ---------- */

select is(public.publish_chapter('boxes001') ->> 'outcome', 'ok', 'the recipe goes live');
select is((select layout_fields #>> '{ingredients,0,item}' from public.chapter_revisions
           where reason = 'published' and chapter_id = '64200000-0000-4000-9000-000000000001'), 'Cartofi',
  'the published version holds its boxes');
select pg_temp.save_recipe('boxes001', 'Boxes: fasole.', pg_temp.recipe('Fasole', 'Fierbe fasolea.'));
select public.update_published_chapter('boxes001');
select is((select layout_fields #>> '{ingredients,0,item}' from public.chapter_revisions
           where reason = 'edited' and chapter_id = '64200000-0000-4000-9000-000000000001'), 'Fasole',
  'and so does the updated one');

/* ---------- 4. The version a writer doesn't pick ---------- */

select is(public.keep_unpicked_chapter_version('boxes001', 'Supa', 'Boxes: telefon.',
    pg_temp.recipe('Mazăre', 'Fierbe mazărea.')) ->> 'status', 'kept', 'this device''s recipe is kept');
select is((pg_temp.version_saying('Boxes: telefon.')).layout_fields #>> '{ingredients,0,item}', 'Mazăre',
  'with its boxes');
select is(public.keep_unpicked_chapter_version('boxes001', 'Supa', 'Boxes: telefon.',
    pg_temp.recipe('Mazăre', 'Fierbe mazărea.')) ->> 'status', 'already_kept', 'once');
select is(public.keep_unpicked_chapter_version('boxes001', 'Supa', 'Boxes: telefon.',
    pg_temp.recipe('Năut', 'Fierbe năutul.')) ->> 'status', 'kept', 'the same words with other boxes are another version');
select is(public.keep_unpicked_chapter_version('boxes001') ->> 'status', 'already_kept',
  'the saved draft is in History already, with its boxes');
select throws_ok($$ select public.keep_unpicked_chapter_version('boxes001', 'Supa', 'Boxes: x.', '{"steps": 5}') $$,
  '23514', null, 'boxes that break a rule are refused');

/* ---------- 5. A version without boxes ---------- */

reset role;
insert into public.chapter_revisions (id, chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields)
values
  ('64200000-0000-4000-a000-000000000001', '64200000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'autosave', 'Supa', 'Boxes: din vechime.', null),
  ('64200000-0000-4000-a000-000000000002', '64200000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
   '00000000-0000-4000-8000-000000000001', 'autosave', 'Scaun', 'Boxes: ghid.', '{"materials": [{"item": "Lemn"}], "steps": []}');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.restore_chapter_version('64200000-0000-4000-a000-000000000001', pg_temp.draft_version('boxes001')) ->> 'status',
  'no_boxes', 'a version from before the boxes were kept is not restored in a recipe');
select is(public.restore_chapter_version('64200000-0000-4000-a000-000000000002', pg_temp.draft_version('boxes001')) ->> 'status',
  'no_boxes', 'nor is one with the boxes of a guide');
select is((select draft_body || '/' || (draft_layout_fields #>> '{ingredients,0,item}') from public.chapters where code = 'boxes001'),
  'Boxes: fasole./Fasole', 'and the draft stays as it is');
-- The words "layout: " keep the answer "ok" from being read as a test of its own.
select 'layout: ' || public.set_chapter_layout('boxes001', 'prose');
select is(public.restore_chapter_version('64200000-0000-4000-a000-000000000001', pg_temp.draft_version('boxes001')) ->> 'status',
  'saved', 'in a written chapter its words come back as before');
select is((select count(*)::integer from public.chapter_revisions
           where body = 'Boxes: fasole.' and reason = 'autosave' and layout_fields is null), 1,
  'a written chapter''s version keeps no boxes');
select 'layout: ' || public.set_chapter_layout('boxes001', 'recipe');

/* ---------- 6. A photo deleted since then ---------- */

select pg_temp.save_recipe('boxes001', E'![The dish](picture:64200000-0000-4000-8000-000000000001)\n\nBoxes: poze.\n\n![Pan](picture:64200000-0000-4000-8000-000000000002)',
  pg_temp.recipe('Ceapă', 'Taie ceapa.', '64200000-0000-4000-8000-000000000001')
    || '{"steps": [{"text": "Taie ceapa.", "picture": {"id": "64200000-0000-4000-8000-000000000002", "alt": "Pan"}}]}');
select public.keep_unpicked_chapter_version('boxes001');
insert into named select 'poze', id from public.chapter_revisions where body like '%Boxes: poze.%' order by created_at desc limit 1;
reset role;
update public.picture_checks set deleted_at = now() where id = '64200000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into answers select 'poze',
  public.restore_chapter_version((select id from named where label = 'poze'), pg_temp.draft_version('boxes001'));
select is((select answer ->> 'status' from answers where label = 'poze'), 'saved', 'a version with a deleted photo comes back');
select is((select draft_layout_fields -> 'picture' from public.chapters where code = 'boxes001'), null, 'the deleted photo''s place is empty');
select is((select draft_layout_fields #>> '{steps,0,picture,id}' from public.chapters where code = 'boxes001'),
  '64200000-0000-4000-8000-000000000002', 'the other photo stays');
select is((select draft_body from public.chapters where code = 'boxes001'),
  E'Boxes: poze.\n\n![Pan](picture:64200000-0000-4000-8000-000000000002)', 'and the words lose only the deleted photo');
select is(public.save_chapter_layout_fields('boxes001', (select answer -> 'layout_fields' from answers where label = 'poze'),
    pg_temp.draft_version('boxes001')) ->> 'status', 'saved', 'the restored boxes can be saved again');

/* ---------- 7. Only the writer ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((select count(*)::integer from public.chapter_revisions where chapter_id = '64200000-0000-4000-9000-000000000001'), 0,
  'another member doesn''t see the versions or their boxes');
select is(public.restore_chapter_version((select id from named where label = 'cartofi'), 1) ->> 'status', 'not_found',
  'nor restores one');
select throws_ok($$ select public.checked_layout_fields('recipe', '{}', gen_random_uuid()) $$, '42501', null,
  'a member can''t call the inner helpers');
select pg_temp.sign_out();
select throws_ok($$ select public.restore_chapter_version('64200000-0000-4000-a000-000000000001', 1) $$, '42501', null,
  'a visitor can''t restore a version');

select * from finish();
rollback;
