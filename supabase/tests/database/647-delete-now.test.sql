-- Database tests for Delete now (story S1-E13-16; Robert, 4 Dec 2026, 19:49 UTC; GDPR art. 17).
-- What it proves:
-- - the switch: while the flag delete_now is off nobody can use it, and my_account_deletion() says so;
-- - it asks for a fresh log-in and refuses a staff account, as the 14 days do;
-- - an open account is deleted at once: stories, chapters, comments, messages and the log-in go, and
--   what a case holds stays exactly as after the 14 days; other people's things stay;
-- - a closing account can skip the rest of its days, and nobody can take Delete now back;
-- - an account that may not be deleted yet gets the same answer, is locked, and goes later at night;
-- - when the deletion takes too long, the account is closed and locked and the night finishes it;
-- - my_account_deletion_effects() counts what other people lose.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03), failed_check (…06), teacher (…07),
-- moderator (…10). Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(34);

-- A sign-in as Supabase's tokens carry it, with the log-in time in "amr" (minutes ago).
create function pg_temp.sign_in(persona_suffix text, minutes_ago integer default 0) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona_suffix, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
             'timestamp', extract(epoch from now() - make_interval(mins => minutes_ago))::bigint)))::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer: a story, a story with a chapter under an open case, a comment on teen_17's chapter
-- and a chat with teen_17.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
values
  ('00000000-0000-4000-9647-000000000001', '00000000-0000-4000-8000-000000000001', 'now1', 'Unu', 'ro',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing'),
  ('00000000-0000-4000-9647-000000000002', '00000000-0000-4000-8000-000000000001', 'now2', 'Doi', 'ro',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing'),
  ('00000000-0000-4000-9647-000000000004', '00000000-0000-4000-8000-000000000002', 'stays4', 'Patru', 'ro',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing');
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
values
  ('00000000-0000-4000-9647-000000000011', '00000000-0000-4000-9647-000000000001', '00000000-0000-4000-8000-000000000001', 'nw1ch001', 1, 'A', 'Text.', 1, 'draft'),
  ('00000000-0000-4000-9647-000000000012', '00000000-0000-4000-9647-000000000002', '00000000-0000-4000-8000-000000000001', 'nw2ch001', 1, 'B', 'Held.', 1, 'draft'),
  ('00000000-0000-4000-9647-000000000014', '00000000-0000-4000-9647-000000000004', '00000000-0000-4000-8000-000000000002', 'st4nw001', 1, 'D', 'Teen.', 1, 'draft');
insert into public.comments (id, user_id, chapter_id, body)
values
  ('00000000-0000-4000-9647-000000000021', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-9647-000000000014', 'Mine.'),
  ('00000000-0000-4000-9647-000000000022', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-9647-000000000014', 'Theirs.');
insert into public.conversations (id, user_id, recipient_user_id, status)
values ('00000000-0000-4000-9647-000000000031', '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000002', 'accepted');
insert into public.conversation_members (conversation_id, user_id)
values ('00000000-0000-4000-9647-000000000031', '00000000-0000-4000-8000-000000000001'),
       ('00000000-0000-4000-9647-000000000031', '00000000-0000-4000-8000-000000000002')
on conflict do nothing;
insert into public.messages (user_id, conversation_id, body)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-9647-000000000031', 'My message.'),
       ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-9647-000000000031', 'Their message.');
insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
values ('R-647001', '00000000-0000-4000-8000-000000000001', 'chapter',
  '00000000-0000-4000-9647-000000000012', 'report', 'two_days', now() + interval '2 days');
create temporary table writer_email as
  select email from auth.users where id = '00000000-0000-4000-8000-000000000001';
grant select on writer_email to authenticated;

/* ---------- 1. The switch ---------- */

update public.feature_flags set is_enabled = false where key = 'delete_now';
select pg_temp.sign_in('01');
select is(public.my_account_deletion() ->> 'can_delete_now', 'false', 'while the switch is off, the site doesn''t offer Delete now');
select throws_ok($$ select public.delete_my_account_now() $$, '23514', 'Delete now is off.',
  'while the switch is off, nobody can use Delete now');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'delete_now';

/* ---------- 2. Who may ---------- */

select set_config('role', 'anon', true);
select throws_ok($$ select public.delete_my_account_now() $$, '42501', null, 'a visitor can''t delete an account');
select throws_ok($$ select public.my_account_deletion_effects() $$, '42501', null, 'a visitor has nothing to lose');
select pg_temp.sign_in('01', 30);
select throws_ok($$ select public.delete_my_account_now() $$, '23514', 'Log in again to confirm.',
  'a log-in from half an hour ago is not enough');
select pg_temp.sign_in('10');
select throws_ok($$ select public.delete_my_account_now() $$, '23514', 'A staff account can''t be deleted here.',
  'a staff account can''t delete itself');
select throws_ok($$ select public.finish_account_deletion(gen_random_uuid()) $$, '42501', null,
  'nobody can run the deletion of a request through the API');
select throws_ok($$ select public.start_immediate_deletion('00000000-0000-4000-8000-000000000002') $$, '42501', null,
  'nobody can start the deletion of someone else''s account');

/* ---------- 3. An open account ---------- */

select pg_temp.sign_in('01', 2);
select is(public.my_account_deletion() ->> 'can_delete_now', 'true', 'with the switch on, the site offers Delete now');
create temporary table goodbye as select public.delete_my_account_now() as answer;
select is((select answer from goodbye), (select jsonb_build_object('email', email, 'language', 'ro', 'handle', 'adult_writer') from writer_email),
  'the answer has the address, the language and the username for the one email');

select pg_temp.as_owner();
select is(
  (select string_agg(slug || ':' || (deleted_at is not null)::text, ',') from public.stories
   where user_id = '00000000-0000-4000-8000-000000000001'),
  'now2:true', 'every story goes at once, but one with a chapter under an open case stays, out of sight');
select is(
  (select string_agg(code, ',') from public.chapters where user_id = '00000000-0000-4000-8000-000000000001'),
  'nw2ch001', 'only the chapter under the case is kept');
select is(
  (select string_agg(body, ',') from public.comments where chapter_id = '00000000-0000-4000-9647-000000000014'),
  'Theirs.', 'the comments go; other people''s stay');
select is(
  (select string_agg(body, ',') from public.messages where conversation_id = '00000000-0000-4000-9647-000000000031'),
  'Their message.', 'the messages go; the other person keeps their own');
select is(
  (select row(birth_date, birth_year, pen_name, bio, country_code, deleted_at is not null)::text
   from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  '(,,,"",,t)', 'the profile keeps nothing personal');
select is(
  (select email || ':' || (select count(*) from auth.sessions where sessions.user_id = users.id)
   from auth.users where id = '00000000-0000-4000-8000-000000000001'),
  '00000000-0000-4000-8000-000000000001@deleted.invalid:0', 'the address is gone and every device is logged out');
select ok(
  (select is_immediate and completed_at is not null from public.account_deletions
   where user_id = '00000000-0000-4000-8000-000000000001'),
  'the request is marked done');
select is((select count(*)::integer from public.stories where user_id = '00000000-0000-4000-8000-000000000002' and slug = 'stays4'),
  1, 'nobody else''s stories are touched');
select pg_temp.sign_in('01', 2);
select throws_ok($$ select public.delete_my_account_now() $$, '42501', null, 'a second press finds no account');
select is(public.cancel_account_deletion() ->> 'outcome', 'not_found', 'nobody can take Delete now back');

/* ---------- 4. A closing account ---------- */

select pg_temp.sign_in('02', 1);
select lives_ok($$ select public.request_account_deletion() $$, 'teen_17 chooses the 14 days');
select is(
  (select row(answer ->> 'state', answer ->> 'signed_in_recently', answer ->> 'can_delete_now')::text
   from public.my_account_deletion() as answer),
  '(closing,true,true)', 'a closing account is offered Delete now too');
select is(public.delete_my_account_now() ->> 'handle', 'teen_17', 'a member under 18 can skip the rest of the 14 days');
select pg_temp.as_owner();
select is(
  (select row(count(*), bool_and(is_immediate), bool_and(completed_at is not null))::text from public.account_deletions
   where user_id = '00000000-0000-4000-8000-000000000002'),
  '(1,t,t)', 'the same request is carried out at once; there is no second one');

/* ---------- 5. An account that may not go yet ---------- */

insert into public.sanctions (user_id, kind, applied_by_user_id, note)
values ('00000000-0000-4000-8000-000000000003', 'ban', '00000000-0000-4000-8000-000000000010', 'Test.');
select pg_temp.sign_in('03', 1);
select throws_ok($$ select public.delete_my_account_now() $$, '42501', null,
  'a banned account follows its own steps, with a copy first');
select pg_temp.as_owner();
insert into public.picture_checks (id, user_id, bucket, path, kind, status)
values ('00000000-0000-4000-9647-000000000041', '00000000-0000-4000-8000-000000000006', 'covers', '64700000/1.jpg', 'cover', 'removed');
insert into public.abuse_image_evidence (user_id, case_reference, picture_id, picture_kind, uploaded_at, source, description, keep_until)
values ('00000000-0000-4000-8000-000000000006', 'R-647002', '00000000-0000-4000-9647-000000000041', 'cover', now(), 'moderator', 'Test.', now() + interval '1 year');
select pg_temp.sign_in('06', 1);
select is(public.delete_my_account_now() ->> 'handle', 'failed_check', 'an account that must wait gets the same answer');
select is(public.cancel_account_deletion() ->> 'outcome', 'not_found', 'and can''t be opened again');
select pg_temp.as_owner();
select is(
  (select row(public.account_state(users.id), users.email like '%@deleted.invalid', users.banned_until > now())::text
   from auth.users where id = '00000000-0000-4000-8000-000000000006'),
  '(deleted,f,t)', 'it is closed and locked, and its record is still there');
update public.account_deletions set requested_at = now() - interval '2 days', delete_after = now() - interval '1 day'
where user_id = '00000000-0000-4000-8000-000000000006';
select is(public.purge_closed_accounts(), 0, 'the night doesn''t delete it while the law keeps it');
delete from public.abuse_image_evidence where user_id = '00000000-0000-4000-8000-000000000006';
select is(public.purge_closed_accounts(), 1, 'the night deletes it as soon as it may');

/* ---------- 6. What other people lose ---------- */

insert into public.spaces (user_id, slug, name, name_key, description, age_group, readers, kind)
values ('00000000-0000-4000-8000-000000000007', 'clasa-647', 'Clasa 647', 'clasa 647', 'Test.', 'under_16', 'members', 'class'),
       ('00000000-0000-4000-8000-000000000007', 'spatiu-647', 'Spațiu 647', 'spatiu 647', 'Test.', '16_plus', 'everybody', 'open');
create temporary table counted as
  select (select count(*) from public.spaces where user_id = '00000000-0000-4000-8000-000000000007'
            and kind = 'class' and deleted_at is null and archived_at is null) as classes,
         (select count(*) from public.spaces where user_id = '00000000-0000-4000-8000-000000000007'
            and kind <> 'class' and deleted_at is null) as spaces;
grant select on counted to authenticated;
select pg_temp.sign_in('07', 1);
select is(
  public.my_account_deletion_effects() - 'contest_entries',
  (select jsonb_build_object('classes', classes, 'spaces', spaces) from counted),
  'a teacher learns how many classes and spaces lose their owner');

/* ---------- 7. A deletion that takes too long ---------- */

select pg_temp.as_owner();
create or replace function public.delete_account_data(target_user_id uuid) returns void
language plpgsql set search_path = '' as $$
begin
  raise exception 'canceling statement due to statement timeout' using errcode = 'query_canceled';
end;
$$;
select pg_temp.sign_in('07', 1);
select is(public.delete_my_account_now() ->> 'handle', 'teacher', 'a slow deletion still answers');
select pg_temp.as_owner();
select is(
  (select row(public.account_state(users.id), users.banned_until > now(),
              (select completed_at is null and is_immediate from public.account_deletions where user_id = users.id))::text
   from auth.users where id = '00000000-0000-4000-8000-000000000007'),
  '(deleted,t,t)', 'the account is closed and locked, and waits for the night');
select pg_temp.sign_in('02', 1);
select throws_ok($$ select public.my_account_deletion_effects() from public.account_deletion_must_wait(gen_random_uuid()) $$, '42501', null,
  'nobody can ask whether an account must wait');

select * from finish();
rollback;
