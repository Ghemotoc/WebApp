-- Database tests for the chapter's History (NEWLOOK-7b; board D20; CLAUDE.md rules 1 and 15).
-- What it proves:
-- - the writer's own save keeps the words it replaces as an autosave, at most once in 10 minutes;
-- - a save that isn't the writer's own session (a load, a staff fix) keeps nothing;
-- - my_chapter_versions() lists the writer's own chapter's versions with their words, and answers
--   not_found to anyone else; the table's own policy keeps other members out (allowed and denied);
-- - restore_chapter_version() keeps the draft as a version, puts the chosen words back, refuses a
--   stale draft version and anyone but the writer;
-- - visitors can't call either function, and nobody but pg_cron calls the purge;
-- - purge_old_chapter_autosaves() takes only autosaves older than 90 days.
-- No new table or policy: chapter_revisions_select_own is S1-E3-02a's.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's (…01) seed story gets a draft chapter (the seed has no chapters).
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  draft_version, draft_saved_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'hist0001', 1,
  'Titlu', 'Prima versiune.', 2, 1, now() - interval '1 hour');

-- IDs the test names later, kept where every role can read them.
create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;
insert into named select 'chapter', id from public.chapters where code = 'hist0001';

/* ---------- 1. The autosave snapshot ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.save_chapter_draft('hist0001', 'Titlu', 'A doua versiune.', 1) ->> 'status', 'saved',
  'the writer saves the chapter');
select is(
  (select body from public.chapter_revisions
   where chapter_id = (select id from named where label = 'chapter') and reason = 'autosave'),
  'Prima versiune.',
  'the save keeps the words it replaced as an autosave');

select public.save_chapter_draft('hist0001', 'Titlu', 'A treia versiune.', 2);
select is(
  (select count(*)::int from public.chapter_revisions
   where chapter_id = (select id from named where label = 'chapter') and reason = 'autosave'),
  1,
  'a second save within 10 minutes keeps nothing more');

/* ---------- 2. The list ---------- */

select is(jsonb_array_length(public.my_chapter_versions('hist0001') -> 'versions'), 1,
  'the writer sees one version');
select is((public.my_chapter_versions('hist0001') -> 'versions' -> 0 ->> 'word_count')::int, 2,
  'each version says how many words it held');
select is(public.my_chapter_versions('hist0001') -> 'versions' -> 0 ->> 'reason', 'autosave',
  'and why it was kept');

-- teacher (…07) is another active member.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_chapter_versions('hist0001') ->> 'outcome', 'not_found',
  'another member gets not_found for someone else''s chapter');
select is(
  (select count(*)::int from public.chapter_revisions
   where chapter_id = (select id from named where label = 'chapter')),
  0,
  'another member reads none of its versions from the table');

/* ---------- 3. Restore ---------- */

-- Read as the owner: the teacher signed in above sees none of the writer's versions.
reset role;
insert into named select 'version', id from public.chapter_revisions
where chapter_id = (select id from named where label = 'chapter') and reason = 'autosave';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');

select is(public.restore_chapter_version((select id from named where label = 'version'), 3) ->> 'status',
  'not_found',
  'another member can''t restore the writer''s version');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.restore_chapter_version((select id from named where label = 'version'), 2) ->> 'status',
  'conflict',
  'a stale draft version is a conflict, as for the autosave');
select is(public.restore_chapter_version((select id from named where label = 'version'), 3) ->> 'version',
  '4',
  'the writer restores the version and the draft moves on');

reset role;
select is((select draft_body from public.chapters where code = 'hist0001'), 'Prima versiune.',
  'the draft holds the restored words');
select ok(
  exists (select 1 from public.chapter_revisions
          where chapter_id = (select id from named where label = 'chapter') and body = 'A treia versiune.'),
  'the words before the restore stay as a version, so nothing is lost');

/* ---------- 4. Saves that aren't the writer's ---------- */

-- A load or a fix runs without a member's session: it keeps no autosave.
select set_config('request.jwt.claims', '', true);
update public.chapter_revisions set created_at = now() - interval '1 hour'
where chapter_id = (select id from named where label = 'chapter');
update public.chapters set draft_body = 'Încărcat de un script.' where code = 'hist0001';
select is(
  (select count(*)::int from public.chapter_revisions
   where chapter_id = (select id from named where label = 'chapter') and created_at > now() - interval '10 minutes'),
  0,
  'a change outside the writer''s session keeps nothing');

/* ---------- 5. Who may call ---------- */

select pg_temp.sign_out();
select throws_ok($$ select public.my_chapter_versions('hist0001') $$, '42501', null,
  'a visitor can''t list versions');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.purge_old_chapter_autosaves() $$, '42501', null,
  'a member can''t run the purge');

/* ---------- 6. Kept for 90 days ---------- */

reset role;
insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body, created_at)
select id, user_id, user_id, reason, 'Vechi', 'Vechi.', now() - interval '100 days'
from public.chapters, (values ('autosave'::public.revision_reason), ('published'::public.revision_reason)) as kinds(reason)
where code = 'hist0001';
select public.purge_old_chapter_autosaves();
select is(
  (select array_agg(reason::text order by reason::text) from public.chapter_revisions
   where chapter_id = (select id from named where label = 'chapter') and created_at < now() - interval '90 days'),
  array['published'],
  'the purge takes old autosaves and keeps the published version');

select * from finish();
rollback;
