-- Database tests for each forum's posting hint and word limit (F04, board F04-NewThread, user
-- story 7.4).
-- What it proves:
-- - forum_posting_rules() gives First chapters' hint in the reader's language (English, Romanian,
--   and Romanian for a language with no hint) and its 2,000-word limit, to a visitor too; a forum
--   with neither answers an empty hint and no limit; a space's forum and an unknown one answer null;
-- - the limit holds however a post is written: a new thread, a reply and an edit over 2,000 words
--   are refused with the hint "body:too_many_words"; 2,000 words pass; a forum without a limit
--   takes a longer post;
-- - staff save a hint with the names (admin_save_forum), see it in admin_list_forums() and the
--   audit log, and a hint over 200 characters is refused ("en:hint_too_long").
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- The hint a statement raises, or null when it runs.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
-- A text of a given number of words.
create function pg_temp.words(how_many integer) returns text language sql as $$
  select string_agg('ab', ' ') from generate_series(1, how_many);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table named (label text primary key, value text) on commit drop;
grant all on named to anon, authenticated;

/* ---------- 1. The rules New thread shows ---------- */

select pg_temp.sign_out();
select is(public.forum_posting_rules('first-chapters', 'en'),
  '{"hint": "In First chapters, post up to 2,000 words at a time and say what kind of feedback you want.", "word_limit": 2000}'::jsonb,
  'a visitor reads First chapters'' hint in English and its 2,000-word limit');
select is(public.forum_posting_rules('first-chapters', 'ro') ->> 'hint',
  'În Primele capitole, postează cel mult 2.000 de cuvinte odată și spune ce fel de păreri vrei.',
  'the hint in Romanian');
-- French plays a language without forum names, so its real ones (S1-E18-09) go away for this test.
reset role;
delete from public.forum_names where language_code = 'fr';
set local role anon;
select is(public.forum_posting_rules('first-chapters', 'fr') ->> 'hint',
  'In First chapters, post up to 2,000 words at a time and say what kind of feedback you want.',
  'a language with no hint falls back to English (S1-E18-05)');
select is(public.forum_posting_rules('worldbuilding', 'en'), '{"hint": "", "word_limit": null}'::jsonb,
  'a forum with no hint and no limit says so');
select is(public.forum_posting_rules('no-such-forum', 'en'), null, 'an unknown forum answers nothing');
select is(public.forum_posting_rules((select slug from public.forums where space_id is not null limit 1), 'en'),
  null, 'a space''s own forum answers nothing');

/* ---------- 2. The word limit, however a post is written ---------- */

-- adult_writer (…01) may post.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.hint_of($$ select public.start_forum_thread('first-chapters', 'Prea lung', pg_temp.words(2001)) $$),
  'body:too_many_words', 'a new thread over 2,000 words is refused');
insert into named select 'thread', (public.start_forum_thread('first-chapters', 'Exact cât trebuie',
  pg_temp.words(2000))) ->> 'thread_number';
select ok((select value from named where label = 'thread') is not null, '2,000 words pass');
select is(pg_temp.hint_of(format($$ select public.reply_to_forum_thread(%s, pg_temp.words(2001)) $$,
    (select value from named where label = 'thread'))),
  'body:too_many_words', 'a reply over 2,000 words is refused');
select is(pg_temp.hint_of(format($$ select public.edit_forum_post(
    (select forum_posts.id from public.forum_posts join public.forum_threads on forum_threads.id = forum_posts.thread_id
     where forum_threads.thread_number = %s and forum_posts.post_number = 1), pg_temp.words(2500)) $$,
    (select value from named where label = 'thread'))),
  'body:too_many_words', 'an edit over 2,000 words is refused');
select lives_ok($$ select public.start_forum_thread('worldbuilding', 'Lumea mea', pg_temp.words(2500)) $$,
  'a forum without a limit takes a longer post');

/* ---------- 3. Staff write the hint ---------- */

-- admin (…09) manages forums.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_save_forum(
    (select id from public.forums where slug = 'worldbuilding'),
    (select parent_id from public.forums where slug = 'worldbuilding'), 'worldbuilding',
    (select position from public.forums where slug = 'worldbuilding'), false,
    (select accent from public.forums where slug = 'worldbuilding'),
    (select jsonb_object_agg(language_code, jsonb_build_object('name', name, 'description', description,
       'posting_hint', case language_code when 'en' then 'Share one map or one place at a time.' else '' end))
     from public.forum_names where forum_id = (select id from public.forums where slug = 'worldbuilding'))) $$,
  'an admin saves a posting hint with the names');
select is((select names -> 'en' ->> 'posting_hint' from public.admin_list_forums() where slug = 'worldbuilding'),
  'Share one map or one place at a time.', 'staff see the hint in the forum list');
select ok(exists (select 1 from public.audit_log where action = 'forum.changed'
    and after_values -> 'names' -> 'en' ->> 'posting_hint' = 'Share one map or one place at a time.'),
  'the audit log keeps the new hint');
select is(pg_temp.hint_of($$ select public.admin_save_forum(
    (select id from public.forums where slug = 'worldbuilding'),
    (select parent_id from public.forums where slug = 'worldbuilding'), 'worldbuilding', 0, false, 'plum',
    (select jsonb_object_agg(language_code, jsonb_build_object('name', name,
       'posting_hint', case language_code when 'en' then repeat('a', 201) else '' end))
     from public.forum_names where forum_id = (select id from public.forums where slug = 'worldbuilding'))) $$),
  'en:hint_too_long', 'a hint over 200 characters is refused');
select pg_temp.sign_out();
select is(public.forum_posting_rules('worldbuilding', 'en') ->> 'hint', 'Share one map or one place at a time.',
  'readers see the hint staff wrote');

select * from finish();
rollback;
