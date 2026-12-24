-- Database tests for closing an account because of age (S1-E2-32; Laura, LEGAL, and Vera, PRIVACY,
-- 23 Dec 2026; Terms 1.1, sections 2 and 15; Privacy notice 1.4, section 5).
-- What it proves:
-- - outside the UK, Australia and Brazil the clean-up deletes nothing, and staff see each account whose 14
--   days are over, or whose check failed without an open request, with a day 14 days later;
-- - a document asked for to correct a date of birth never starts the 14 days;
-- - the email 7 days before says "closed" there and "deleted" in the UK; an account that waits for a
--   parent and holds writing is warned, and stays until 7 whole days after that email;
-- - staff can't close an account for missing proof before its days are over, before a writer was warned,
--   while a document waits, or while the switch is off; only moderation staff can;
-- - missing proof: content, ban and scrambled address go together after 12 months, and the letter says so;
--   a false date keeps the ban 3 years; below the joining age or no parent's yes: 30 days, copy first;
-- - an open appeal stops all of that deletion until it is decided;
-- - a lifted closing opens the account read-only, the member can send proof, and 14 new days start.
-- Test data: made-up accounts; staff personas moderator (…10) and support (…11). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(55);

-- The switch is on since S1-E14-12; this test begins with it off, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';

-- The live site's rules: open to minors, the check only in the age_check_countries (GB, AU, BR).
update public.feature_flags set is_enabled = (key = 'date_of_birth_rules') where key in ('adults_only', 'date_of_birth_rules');
update public.settings set value = to_jsonb(now() - interval '2 years') where key = 'age_proof_asked_from';

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.member(member_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000006370' || lpad(member_number::text, 2, '0'))::uuid;
$$;
-- The hint a statement raises, or null when it worked.
create function pg_temp.problem(statement text) returns text language plpgsql as $$
declare
  found_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_hint = pg_exception_hint;
  return coalesce(nullif(found_hint, ''), sqlstate);
end;
$$;
-- An account that joined long ago in one country, with an age check result.
create function pg_temp.join_from(member_number integer, country text, check_result text, born date default date '1990-05-05')
returns void language plpgsql as $$
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', pg_temp.member(member_number), 'authenticated',
    'authenticated', 'm637-' || member_number || '@example.com', 'x', now() - interval '90 days',
    '{"provider": "email", "seed_persona": true}', '{}', now() - interval '90 days', now(), '', '', '', '');
  insert into public.profiles (id, birth_date, handle, age_check_result, age_checked_at, country_code, country_chosen_at, locale)
  values (pg_temp.member(member_number), born, 'm637_' || member_number, check_result::public.age_check_result,
    now() - interval '80 days', country, now() - interval '90 days', 'en');
  -- The seed flag only skips the sign-up trigger; a real account never has it.
  update auth.users set raw_app_meta_data = '{"provider": "email"}' where id = pg_temp.member(member_number);
end;
$$;
create function pg_temp.write_story(member_number integer) returns void language sql as $$
  insert into public.stories (user_id, slug, title, language_code, category_id, rating)
  values (pg_temp.member(member_number), 'story-637-' || member_number, 'Story', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages');
$$;
-- We asked for proof this many days ago.
create function pg_temp.asked(member_number integer, days_ago integer, for_birth_date boolean default false)
returns void language sql as $$
  insert into public.manual_age_checks (user_id, status, created_at, is_for_birth_date)
  values (pg_temp.member(member_number), 'open', now() - make_interval(days => days_ago), for_birth_date);
$$;
create function pg_temp.warned(member_number integer, days_ago integer) returns void language sql as $$
  update public.profiles set age_warning_sent_for = (public.age_warning_of(id)).deadline,
    age_warning_sent_at = now() - make_interval(days => days_ago)
  where id = pg_temp.member(member_number);
$$;
-- One account's row in the staff list, as the moderator sees it.
create function pg_temp.listed(member_number integer) returns jsonb language plpgsql as $$
declare
  found_row jsonb;
begin
  perform pg_temp.sign_in('10');
  select entry into found_row from jsonb_array_elements(public.admin_age_decisions_waiting()) as entry
  where entry ->> 'user_id' = pg_temp.member(member_number)::text;
  perform pg_temp.as_owner();
  return found_row;
end;
$$;
-- The moderator closes an account; returns the hint when that is refused.
create function pg_temp.close_for(member_number integer, reason text) returns text language plpgsql as $$
declare
  answer text;
begin
  perform pg_temp.sign_in('10');
  answer := pg_temp.problem(format('select public.admin_close_account_for_age(%L, %L, %L, %L)',
    pg_temp.member(member_number), reason, 'Checked.', 'The account is closed.'));
  perform pg_temp.as_owner();
  return answer;
end;
$$;
create function pg_temp.ban_of(member_number integer) returns public.sanctions language sql as $$
  select sanctions.* from public.sanctions where user_id = pg_temp.member(member_number) and kind = 'ban';
$$;
create function pg_temp.state(member_number integer) returns text language sql as $$
  select public.account_state(pg_temp.member(member_number))::text;
$$;
create function pg_temp.story_count(member_number integer) returns integer language sql as $$
  select count(*)::integer from public.stories where user_id = pg_temp.member(member_number);
$$;
create function pg_temp.letters_leave() returns void language sql as $$
  update public.email_outbox set sent_at = now() where sent_at is null;
$$;
-- The deletion's day has come: the letter left, and its copy link was sent with it and ran out.
create function pg_temp.date_comes(member_number integer) returns void language plpgsql as $$
begin
  perform public.issue_banned_copy_link(pg_temp.member(member_number));
  perform pg_temp.letters_leave();
  update public.account_deletions set requested_at = now() - interval '40 days', delete_after = now() - interval '1 hour'
  where user_id = pg_temp.member(member_number);
  update public.banned_account_copy_links set sent_at = now(), expires_at = now() - interval '1 hour'
  where user_id = pg_temp.member(member_number);
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Who waits for a decision ---------- */

-- Sweden: 1 wrote nothing, asked 20 days ago. 2 wrote, asked 20 days ago, not warned. 3 asked 5 days ago.
select pg_temp.join_from(1, 'SE', 'failed'); select pg_temp.asked(1, 20);
select pg_temp.join_from(2, 'SE', 'failed'); select pg_temp.write_story(2); select pg_temp.asked(2, 20);
select pg_temp.join_from(3, 'SE', 'failed'); select pg_temp.asked(3, 5);
-- 4: the check failed and nobody has an open request; staff last answered 3 days ago.
select pg_temp.join_from(4, 'SE', 'failed');
insert into public.manual_age_checks (user_id, status, decision_reason, created_at, decided_at)
  values (pg_temp.member(4), 'refused', 'Not readable.', now() - interval '30 days', now() - interval '3 days');
-- 5: the check is fine, and staff asked for a document to correct the date. 6: the same in the UK, failed.
select pg_temp.join_from(5, 'SE', '18_or_over'); select pg_temp.write_story(5); select pg_temp.asked(5, 40, true);
select pg_temp.join_from(6, 'GB', 'failed'); select pg_temp.write_story(6); select pg_temp.asked(6, 20);
-- 7: a failed check and only a correction asked.
select pg_temp.join_from(7, 'SE', 'failed'); select pg_temp.write_story(7); select pg_temp.asked(7, 40, true);

select is(pg_temp.listed(1), jsonb_build_object('user_id', pg_temp.member(1), 'handle', 'm637_1', 'country_code', 'SE',
    'asked_at', to_jsonb(now() - interval '20 days'), 'is_proof_missing', true,
    'decide_by', ((now() + interval '8 days') at time zone 'Europe/Bucharest')::date),
  '14 days without proof: the account is in the list, with a day 14 days later');
select is(pg_temp.listed(2) ->> 'decide_by', (((now() + interval '8 days') at time zone 'Europe/Bucharest')::date)::text,
  'a writer who wasn''t warned is in it too, with a day');
select is(pg_temp.listed(2) -> 'is_proof_missing', 'false'::jsonb, 'but can''t be closed for missing proof yet');
select is(pg_temp.listed(3), null, 'while the 14 days run, nobody has to decide');
select is(pg_temp.listed(4) ->> 'decide_by', (((now() + interval '11 days') at time zone 'Europe/Bucharest')::date)::text,
  'a failed check without an open request shows, 14 days after the last decision');
select is(pg_temp.listed(5), null, 'a document to correct a date starts nothing');
select is(public.age_proof_closing_at(pg_temp.member(7)), null, 'not even when the check failed: the correction isn''t counted');
select is(pg_temp.listed(6), null, 'the UK isn''t in this list: its clean-up works as before');
select pg_temp.sign_in('11');
select is(pg_temp.problem('select public.admin_age_decisions_waiting()'), 'not_allowed', 'denied: support don''t see the list');
select is(pg_temp.problem(format('select public.admin_age_closing(%L)', pg_temp.member(1))), 'not_allowed', 'nor the closing form');
select is(pg_temp.problem(format('select public.admin_close_account_for_age(%L, ''date_false'', ''x'', ''y'')', pg_temp.member(1))),
  'not_allowed', 'and can''t close an account');
select pg_temp.as_owner();

/* ---------- 2. The switch is off: nothing closes ---------- */

select is(public.age_check_email_due(pg_temp.member(2)), null, 'off: nobody is told that the account will close');
select is(pg_temp.close_for(1, 'proof_missing'), 'not_yet', 'off: staff can''t close for age');
select pg_temp.sign_in('10');
select is(public.admin_age_closing(pg_temp.member(1)), null, 'off: the form has nothing to offer');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
update public.settings set value = '"delete"' where key = 'banned_content_deletion';

/* ---------- 3. The emails ---------- */

-- 8 and 9: fifteen in Romania, no parent answered, 90 days old; 8 wrote a story. 10: the parent withdrew.
select pg_temp.join_from(8, 'RO', 'pending', (now() - interval '15 years 2 months')::date); select pg_temp.write_story(8);
select pg_temp.join_from(9, 'RO', 'pending', (now() - interval '15 years 2 months')::date);
select is(pg_temp.state(8), 'awaiting_parental_consent', 'the test account waits for a parent');

select is(public.age_check_email_due(pg_temp.member(2)), 'closing_seven_days_left', 'Sweden: the email says that we close');
select is(public.age_check_email_due(pg_temp.member(6)), 'seven_days_left', 'the UK: the email says that we delete');
select is(public.age_check_email_due(pg_temp.member(8)), 'parent_seven_days_left', 'a writer who waits for a parent is warned');
select is(public.age_check_email_due(pg_temp.member(9)), null, 'someone who wrote nothing isn''t');
select is(public.age_check_email_due(pg_temp.member(5)), null, 'nor someone whose date is being corrected');
create temp table claimed as select email from jsonb_array_elements(public.age_check_email_claim(
  (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'))) as email;
select is((select email ->> 'last_day' from claimed where email ->> 'id' = pg_temp.member(8)::text),
  ((now() at time zone 'UTC')::date + 7)::text, 'a late email names a day 7 days away');
select is((select public.age_check_email_mark_sent((select decrypted_secret from vault.decrypted_secrets
    where name = 'email_worker_key'), pg_temp.member(8), 'parent_seven_days_left')), true, 'the worker marks it');
select is(public.age_check_email_due(pg_temp.member(8)), null, 'and it isn''t sent twice');
select public.erase_unchecked_accounts();
select is(pg_temp.state(9), 'deleted', 'without writing, no parent''s yes in 14 days deletes the account, as before');
select is(pg_temp.state(8), 'awaiting_parental_consent', 'a writer stays for 7 days after the email');
select is(pg_temp.state(1) || ' ' || pg_temp.state(2) || ' ' || pg_temp.state(4),
  'age_check_failed age_check_failed age_check_failed', 'outside the three countries the clean-up deletes nothing');
select pg_temp.warned(8, 9);
select public.erase_unchecked_accounts();
select is(pg_temp.state(8), 'deleted', 'then it goes');

/* ---------- 4. Closing ---------- */

select is(pg_temp.close_for(3, 'proof_missing'), 'proof_not_due', 'not before the 14 days are over');
select is(pg_temp.close_for(2, 'proof_missing'), 'proof_not_due', 'not before a writer was warned');
select pg_temp.warned(2, 3);
select is(pg_temp.close_for(2, 'proof_missing'), 'proof_not_due', 'nor in the 7 days after the email');
select pg_temp.warned(2, 9);
select is(pg_temp.close_for(6, 'proof_missing'), 'proof_not_due', 'the UK deletes, so it has no closing for missing proof');
select is(pg_temp.close_for(1, 'spam'), 'unknown_reason', 'only the four reasons');
insert into public.age_proof_files (manual_age_check_id, user_id, role, document_kind, object_name)
  select id, user_id, 'own_document', 'passport', gen_random_uuid() || '.jpg'
  from public.manual_age_checks where user_id = pg_temp.member(3);
select is(pg_temp.close_for(3, 'date_false'), 'proof_waiting', 'a document that waits is read first');
delete from public.age_proof_files where user_id = pg_temp.member(3);
select pg_temp.sign_in('10');
select is((select string_agg(reason ->> 'reason' || ':' || coalesce(reason ->> 'problem', 'ok'), ' ')
    from jsonb_array_elements(public.admin_age_closing(pg_temp.member(3)) -> 'reasons') as reason),
  'proof_missing:proof_not_due date_false:ok below_joining_age:ok parent_missing:ok', 'the form says which reasons fit now');
select is((select count(*)::integer from jsonb_array_elements(public.admin_age_closing(pg_temp.member(3)) -> 'reasons') as reason
    where reason ->> 'message' like '%account%'), 4, 'each with words in the member''s language');
select pg_temp.as_owner();
select is(pg_temp.close_for(2, 'proof_missing'), null, 'the 14 days and the warning are over: closed');
select is(pg_temp.state(2) || ' ' || (pg_temp.ban_of(2)).age_reason, 'banned proof_missing', 'it is a ban with its reason');
select is((select status from public.manual_age_checks where user_id = pg_temp.member(2)), 'refused', 'the open request ends with it');
select is((select ground_key || ': ' || facts from public.statements_of_reasons where sanction_id = (pg_temp.ban_of(2)).id),
  'age_rules: The account is closed.', 'the statement of reasons names the age rules and the facts');
select is(pg_temp.close_for(3, 'below_joining_age') is null and pg_temp.close_for(1, 'date_false') is null
  and pg_temp.close_for(4, 'parent_missing') is null, true, 'the other three reasons work too');
select is(pg_temp.listed(2), null, 'a closed account leaves the list');

/* ---------- 5. How long things are kept ---------- */

select is((select array_agg((ends_at at time zone 'UTC')::date - (now() at time zone 'UTC')::date order by user_id)
    from public.banned_content_terms() where user_id in (pg_temp.member(3), pg_temp.member(4))), array[30, 30],
  'below the joining age, or no parent''s yes: 30 days');
select is((select ends_at from public.banned_content_terms() where user_id = pg_temp.member(2)), now() + interval '12 months',
  'missing proof: 12 months');
select is(public.ban_record_ends_at(pg_temp.ban_of(2)), now() + interval '12 months', 'and the ban ends with the content');
select is(public.ban_record_ends_at(pg_temp.ban_of(1)), now() + interval '3 years', 'a false date keeps the ban 3 years');
select pg_temp.write_story(3);
select pg_temp.letters_leave();
select public.plan_ended_banned_accounts();
select is((select delete_after from public.account_deletions where user_id = pg_temp.member(3)), now() + interval '30 days',
  'the first night plans the deletion for day 30, not later');
select is(public.banned_deletion_json(pg_temp.member(3), false) - 'delete_on', '{"reference": null, "keep_years": 3, "waits": false,
    "keeps_evidence": false, "username": null, "kept_days": 30}'::jsonb, 'the letter says 30 days');

-- An appeal against the closing.
insert into public.appeals (reference, user_id, statement_id, explanation)
  select 'A-637', user_id, id, 'I am old enough.' from public.statements_of_reasons
  where sanction_id = (pg_temp.ban_of(3)).id;
select is(public.banned_deletion_json(pg_temp.member(3), false) -> 'waits_fully', 'true'::jsonb, 'with an open appeal the letter says that everything waits');
select pg_temp.date_comes(3);
select public.delete_banned_accounts();
select is(pg_temp.story_count(3), 1, 'an open appeal stops the whole deletion');
delete from public.appeals where user_id = pg_temp.member(3);
select public.delete_banned_accounts();
select is(pg_temp.story_count(3)::text || ' ' || pg_temp.state(3), '0 deleted', 'after it, the content and the profile go');

-- Missing proof, twelve months later.
update public.settings set value = to_jsonb(now() - interval '2 years') where key = 'banned_account_rights_since';
update public.sanctions set starts_at = now() - interval '12 months 1 day' where id = (pg_temp.ban_of(2)).id;
select public.plan_ended_banned_accounts();
select is(public.banned_deletion_json(pg_temp.member(2), false) ->> 'ban_ends_on',
  ((now() - interval '1 day') at time zone 'Europe/Bucharest')::date::text, 'the letter says that the ban goes too');
select pg_temp.date_comes(2);
select public.delete_banned_accounts();
select public.delete_ended_ban_records();
select is(pg_temp.story_count(2) + (select count(*)::integer from public.sanctions where user_id = pg_temp.member(2))
  + public.is_email_banned('m637-2@example.com')::integer, 0, 'content, ban and scrambled address go together');

/* ---------- 6. Opening it again ---------- */

select pg_temp.sign_in('10');
select public.admin_lift_sanction((pg_temp.ban_of(1)).id, 'The member will send proof.');
select pg_temp.as_owner();
select is(pg_temp.state(1) || ' ' || (select public.age_proof_can_send(profiles) from public.profiles where id = pg_temp.member(1))::text,
  'age_check_failed true', 'a lifted closing opens the account read-only, and proof can be sent');
select is(public.age_proof_closing_at(pg_temp.member(1)), now() + interval '14 days', 'with 14 new days');
select is(public.parental_consent_deadline(pg_temp.member(1)), now() + interval '14 days',
  'the same for one that waits for a parent, so the clean-up can''t take it that night');

select * from finish();
rollback;
