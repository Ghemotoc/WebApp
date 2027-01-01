-- Database tests for import_chapter() (story S1-E3-31, import a manuscript).
-- What it proves:
-- - a visitor, a member who only reads, another writer and a staff account can't import;
-- - a chapter comes in as a draft after the last one, with its title, text and word count;
-- - the same ID twice makes one chapter; an ID of somebody else's chapter is refused and that
--   chapter stays as it was;
-- - HTML, an unsafe link and a title over 200 characters are refused, and nothing stays behind;
-- - imported words add nothing to the writing days; the next save adds only its new words, also
--   when another chapter is saved in the same transaction.
-- Personas: adult_writer (…01), teen_17 (…02, reads only here), teacher (…07), moderator (…10).
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- One call for the writer's story, with the chapter's last digits, title and text.
create function pg_temp.import(id_end text, title text, body text) returns jsonb language sql as $$
  select public.import_chapter('statia-meteo-seed01',
    ('00000000-0000-4000-a730-0000000000' || id_end)::uuid, title, body);
$$;
-- What the tables hold, read past the access rules.
create function pg_temp.chapter(id_end text) returns public.chapters language sql security definer as $$
  select * from public.chapters where id = ('00000000-0000-4000-a730-0000000000' || id_end)::uuid;
$$;
create function pg_temp.words_today() returns bigint language sql security definer as $$
  select coalesce(sum(words), 0) from public.writing_days
  where user_id = '00000000-0000-4000-8000-000000000001';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

delete from public.writing_days where user_id = '00000000-0000-4000-8000-000000000001';
-- Another writer's chapter, to try its ID.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating)
values ('00000730-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', 'altcineva-730',
  'A altcuiva', 'ro', (select id from public.categories where slug = 'fiction'), 'all_ages');
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body)
values ('00000730-0000-4000-8000-000000000002', '00000730-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000007', 'im730001', 1, 'Alt titlu', 'Textul altcuiva.');
create temporary table other_chapter as select id, draft_title, draft_body from public.chapters
  where id = '00000730-0000-4000-8000-000000000002';
grant select on other_chapter to authenticated;

-- 1. Who can't.
set local role anon;
select throws_ok($$ select pg_temp.import('01', 'Unu', 'Text.') $$, '42501', null,
  'a visitor can''t call import_chapter()');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.import('01', 'Unu', 'Text.') ->> 'outcome', 'not_active',
  'a member who only reads can''t import');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.import('01', 'Unu', 'Text.') ->> 'outcome', 'not_found',
  'another writer''s story is not found');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select isnt(pg_temp.import('01', 'Unu', 'Text.') ->> 'outcome', 'ok',
  'a staff account can''t import');
select is((pg_temp.chapter('01')).id, null, 'none of them left a chapter behind');

-- 2. The writer imports.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
create temporary table first_answer as select pg_temp.import('01', '  Chioșcul   de iarnă ', 'Unu doi trei patru.') as answer;
select is((select answer ->> 'outcome' from first_answer), 'ok', 'the writer imports a chapter');
select is((pg_temp.chapter('01')).status::text, 'draft', 'it is a draft');
select is((pg_temp.chapter('01')).draft_title, 'Chioșcul de iarnă', 'its title has its spaces tidied');
select is((pg_temp.chapter('01')).draft_body, 'Unu doi trei patru.', 'its text is there');
select is((pg_temp.chapter('01')).word_count, 4, 'its words are counted');
select is((pg_temp.chapter('01')).published_body, null, 'nothing is published');
select is(pg_temp.import('02', 'Doi', 'Alt text.') ->> 'outcome', 'ok', 'a second chapter comes in');
select is((pg_temp.chapter('02')).position, (pg_temp.chapter('01')).position + 1, 'it comes after the first');

-- 3. The same ID twice, and somebody else's ID.
select is(pg_temp.import('01', 'Altul', 'Alte cuvinte.'), (select answer from first_answer),
  'a second try gives the same answer');
select is((pg_temp.chapter('01')).draft_body, 'Unu doi trei patru.', 'and changes nothing');
select is(public.import_chapter('statia-meteo-seed01', (select id from other_chapter), 'Furt', 'Text.'),
  '{"outcome": "refused"}'::jsonb, 'another writer''s chapter ID is refused in one plain word');
reset role;
select results_eq(
  $$ select draft_title, draft_body from public.chapters where id = (select id from other_chapter) $$,
  $$ select draft_title, draft_body from other_chapter $$, 'and that chapter stays as it was');

-- 4. The text rules.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select pg_temp.import('03', 'Trei', 'Un <b>cuvânt</b>.') $$, '23514', null, 'HTML is refused');
select throws_ok($$ select pg_temp.import('03', 'Trei', '[apasă](javascript:alert(1))') $$, '23514', null, 'an unsafe link is refused');
select throws_ok($$ select pg_temp.import('03', repeat('a', 201), 'Text.') $$, '23514', null, 'a title over 200 characters is refused');
select is((pg_temp.chapter('03')).id, null, 'a refused chapter leaves nothing behind');

-- 5. The writing days.
select is(pg_temp.words_today(), 0::bigint, 'imported words don''t count as written today');
select public.save_chapter_draft((pg_temp.chapter('01')).code, 'Unu', 'Unu doi trei patru cinci șase.', 1);
select is(pg_temp.words_today(), 2::bigint, 'the next save counts only its new words');
select public.save_chapter_draft(public.create_chapter('statia-meteo-seed01') ->> 'code', 'Nou', 'Trei cuvinte noi.', 1);
select is(pg_temp.words_today(), 5::bigint, 'a chapter written after an import in the same transaction counts in full');

select * from finish();
rollback;
