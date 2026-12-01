-- Database tests for the kinds of chapter (bundle CHAPTER-KINDS; Robert, 30 Nov 2026: prologue,
-- epilogue and the other unnumbered parts of a book as their own kinds of chapter).
-- What it proves:
-- - every chapter starts as a "chapter", and the column refuses a kind not in chapter_kinds();
-- - a writer marks their own chapter as the prologue (allowed), not another writer's (denied),
--   and an unknown kind is refused; a visitor can't call it at all;
-- - with a prologue, chapter one, chapter two and an epilogue out: get_chapter() says the
--   prologue's kind with no number, chapter one is chapter 1 though it is the second place, the
--   epilogue has no number, and "of N" counts chapters only (2); the story page lists the same;
-- - "Next" after the prologue is chapter 1, and after chapter two the epilogue;
-- - the editor's numbers (my_chapter_last_state()) count chapters only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;

-- Four drafts on adult_writer's "Stația meteo": the prologue, two chapters and the epilogue.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'kindpro1', 1, 'Înainte', 'Ceață.', 1, 'draft'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'kindone1', 2, 'Caietele', 'Ploaie.', 1, 'draft'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'kindtwo1', 3, 'Vântul', 'Vânt.', 1, 'draft'),
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'kindepi1', 4, 'După', 'Soare.', 1, 'draft');

-- 1. The column.
select is((select kind from public.chapters where code = 'kindone1'), 'chapter', 'a new chapter is a chapter');
select throws_ok($$ update public.chapters set kind = 'dedication' where code = 'kindone1' $$, '23514', null,
  'the column refuses a kind that isn''t on the list');

-- 2. Who may change a kind.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_kind('kindpro1', 'prologue'), 'ok', 'allowed: the writer marks their prologue');
select is(public.set_chapter_kind('kindepi1', 'epilogue'), 'ok', 'and their epilogue');
select is(public.set_chapter_kind('kindone1', 'dedication'), 'unknown_kind', 'an unknown kind is refused');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.set_chapter_kind('kindone1', 'prologue'), 'not_found',
  'denied: another member can''t change the writer''s chapter');
reset role;
select is((select kind from public.chapters where code = 'kindone1'), 'chapter', 'and it stays a chapter');
select ok(not has_function_privilege('anon', 'public.set_chapter_kind(text, text)', 'execute'),
  'denied: a visitor can''t call it');

-- 3. Published, the numbers count chapters only.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.publish_chapter(code) from (values ('kindpro1'), ('kindone1'), ('kindtwo1')) as codes (code);
select is(public.publish_chapter('kindepi1', true) ->> 'outcome', 'ok', 'the epilogue goes out as the last');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('statia-meteo-seed01', 'kindpro1') ->> 'kind', 'prologue', 'the reader is told it is the prologue');
select ok(public.get_chapter('statia-meteo-seed01', 'kindpro1') -> 'kind_number' = 'null'::jsonb,
  'with no number');
select is((public.get_chapter('statia-meteo-seed01', 'kindone1') ->> 'kind_number')::integer, 1,
  'chapter one is chapter 1 after the prologue');
select is((public.get_chapter('statia-meteo-seed01', 'kindone1') ->> 'number')::integer, 2,
  'though it is the second place, for the arrows');
select is((public.get_chapter('statia-meteo-seed01', 'kindepi1') ->> 'last_kind_number')::integer, 2,
  '"of N" counts the two chapters only');
select is(public.get_chapter('statia-meteo-seed01', 'kindpro1') ->> 'next_kind_number', '1',
  'after the prologue comes chapter 1');
select is(public.get_chapter('statia-meteo-seed01', 'kindtwo1') ->> 'next_kind', 'epilogue',
  'after chapter two comes the epilogue');
select is(
  (select jsonb_agg(coalesce(item ->> 'kind_number', item ->> 'kind') order by (item ->> 'number')::integer)
   from jsonb_array_elements(public.get_story_page('statia-meteo-seed01') -> 'chapters') as item),
  '["prologue", "1", "2", "epilogue"]'::jsonb, 'the story page lists the prologue, chapters 1 and 2 and the epilogue');

-- 4. The editor's numbers.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((public.my_chapter_last_state('kindtwo1') ->> 'kind_number')::integer, 2, 'the editor calls it chapter 2');
select ok(public.my_chapter_last_state('kindepi1') -> 'kind_number' = 'null'::jsonb, 'and the epilogue has no number');
select is(public.my_chapter_last_state('kindepi1') ->> 'kind', 'epilogue', 'but its kind');

select * from finish();
rollback;
