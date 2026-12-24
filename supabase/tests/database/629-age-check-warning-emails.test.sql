-- Database tests for the emails before an account is deleted for a missing age check (S1-E2-31;
-- Laura, LEGAL, 23 Dec 2026). What it proves:
-- - a member with a story, a comment or a forum post is warned 7 days before the last day, once for
--   each deadline; a member who wrote nothing, one who passed and one who sent proof are not;
-- - a change to a country that asks for the check is told at once; the first country, and a change to
--   a country without the check, are not;
-- - the email's last day is over before the clean-up deletes the account; an account with writing whose
--   email never left stays, and an email that leaves late names a day at least 7 days away;
-- - outside the countries that ask for the check nothing is deleted and nobody is warned of it;
-- - a second run doesn't send an email twice, and a failed one is due again;
-- - only our worker can claim or mark (denied: a wrong key, members and visitors).
-- Test data: made-up accounts; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(46);

-- The switch is on since S1-E14-12; this test covers the emails about a deletion only (637 covers the ones about a closing), so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';

-- The live site's rules: open to minors, and the check only in the age_check_countries (GB, AU, BR).
update public.feature_flags set is_enabled = (key = 'date_of_birth_rules')
where key in ('adults_only', 'date_of_birth_rules');
-- The rule that protects accounts at its release is an old one here (S1-E2-29).
update public.settings set value = to_jsonb(now() - interval '1 year')
where key = 'age_proof_asked_from';

-- The worker key, as the local Vault holds it.
create temporary table worker as
  select decrypted_secret as worker_key from vault.decrypted_secrets where name = 'email_worker_key';
grant select on worker to anon, authenticated;

-- The account with one number.
create function pg_temp.member(member_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000006290' || lpad(member_number::text, 2, '0'))::uuid;
$$;
-- An account that joined some days ago in one country and still waits for its age check.
create function pg_temp.join_from(member_number integer, days_old integer, country text, language text default 'en')
returns void language plpgsql as $$
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', pg_temp.member(member_number), 'authenticated',
    'authenticated', 'm629-' || member_number || '@example.com', 'x', now() - make_interval(days => days_old),
    '{"provider": "email", "seed_persona": true}', '{}', now() - make_interval(days => days_old), now(),
    '', '', '', '');
  insert into public.profiles (id, birth_date, handle, age_check_result, country_code, country_chosen_at, locale)
  values (pg_temp.member(member_number), date '1990-05-05', 'm629_' || member_number, 'pending', country,
    now() - make_interval(days => days_old), language);
  -- The seed flag only skips the sign-up trigger; a real account never has it.
  update auth.users set raw_app_meta_data = '{"provider": "email"}' where id = pg_temp.member(member_number);
end;
$$;
-- One draft story by the account.
create function pg_temp.write_story(member_number integer) returns void language sql as $$
  insert into public.stories (user_id, slug, title, language_code, category_id, rating)
  values (pg_temp.member(member_number), 'story-629-' || member_number, 'Story', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages');
$$;
create function pg_temp.due(member_number integer) returns text language sql as $$
  select public.age_check_email_due(pg_temp.member(member_number));
$$;
-- The claim, as the worker makes it, and one email from it.
create function pg_temp.claim() returns jsonb language sql as $$
  select public.age_check_email_claim((select worker_key from worker));
$$;
create function pg_temp.email_to(claimed jsonb, member_number integer) returns jsonb language sql as $$
  select email from jsonb_array_elements(claimed) as email
  where email ->> 'id' = pg_temp.member(member_number)::text;
$$;

create function pg_temp.is_deleted(member_number integer) returns boolean language sql as $$
  select profiles.deleted_at is not null from public.profiles where profiles.id = pg_temp.member(member_number);
$$;

/* ---------- 1. Seven days left ---------- */

-- 1: a story, 7 days and a bit left. 2: a story, 10 days left. 3: nothing written, 7 days left.
select pg_temp.join_from(1, 7, 'GB', 'ro');
select pg_temp.write_story(1);
select pg_temp.join_from(2, 4, 'GB');
select pg_temp.write_story(2);
select pg_temp.join_from(3, 7, 'GB');
-- 4: a story, but a Swedish account needs no check. 5: a story, and the check passed.
select pg_temp.join_from(4, 7, 'SE');
select pg_temp.write_story(4);
select pg_temp.join_from(5, 7, 'GB');
select pg_temp.write_story(5);
update public.profiles set age_check_result = '18_or_over', age_checked_at = now() where id = pg_temp.member(5);
-- 6: a story, and proof sent, so the account stays.
select pg_temp.join_from(6, 7, 'GB');
select pg_temp.write_story(6);
update public.profiles set age_check_result = 'failed' where id = pg_temp.member(6);
insert into public.manual_age_checks (user_id, status, created_at, proof_sent_at)
  values (pg_temp.member(6), 'open', now() - interval '7 days', now() - interval '6 days');
-- 7: a story, and we asked for proof 7 days ago but none came.
select pg_temp.join_from(7, 60, 'GB');
select pg_temp.write_story(7);
update public.profiles set age_check_result = 'failed' where id = pg_temp.member(7);
insert into public.manual_age_checks (user_id, status, created_at) values (pg_temp.member(7), 'open', now() - interval '7 days');
-- 8: only a comment. 9: only a forum post. 10: only a story they deleted.
select pg_temp.join_from(8, 7, 'GB');
select pg_temp.join_from(9, 7, 'GB');
-- The chapter and the thread don't matter here, so the links to them aren't checked.
set local session_replication_role = replica;
insert into public.comments (user_id, chapter_id, body) values (pg_temp.member(8), gen_random_uuid(), 'A comment.');
insert into public.forum_posts (user_id, thread_id, post_number, body) values (pg_temp.member(9), gen_random_uuid(), 1, 'A post.');
set local session_replication_role = origin;
select pg_temp.join_from(10, 7, 'GB');
select pg_temp.write_story(10);
update public.stories set deleted_at = now() where user_id = pg_temp.member(10);

select is(pg_temp.due(1), 'seven_days_left', 'a member with a story is warned when 7 days are left');
select is(pg_temp.due(2), null, 'not yet with 10 days left');
select is(pg_temp.due(3), null, 'someone who wrote nothing gets no warning');
select is(pg_temp.due(4), null, 'nor someone in a country that asks for no check');
select is(pg_temp.due(5), null, 'nor someone who passed the check');
select is(pg_temp.due(6), null, 'nor someone who sent proof, because that account stays');
select is(pg_temp.due(7), 'seven_days_left', 'someone we asked for proof is warned too');
select is(pg_temp.due(8), 'seven_days_left', 'a comment is enough');
select is(pg_temp.due(9), 'seven_days_left', 'and so is a forum post');
select is(pg_temp.due(10), null, 'a story they deleted is not');

create temp table first_claim as select pg_temp.claim() as claimed;
select is((select jsonb_array_length(claimed) from first_claim), 4, 'the worker claims those four and nobody else');
select is((select pg_temp.email_to(claimed, 1) from first_claim), jsonb_build_object(
    'id', pg_temp.member(1), 'kind', 'seven_days_left', 'to', 'm629-1@example.com', 'language', 'ro',
    'country_code', 'GB', 'last_day', (now() at time zone 'UTC')::date + 7,
    'can_send_proof', false),
  'with the address, the language and the last day');
select is((select pg_temp.email_to(claimed, 7) ->> 'can_send_proof' from first_claim), 'true',
  'and whether the proof of age page is the one to open');
select is(jsonb_array_length(pg_temp.claim()), 0, 'a second run straight away claims nothing');

/* ---------- 2. Sent once for each deadline ---------- */

select is(public.age_check_email_mark_sent((select worker_key from worker), pg_temp.member(1), 'seven_days_left'),
  true, 'the worker marks the one that left');
update public.profiles set age_email_claimed_at = now() - interval '1 hour' where age_email_claimed_at is not null;
create temp table second_claim as select pg_temp.claim() as claimed;
select is((select jsonb_array_length(claimed) from second_claim), 3, 'an hour later the ones that failed are due again');
select is((select pg_temp.email_to(claimed, 1) from second_claim), null, 'and the one that left is not');
-- The 14 days start again from a new country, so the new date needs its own warning.
update public.profiles set country_chosen_at = now() - interval '6 days 12 hours' where id = pg_temp.member(1);
select is(pg_temp.due(1), 'seven_days_left', 'a later deadline gets its own warning');

/* ---------- 3. A new country ---------- */

select pg_temp.join_from(11, 100, 'SE');
select public.write_member_detail(pg_temp.member(11), 'country', 'GB');
select is(pg_temp.due(11), 'new_country', 'a move to a country that asks for the check is told at once, also without any story');
select is((pg_temp.email_to(pg_temp.claim(), 11) ->> 'last_day')::date,
  public.age_check_last_day(now() + interval '14 days'), 'with the last day of the 14 days from the move');
select public.age_check_email_mark_sent((select worker_key from worker), pg_temp.member(11), 'new_country');
select is(pg_temp.due(11), null, 'and only once');
select pg_temp.join_from(12, 100, 'GB');
select is(pg_temp.due(12), null, 'the first country someone picks is no change');
update public.profiles set country_code = 'SE', country_chosen_at = now() where id = pg_temp.member(12);
select is(pg_temp.due(12), null, 'nor is a move to a country without the check told');
select pg_temp.join_from(13, 100, 'SE');
update public.profiles set country_code = 'AU', country_chosen_at = now() where id = pg_temp.member(13);
update public.profiles set age_country_email_due_at = now() - interval '3 days' where id = pg_temp.member(13);
select is(pg_temp.due(13), null, 'after 2 days the move is old news');

/* ---------- 4. The email and the clean-up agree ---------- */

select is(public.age_check_last_day('2027-01-08 05:00+00'), date '2027-01-07',
  'the last day ends before the deadline even in the last time zone');
select is(public.age_check_last_day('2027-01-08 04:59+00'), date '2027-01-06', 'a minute earlier it is the day before');
select pg_temp.join_from(14, 15, 'GB');
select pg_temp.write_story(14);
select pg_temp.join_from(15, 15, 'GB');
select is(public.age_check_erasure_due_at(pg_temp.member(14)), null, 'with no email sent, an account with a story has no deletion date');
-- 16: a story in Sweden, we asked for proof 60 days ago and none came. 17: the same in the UK.
select pg_temp.join_from(16, 100, 'SE');
select pg_temp.join_from(17, 100, 'GB');
select pg_temp.write_story(16);
update public.profiles set age_check_result = 'failed' where id in (pg_temp.member(16), pg_temp.member(17));
insert into public.manual_age_checks (user_id, status, created_at)
select id, 'open', now() - interval '60 days' from public.profiles where id in (pg_temp.member(16), pg_temp.member(17));
-- The email job is off: nothing was ever sent to 14.
select public.erase_unchecked_accounts();
select is(pg_temp.is_deleted(14), false, 'so the clean-up leaves it alone while the email job is off');
select is(pg_temp.is_deleted(15), true, 'an account without any writing is deleted after 14 days, as before');
select is(pg_temp.is_deleted(17), true, 'in the UK, 60 days without proof means deletion');
select is(pg_temp.is_deleted(16), false, 'in Sweden nothing is deleted');
select is(public.account_state(pg_temp.member(16))::text, 'age_check_failed', 'the account there stays read-only');
select is((select status from public.manual_age_checks where user_id = pg_temp.member(16)), 'open', 'and waits for staff');
select is(pg_temp.due(16), null, 'and nobody there is told that the account will be deleted');
select is((select array[public.latest_age_proof(profiles) ->> 'is_deleted_without'] from public.profiles
  where id = pg_temp.member(16)), array['false'], 'nor does the page say it');
-- The job is back: the late email names a later day, and the account stays until that day is over.
select is(pg_temp.due(14), 'seven_days_left', 'the waiting email is still due after the deadline');
update public.profiles set age_email_claimed_at = null where id = pg_temp.member(14);
select is((pg_temp.email_to(pg_temp.claim(), 14) ->> 'last_day')::date, (now() at time zone 'UTC')::date + 7,
  'and names a day 7 days away');
select public.age_check_email_mark_sent((select worker_key from worker), pg_temp.member(14), 'seven_days_left');
select is(pg_temp.due(14), null, 'it goes once');
select public.erase_unchecked_accounts();
select is(pg_temp.is_deleted(14), false, 'the account stays for the days the email gave');
update public.profiles set age_warning_sent_at = now() - interval '8 days 6 hours' where id = pg_temp.member(14);
select public.erase_unchecked_accounts();
select is(pg_temp.is_deleted(14), true, 'and is deleted once they are over');

select ok((select body_en like '%we close the account. In the United Kingdom, Australia and Brazil we delete it.%'
    and body_ro like '%închidem contul. În Regatul Unit, Australia și Brazilia îl ștergem.%'
  from public.support_canned_replies where title = 'Age check: proof of age'),
  'the message that asks for proof says where the account is deleted and where it is closed');

/* ---------- 5. Only our worker ---------- */

select throws_ok($$ select public.age_check_email_claim('wrong key') $$, '42501', null, 'denied: claiming with a wrong key');
select throws_ok($$ select public.age_check_email_mark_sent('wrong key', gen_random_uuid(), 'new_country') $$, '42501', null,
  'denied: marking with a wrong key');
select is(has_function_privilege('authenticated', 'public.age_check_email_due(uuid)', 'execute')
  or has_function_privilege('authenticated', 'public.has_own_writing(uuid)', 'execute')
  or has_function_privilege('authenticated', 'public.run_age_check_email_worker()', 'execute')
  or has_function_privilege('anon', 'public.run_age_check_email_worker()', 'execute'), false,
  'denied: nobody else can ask who is due or wake the worker');
select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "' || pg_temp.member(2) || '", "role": "authenticated"}', true);
select is((select count(*)::integer from public.profiles where age_warning_sent_for is not null), 0,
  'denied: a member can''t read when somebody else was warned');
reset role;
select is((select schedule from cron.job where jobname = 'run-age-check-email-worker'), '27 * * * *', 'the worker is woken every hour');

select * from finish();
rollback;
