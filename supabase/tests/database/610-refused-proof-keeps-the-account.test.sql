-- Database tests for the nightly clean-up of accounts without a passed age check (S1-E2-29).
-- What it proves:
-- - an account whose proof of age was refused stays, however old it is, and is read-only;
-- - an account that sent proof nobody has decided yet stays;
-- - an account we asked for proof 14 days ago, and that sent none, is deleted; a newer ask keeps it;
-- - someone we asked before this rule was released gets 14 days from the release;
-- - a link that still waits for a parent or guardian keeps the account;
-- - without any check the account is deleted 14 days after sign-up, as before;
-- - someone who moved to a country that asks for the check gets 14 days from the move;
-- - the message that asks for proof names the 14 days;
-- - nobody but the job can read the deadline (denied).
-- Test data: made-up accounts; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

-- The live site's rules: open to minors, and the check only in the age_check_countries (GB, AU, BR).
update public.feature_flags set is_enabled = (key = 'date_of_birth_rules')
where key in ('adults_only', 'date_of_birth_rules');

-- The account with one number.
create function pg_temp.member(member_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000006100' || lpad(member_number::text, 2, '0'))::uuid;
$$;
-- An account in the UK that joined some days ago, with this age check result.
create function pg_temp.join_uk(member_number integer, days_old integer, result public.age_check_result)
returns void language plpgsql as $$
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', pg_temp.member(member_number), 'authenticated',
    'authenticated', 'm610-' || member_number || '@example.com', 'x', now() - make_interval(days => days_old),
    '{"provider": "email", "seed_persona": true}', '{}', now() - make_interval(days => days_old), now(),
    '', '', '', '');
  insert into public.profiles (id, birth_date, handle, age_check_result, country_code, country_chosen_at)
  values (pg_temp.member(member_number), date '1990-05-05', 'm610_' || member_number, result, 'GB',
    now() - make_interval(days => days_old));
  -- The seed flag only skips the sign-up trigger; a real account never has it.
  update auth.users set raw_app_meta_data = '{"provider": "email"}' where id = pg_temp.member(member_number);
end;
$$;
-- A manual check: we asked for proof some days ago; proof arrived a day later, or never.
create function pg_temp.ask_for_proof(member_number integer, days_ago integer, has_sent boolean, is_refused boolean)
returns void language sql as $$
  insert into public.manual_age_checks (user_id, status, decision_reason, decided_at, created_at, proof_sent_at)
  values (pg_temp.member(member_number), case when is_refused then 'refused' else 'open' end,
    case when is_refused then 'The document can''t be read.' end, case when is_refused then now() end,
    now() - make_interval(days => days_ago),
    case when has_sent then now() - make_interval(days => days_ago - 1) end);
$$;
create function pg_temp.is_deleted(member_number integer) returns boolean language sql as $$
  select profiles.deleted_at is not null from public.profiles where profiles.id = pg_temp.member(member_number);
$$;

select pg_temp.join_uk(1, 100, 'failed');
select pg_temp.ask_for_proof(1, 40, true, true);
select pg_temp.join_uk(2, 100, 'failed');
select pg_temp.ask_for_proof(2, 40, true, false);
select pg_temp.join_uk(3, 100, 'failed');
select pg_temp.ask_for_proof(3, 15, false, false);
select pg_temp.join_uk(4, 100, 'failed');
select pg_temp.ask_for_proof(4, 13, false, false);
select pg_temp.join_uk(5, 15, 'pending');
select pg_temp.join_uk(6, 13, 'pending');
-- Moved to the UK two days ago; before that nobody asked for a check.
select pg_temp.join_uk(7, 100, 'pending');
update public.profiles set country_chosen_at = now() - interval '2 days' where id = pg_temp.member(7);
-- A parent or guardian got the link two days ago, so it still works for 12 days.
select pg_temp.join_uk(8, 100, 'failed');
select pg_temp.ask_for_proof(8, 20, false, false);
insert into public.age_proof_guardian_links (user_id, manual_age_check_id, guardian_email, language, token_hash, expires_at)
select checks.user_id, checks.id, 'guardian@example.com', 'en', repeat('a', 64), now() + interval '12 days'
from public.manual_age_checks as checks where checks.user_id = pg_temp.member(8);
-- The same, but the link ran out yesterday.
select pg_temp.join_uk(9, 100, 'failed');
select pg_temp.ask_for_proof(9, 20, false, false);
insert into public.age_proof_guardian_links (user_id, manual_age_check_id, guardian_email, language, token_hash, expires_at)
select checks.user_id, checks.id, 'guardian@example.com', 'en', repeat('b', 64), now() - interval '1 day'
from public.manual_age_checks as checks where checks.user_id = pg_temp.member(9);

select is(public.account_state(pg_temp.member(1))::text, 'age_check_failed', 'before the job, a refused proof leaves the account read-only');
select is(public.account_state(pg_temp.member(5))::text, 'age_check_pending', 'and someone in the UK without a check waits for it');

-- Asked long ago, but the rule is new: nobody is deleted on its first night.
select ok(public.age_check_deadline(pg_temp.member(3)) > now() + interval '13 days',
  'someone we asked before the rule was released gets 14 days from the release');
-- From here on the rule is an old one.
update public.settings set value = to_jsonb(now() - interval '1 year') where key = 'age_proof_asked_from';

select public.erase_unchecked_accounts();

select is(pg_temp.is_deleted(1), false, 'an account whose proof was refused stays');
select is(public.account_state(pg_temp.member(1))::text, 'age_check_failed', 'and is still read-only');
select is(pg_temp.is_deleted(2), false, 'an account whose proof nobody has decided yet stays');
select is(pg_temp.is_deleted(3), true, 'asked for proof 15 days ago and none sent: the account is deleted');
select is(pg_temp.is_deleted(4), false, 'asked for proof 13 days ago: the account stays, although it is 100 days old');
select is(pg_temp.is_deleted(5), true, 'no check 15 days after sign-up: the account is deleted, as before');
select is(pg_temp.is_deleted(6), false, 'no check 13 days after sign-up: the account stays');
select is(pg_temp.is_deleted(7), false, 'a move to the UK gives 14 days for the check');
select is(pg_temp.is_deleted(8), false, 'a link that waits for a parent or guardian keeps the account');
select is(pg_temp.is_deleted(9), true, 'once the link ran out, the account is deleted');

-- Staff closed a check without any proof: the 14 days start again, then they end.
update public.manual_age_checks set status = 'refused', decision_reason = 'No document.', decided_at = now()
where user_id = pg_temp.member(4);
select is(public.age_check_deadline(pg_temp.member(4)), now() + interval '14 days',
  'a check closed without proof gives 14 more days to send some');

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "' || pg_temp.member(4) || '", "role": "authenticated"}', true);
select throws_ok($$ select public.age_check_deadline('00000000-0000-4000-8000-000000610004') $$, '42501', null,
  'a member can''t read the deadline');
select throws_ok($$ select public.erase_unchecked_accounts() $$, '42501', null,
  'and can''t start the job');

reset role;
select ok((select body_en like '%within 14 days%' and body_ro like '%în 14 zile%' from public.support_canned_replies
  where title = 'Age check: proof of age'), 'the message that asks for proof names the 14 days');

select * from finish();
rollback;
