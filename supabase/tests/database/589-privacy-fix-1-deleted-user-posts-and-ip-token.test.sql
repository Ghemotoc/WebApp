-- Database tests for PRIVACY-FIX-1: what the Privacy notice promises about a deleted account's
-- forum posts, and about the scrambled sign-up IP.
-- What it proves:
-- - asking to delete the account leaves its forum posts and a thread nobody answered readable at
--   once, with no name, username, picture, signature or rank;
-- - the final deletion keeps those words, and so does the nightly clean-up of deleted posts;
-- - posts the person had deleted, and posts staff removed, lose their words; earlier versions go;
-- - a post an open case holds keeps its words and its earlier versions;
-- - searching by the old username finds nothing, searching by the words still does;
-- - the sign-up IP token leaves the login's sign-up data once read, and stays out when Supabase
--   Auth writes its own copy back, while the scrambled IP itself is still kept;
-- - the clean-up takes only that key from accounts older than 30 days, and a second run changes
--   nothing (Robert, 22 Dec 2026);
-- - an account closing at the release gets back the posts the old rule hid, and only those.
-- "Delete now" (J18c, not built yet) runs the same two steps back to back, so section 3 covers it.
-- Personas: adult_writer (…01) leaves; teacher (…07) answers. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(47);

-- A password sign-in just now, as account deletion asks for.
create function pg_temp.sign_in(persona_suffix text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona_suffix, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
             'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
create temporary table named (label text primary key, value text) on commit drop;
grant all on named to anon, authenticated;
create function pg_temp.named(wanted text) returns text language sql as $$
  select value from named where label = wanted;
$$;
-- One post of the shared thread as the signed-in reader gets it.
create function pg_temp.shown(wanted_number integer) returns jsonb language sql as $$
  select post from jsonb_array_elements(public.forum_thread(pg_temp.named('shared')::bigint) -> 'posts') as post
  where (post ->> 'number')::integer = wanted_number;
$$;
-- One post of the shared thread as it is stored.
create function pg_temp.stored(wanted_number integer) returns public.forum_posts language sql as $$
  select forum_posts from public.forum_posts
  join public.forum_threads on forum_threads.id = forum_posts.thread_id
  where forum_threads.thread_number = pg_temp.named('shared')::bigint and forum_posts.post_number = wanted_number;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The seed accounts are new, so the new-account post limit applies; this test posts more.
update public.settings set value = '50'::jsonb where key = 'forum_post_hourly_limit_new_account';

/* ---------- 1. What adult_writer leaves behind ---------- */

-- The shared thread: #1 theirs, #2 the teacher's, #3 deleted by them, #4 removed by staff, #5 held
-- by an open case, #6 deleted by them and held. And one thread nobody answered.
select pg_temp.sign_in('01');
insert into named select 'shared', public.start_forum_thread('first-chapters', 'Zqplecare', 'Zqcuvinte care raman.') ->> 'thread_number';
insert into named select 'lonely', public.start_forum_thread('first-chapters', 'Zqsingur', 'Zqnimeni nu raspunde.') ->> 'thread_number';
insert into named select 'gone', public.start_forum_thread('first-chapters', 'Zqsters', 'Zqsters de autor.') ->> 'thread_number';
select pg_temp.sign_in('07');
select public.reply_to_forum_thread(pg_temp.named('shared')::bigint, 'Raspunsul profesoarei.');
select pg_temp.sign_in('01');
select public.reply_to_forum_thread(pg_temp.named('shared')::bigint, 'Sters de autor.');
select public.reply_to_forum_thread(pg_temp.named('shared')::bigint, 'Scos de moderatori.');
select public.reply_to_forum_thread(pg_temp.named('shared')::bigint, 'Tinut de un caz.');
select public.reply_to_forum_thread(pg_temp.named('shared')::bigint, 'Sters si tinut.');
select public.delete_forum_post((pg_temp.shown(3) ->> 'id')::uuid);
select public.delete_forum_post((pg_temp.shown(6) ->> 'id')::uuid);
select public.delete_forum_post((select (post ->> 'id')::uuid
  from jsonb_array_elements(public.forum_thread(pg_temp.named('gone')::bigint) -> 'posts') as post));

select pg_temp.as_owner();
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'forum_post', (pg_temp.stored(4)).id, 'removed',
  '00000000-0000-4000-8000-000000000010', 'Test');
insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
values ('R-589001', '00000000-0000-4000-8000-000000000001', 'forum_post', (pg_temp.stored(5)).id,
         'report', 'two_days', now() + interval '2 days'),
       ('R-589002', '00000000-0000-4000-8000-000000000001', 'forum_post', (pg_temp.stored(6)).id,
         'report', 'two_days', now() + interval '2 days');
-- An earlier version of #1 (not held) and of #5 (held).
insert into public.forum_post_revisions (user_id, post_id, written_at, body)
values ('00000000-0000-4000-8000-000000000001', (pg_temp.stored(1)).id, now(), 'Versiune veche.'),
       ('00000000-0000-4000-8000-000000000001', (pg_temp.stored(5)).id, now(), 'Versiune veche tinuta.');
select pg_temp.sign_in('07');
select is(pg_temp.shown(1) -> 'author' ->> 'handle',
  'adult_writer', 'before: the post names its author');

/* ---------- 2. "Delete in 14 days": from the moment of asking ---------- */

select pg_temp.sign_in('01');
select lives_ok($$ select public.request_account_deletion() $$, 'the member asks to delete the account');
select pg_temp.sign_in('07');
select is(pg_temp.shown(1) ->> 'body', 'Zqcuvinte care raman.', 'their post keeps its words');
select is(pg_temp.shown(1) -> 'author', 'null'::jsonb, 'with no name, username or picture');
select ok(coalesce(pg_temp.shown(1) -> 'signature', 'null'::jsonb) = 'null'::jsonb, 'no signature');
select ok(coalesce(pg_temp.shown(1) -> 'author_rank', 'null'::jsonb) = 'null'::jsonb, 'and no rank');
select is(public.forum_thread(pg_temp.named('lonely')::bigint) #>> '{posts,0,body}', 'Zqnimeni nu raspunde.',
  'a thread nobody answered stays too');
select is(pg_temp.shown(3) ->> 'state', 'deleted', 'a post they had deleted stays deleted');
select is((public.search_forum_posts('zqcuvinte') ->> 'total')::integer, 1, 'the post is still found by its words');
select is((public.search_forum_posts('zqcuvinte', author_handle => 'adult_writer') ->> 'total')::integer, 0,
  'but not by the old username');

/* ---------- 3. The final deletion (the same step "Delete now" runs at once) ---------- */

select pg_temp.as_owner();
update public.account_deletions set requested_at = now() - interval '15 days', delete_after = now() - interval '1 minute'
where user_id = '00000000-0000-4000-8000-000000000001';
select ok(public.purge_closed_accounts() >= 1, 'the nightly job deletes the account');
select ok((select completed_at is not null from public.account_deletions
           where user_id = '00000000-0000-4000-8000-000000000001'), 'and marks it done');
-- The clean-up of deleted posts, well after its 30 days.
update public.forum_posts set deleted_at = now() - interval '90 days'
where user_id = '00000000-0000-4000-8000-000000000001' and deleted_at is not null;
select lives_ok($$ select public.purge_deleted_forum_posts() $$, 'the nightly forum clean-up runs');
select is((pg_temp.stored(1)).body, 'Zqcuvinte care raman.', 'the post still has its words');
select is((pg_temp.stored(1)).deleted_at, null, 'and is not marked deleted');
select is((pg_temp.stored(3)).body, '', 'a post they had deleted has lost its words');
select is((pg_temp.stored(4)).body, '', 'so has a post staff removed');
select is((pg_temp.stored(5)).body, 'Tinut de un caz.', 'a post an open case holds keeps its words');
select is((pg_temp.stored(6)).body, 'Sters si tinut.', 'even when they had deleted it');
select results_eq($$ select body from public.forum_post_revisions where user_id = '00000000-0000-4000-8000-000000000001' $$,
  $$ values ('Versiune veche tinuta.') $$, 'earlier versions are gone, except the one a case holds');
select is((select count(*)::integer from public.forum_threads where thread_number = pg_temp.named('gone')::bigint), 0,
  'a thread they had deleted, with no one else in it, is gone');
select pg_temp.sign_in('07');
select is(public.forum_thread(pg_temp.named('lonely')::bigint) #> '{posts,0,author}', 'null'::jsonb,
  'the thread nobody answered is still readable, under no name');

/* ---------- 4. The sign-up IP token ---------- */

select pg_temp.as_owner();
do $$
begin
  if exists (select 1 from vault.secrets where name = 'signup_context_secret') then
    perform vault.update_secret(id, 'local-test-signup-secret') from vault.secrets where name = 'signup_context_secret';
  else
    perform vault.create_secret('local-test-signup-secret', 'signup_context_secret');
  end if;
end;
$$;
-- A genuine token, signed as /api/signup-context signs it.
insert into named
select 'token', signed || '.' || encode(extensions.hmac(signed, 'local-test-signup-secret', 'sha256'), 'hex')
from (select 'ip1.' || repeat('a', 64) || '.' || to_char(now(), 'YYYY-MM') || '.' || repeat('b', 64) || '.'
             || to_char(now() - interval '1 month', 'YYYY-MM') || '.' || extract(epoch from now())::bigint as signed) as made;
-- Signs up the way Supabase Auth does.
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data,
  raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-9589-000000000001', 'authenticated', 'authenticated',
  'token-589@example.com', 'x', '{"provider": "email", "providers": ["email"]}',
  jsonb_build_object('invite_code', 'PERSONAS-TEST-INVITE', 'birth_year', '1990', 'locale', 'en',
    'signup_ip', pg_temp.named('token'),
    'accepted_terms_version_id', (select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'terms' and versions.language = 'en' order by versions.published_at desc limit 1),
    'accepted_privacy_version_id', (select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'privacy' and versions.language = 'en' order by versions.published_at desc limit 1)),
  now(), now(), '', '', '', '');
select is((select count(*)::integer from public.sign_up_ips where user_id = '00000000-0000-4000-9589-000000000001'), 2,
  'the sign-up still keeps its scrambled IP for the 30 days');
select ok(not (select raw_user_meta_data ? 'signup_ip' from auth.users where id = '00000000-0000-4000-9589-000000000001'),
  'and the token is gone from the login''s sign-up data');
select is((select raw_user_meta_data ->> 'locale' from auth.users where id = '00000000-0000-4000-9589-000000000001'), 'en',
  'the rest of the sign-up data stays');
update auth.users set raw_user_meta_data = raw_user_meta_data || jsonb_build_object('signup_ip', pg_temp.named('token'))
where id = '00000000-0000-4000-9589-000000000001';
select ok(not (select raw_user_meta_data ? 'signup_ip' from auth.users where id = '00000000-0000-4000-9589-000000000001'),
  'Supabase Auth writing its own copy back doesn''t bring it back');
select is((select count(*)::integer from public.sign_up_ips where user_id = '00000000-0000-4000-9589-000000000001'), 2,
  'and the scrambled IP is untouched');

/* ---------- 5. The clean-up of existing accounts ---------- */

-- Two accounts as they were before this fix, with the token still stored: one made 31 days ago,
-- one 29 days ago. "seed_persona" makes the sign-up trigger leave them alone, as for the seed.
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data,
  raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
select '00000000-0000-0000-0000-000000000000', made.id::uuid, 'authenticated', 'authenticated',
  made.email, 'x', '{"seed_persona": true}', made.sign_up_data::jsonb,
  now() - make_interval(days => made.days_ago), now(), '', '', '', ''
from (values
  ('00000000-0000-4000-9589-000000000031', 'old-589@example.com', '{"locale": "ro", "birth_year": "1990", "signup_ip": "ip1.old"}', 31),
  ('00000000-0000-4000-9589-000000000029', 'new-589@example.com', '{"locale": "en", "signup_ip": "ip1.new"}', 29)
) as made (id, email, sign_up_data, days_ago);
create temporary table before_clean_up on commit drop as select * from auth.users;
select is(public.drop_old_sign_up_ip_tokens(), 1, 'only the account older than 30 days is changed');
select is((select raw_user_meta_data from auth.users where id = '00000000-0000-4000-9589-000000000031'),
  '{"locale": "ro", "birth_year": "1990"}'::jsonb, 'it loses that one key and keeps the others');
select is((select count(*)::integer from auth.users join before_clean_up as earlier on earlier.id = users.id
           where to_jsonb(users) - 'raw_user_meta_data' <> to_jsonb(earlier) - 'raw_user_meta_data'), 0,
  'and no other column of any account changes');
select ok((select raw_user_meta_data ? 'signup_ip' from auth.users where id = '00000000-0000-4000-9589-000000000029'),
  'a 29-day-old account isn''t cleaned up yet');
select is(public.drop_old_sign_up_ip_tokens(), 0, 'a second run changes nothing');
-- Any write to the row would strip the token through the trigger, so the limit moves instead.
update public.settings set value = '28'::jsonb where key = 'scrambled_ip_keep_days';
select public.blank_old_scrambled_ips();
select ok(not (select raw_user_meta_data ? 'signup_ip' from auth.users where id = '00000000-0000-4000-9589-000000000029'),
  'the nightly job catches it once it is past the limit');
select ok(not has_function_privilege('authenticated', 'public.drop_old_sign_up_ip_tokens()', 'execute'),
  'denied: a member can''t run the clean-up');

/* ---------- 6. Accounts that were closing at the release ---------- */

-- The teacher's account as the old rule left it: asked to be deleted 3 days ago, which hid two
-- live posts, a thread nobody answered and a post staff had removed, all with the request's time.
-- One post they had deleted 5 days ago, and one the nightly clean-up has already emptied.
select pg_temp.sign_in('07');
insert into named select 'closing', public.start_forum_thread('first-chapters', 'Zqinchidere', 'Zqviu unu.') ->> 'thread_number';
insert into named select 'closing_lonely', public.start_forum_thread('first-chapters', 'Zqsingura', 'Zqfara raspuns.') ->> 'thread_number';
select public.reply_to_forum_thread(pg_temp.named('closing')::bigint, body) from (values
  ('Zqviu doi.'), ('Zqsters de ea.'), ('Zqscos de moderatori.'), ('Zqgolit.')) as replies (body);
select pg_temp.as_owner();
-- One post of the teacher's, found by its words.
create temporary table teacher_posts on commit drop as
  select id, body from public.forum_posts where user_id = '00000000-0000-4000-8000-000000000007';
create function pg_temp.teacher_post(words text) returns public.forum_posts language sql as $$
  select forum_posts from public.forum_posts
  where forum_posts.id = (select id from teacher_posts where body = words);
$$;
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000007', 'forum_post', (pg_temp.teacher_post('Zqscos de moderatori.')).id,
  'removed', '00000000-0000-4000-8000-000000000010', 'Test');
select public.hide_closing_account('00000000-0000-4000-8000-000000000007');
insert into public.account_deletions (user_id, requested_at, delete_after, reason)
values ('00000000-0000-4000-8000-000000000007', now() - interval '3 days', now() + interval '11 days', 'requested');
update public.forum_posts set deleted_at = now() - interval '3 days'
where user_id = '00000000-0000-4000-8000-000000000007';
update public.forum_posts set deleted_at = now() - interval '5 days'
where id = (pg_temp.teacher_post('Zqsters de ea.')).id;
update public.forum_posts set body = '' where id = (pg_temp.teacher_post('Zqgolit.')).id;
update public.forum_threads set deleted_at = now() - interval '3 days'
where thread_number = pg_temp.named('closing_lonely')::bigint;
-- adult_writer's account is already deleted: a post with that request's time must stay as it is.
update public.forum_posts set deleted_at = (select requested_at from public.account_deletions
    where user_id = '00000000-0000-4000-8000-000000000001')
where id = (pg_temp.stored(6)).id;

select ok(public.restore_closing_accounts_forum_posts() > 0, 'the posts the old rule hid come back');
select is((pg_temp.teacher_post('Zqviu unu.')).deleted_at, null, 'a live post is live again');
select is((pg_temp.teacher_post('Zqviu doi.')).body, 'Zqviu doi.', 'with its words');
select is((select deleted_at from public.forum_threads where thread_number = pg_temp.named('closing_lonely')::bigint), null,
  'so is a thread nobody answered');
select is((pg_temp.teacher_post('Zqsters de ea.')).deleted_at, now() - interval '5 days',
  'a post the member had deleted stays deleted');
select isnt((pg_temp.teacher_post('Zqgolit.')).deleted_at, null, 'a post already emptied stays deleted');
select isnt((pg_temp.stored(6)).deleted_at, null, 'an account already deleted is left alone');
select is(public.restore_closing_accounts_forum_posts(), 0, 'a second run changes nothing');
select ok(not has_function_privilege('authenticated', 'public.restore_closing_accounts_forum_posts()', 'execute'),
  'denied: a member can''t run the restore');

-- What a reader sees now, the same as for an account that starts closing today.
select pg_temp.sign_in('15');
update named set value = pg_temp.named('closing') where label = 'shared';
select is(pg_temp.shown(1) ->> 'body', 'Zqviu unu.', 'a reader sees the restored post');
select is(pg_temp.shown(1) -> 'author', 'null'::jsonb, 'under no name');
select is(pg_temp.shown(4) ->> 'state', 'removed', 'a post staff removed stays removed');
select is(pg_temp.shown(4) ->> 'body', null, 'and shows no words');

select * from finish();
rollback;
