-- Database tests for appeals that came by email (S1-E10-30; DSA art. 20; CLAUDE.md rule 1).
-- What it proves:
-- - moderation and support staff record an appeal against a live ban; members and editors can't;
-- - the day the email arrived decides whether it was in time, never the day of recording;
-- - no ban, a person who wasn't told yet, an empty message and a second open appeal are refused;
-- - the appeal is in the same queue: the moderator who banned can't decide it, another one can;
-- - the item it is about and the sign-in address wait for the decision, and for its email;
-- - the person gets the outcome by email, upheld or overturned, also while they were leaving; an account
--   without an address gets none, and the queue says that the answer goes by hand;
-- - an appeal sent on the site still sends no such email, unless the person was banned in between;
-- - it all works while the switch `banned_account_rights` is off, and the words are not in the log.
-- Personas: adult_writer (…01), blocker (…15), blocked (…16), moderator (…10), support (…11), admin
-- (…09), editor (…12). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(45);

-- The switch is on since S1-E14-12; this test shows that appeals work without it, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';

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
create function pg_temp.member(persona text) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
-- The SQLSTATE and the hint a statement raises, as "23514:hint", or null.
create function pg_temp.problem(statement text) returns text language plpgsql as $$
declare
  found_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_hint = pg_exception_hint;
  return sqlstate || ':' || coalesce(found_hint, '');
end;
$$;
create function pg_temp.today() returns date language sql stable as $$
  select (now() at time zone 'Europe/Bucharest')::date;
$$;
-- The due email to one persona, as our email server gets it.
create function pg_temp.letter_to(persona text) returns jsonb language sql security definer as $$
  select email from jsonb_array_elements(public.email_worker_claim(
    (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100)) as email
  where email ->> 'to' = (select users.email from auth.users where users.id = pg_temp.member(persona)) limit 1;
$$;
create function pg_temp.letters_leave() returns void language sql security definer as $$
  update public.email_outbox set sent_at = now() where sent_at is null;
$$;
create function pg_temp.ban_of(persona text) returns uuid language sql security definer as $$
  select id from public.sanctions where user_id = pg_temp.member(persona) and kind = 'ban' order by starts_at desc limit 1;
$$;
create function pg_temp.moderator_bans(persona text) returns uuid language plpgsql as $$
begin
  perform pg_temp.sign_in('10');
  perform public.admin_apply_sanction(pg_temp.member(persona), 'ban', null, null, 'Spam', 'Spam.');
  perform pg_temp.as_owner();
  return pg_temp.ban_of(persona);
end;
$$;
-- The ban was decided this long ago, with its six months to appeal.
create function pg_temp.decided_ago(persona text, ago interval) returns void language sql security definer as $$
  update public.statements_of_reasons set issued_at = now() - ago, appeal_until = now() - ago + interval '6 months'
  where user_id = pg_temp.member(persona) and action = 'ban';
$$;
create function pg_temp.appeal_of(persona text) returns uuid language sql security definer as $$
  select id from public.appeals where user_id = pg_temp.member(persona) order by created_at desc, reference desc limit 1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Who may record, and when ---------- */

select pg_temp.letters_leave();
-- The seed's own open cases about the writer would hold the account too.
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(), decided_by_user_id = pg_temp.member('10')
where cases.user_id = pg_temp.member('01') and cases.status = 'open';
select is(public.is_feature_enabled('banned_account_rights'), false, 'the switch is off all along');
select pg_temp.sign_in('11');
select is(public.admin_ban_appeal(pg_temp.member('01')), null, 'an account without a ban has nothing to show');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today(), 'Please') $$),
  '23514:not_banned', 'and nothing to appeal here');
select isnt(pg_temp.moderator_bans('01'), null, 'a moderator bans the writer');
select pg_temp.decided_ago('01', interval '7 months');

select pg_temp.sign_in('16');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today(), 'Please') $$),
  '42501:', 'denied: a member');
select is(pg_temp.problem($$ select public.admin_ban_appeal(pg_temp.member('01')) $$), '42501:', 'denied: a member sees nothing either');
select pg_temp.sign_in('12');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today(), 'Please') $$),
  '42501:', 'denied: a content editor');

select pg_temp.sign_in('11');
select is(public.admin_ban_appeal(pg_temp.member('01')),
  jsonb_build_object('decided_on', ((now() - interval '7 months') at time zone 'Europe/Bucharest')::date,
    'appeal_until', ((now() - interval '7 months' + interval '6 months') at time zone 'Europe/Bucharest')::date,
    'has_email', true, 'appeal', null),
  'support sees the last day to appeal');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today(), 'Please') $$),
  '23514:too_late', 'an email that arrived after the last day is too late');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() + 1, 'Please') $$),
  '23514:received_on', 'an email can''t arrive tomorrow');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() - 300, 'Please') $$),
  '23514:received_on', 'nor before the decision');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), null, 'Please') $$),
  '23514:received_on', 'the day is needed');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() - 60, '  ') $$),
  '23514:explanation', 'and so is the message');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() - 60, repeat('a', 4001)) $$),
  '23514:explanation', 'of 4,000 characters at most');
select matches(public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() - 60, ' It was one link. ') ->> 'reference',
  '^A-\d{6}$', 'allowed: support records an email that arrived in time, though the last day is over now');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('01'), pg_temp.today() - 60, 'Again') $$),
  '23514:already_open', 'one open appeal at a time');
select is(public.admin_ban_appeal(pg_temp.member('01')) #>> '{appeal,status}', 'open', 'support sees that it is open');
select is((public.admin_ban_appeal(pg_temp.member('01')) #>> '{appeal,sent_on}')::date, pg_temp.today() - 60, 'and the day it arrived');
select pg_temp.as_owner();
select is((select row(explanation, recorded_by_user_id, original_decider_user_id)::text from public.appeals where id = pg_temp.appeal_of('01')),
  row('It was one link.', pg_temp.member('11'), pg_temp.member('10'))::text, 'the row keeps the words, who recorded it and who decided');
select is((select count(*)::integer from public.audit_log where action = 'appeal.recorded' and target_id = pg_temp.appeal_of('01')::text), 1,
  'the staff log says who recorded it');
select is((select count(*)::integer from public.audit_log where audit_log::text like '%It was one link%'), 0, 'without the person''s words');

/* ---------- 2. What waits, and who decides ---------- */

select ok('appeal' = any (public.banned_deletion_waits(pg_temp.member('01'))), 'the deletion of the account waits for the decision');
select pg_temp.sign_in('10');
select is((select row(may_decide, received_on, recorded_by_handle is not null, answer_by)::text from public.admin_appeals_queue('open')
           where id = pg_temp.appeal_of('01')), row(false, pg_temp.today() - 60, true, 'email')::text,
  'it is in the queue with the day and who recorded it; the moderator who banned can''t decide it');
select is(pg_temp.problem($$ select public.admin_decide_appeal(pg_temp.appeal_of('01'), 'upheld', 'Mine', 'No.') $$), '42501:',
  'denied: and the database refuses them');
select pg_temp.sign_in('11');
select is(pg_temp.problem($$ select public.admin_decide_appeal(pg_temp.appeal_of('01'), 'upheld', 'Mine', 'No.') $$), '42501:',
  'denied: support records but doesn''t decide');
select pg_temp.as_owner();
select pg_temp.letters_leave();
select pg_temp.sign_in('09');
select ok(public.admin_decide_appeal(pg_temp.appeal_of('01'), 'upheld', 'Same link 40 times', 'The link was in 40 comments.'),
  'allowed: another moderator keeps the decision');

/* ---------- 3. The outcome by email ---------- */

select pg_temp.as_owner();
select is(public.banned_deletion_waits(pg_temp.member('01')), array['email'], 'the sign-in address now waits for the email with the outcome');
create temporary table upheld_letter as select pg_temp.letter_to('01') as document;
select is((select document #> '{items,0,appeal_outcome}' from upheld_letter), jsonb_build_object(
    'reference', (select reference from public.appeals where id = pg_temp.appeal_of('01')), 'outcome', 'upheld',
    'message', 'The link was in 40 comments.', 'by_another_moderator', true, 'is_open', false, 'content_deleted_on', null),
  'the email gives the answer and staff''s reasons');
select is((select row(document ->> 'delivery', document ->> 'unsubscribe_key')::text from upheld_letter), '(required,)',
  'as an email that is always sent');
select pg_temp.letters_leave();
select is(public.banned_deletion_waits(pg_temp.member('01')), '{}'::text[], 'then nothing waits any more');

-- A person who was leaving when the ban came, and wins.
select isnt(pg_temp.moderator_bans('15'), null, 'a second ban');
update public.profiles set deleted_at = now() where id = pg_temp.member('15');
select pg_temp.letters_leave();
select pg_temp.sign_in('10');
select matches(public.admin_record_appeal(pg_temp.member('15'), pg_temp.today(), 'That was not me.') ->> 'reference', '^A-\d{6}$',
  'allowed: a moderator records one too');
select pg_temp.sign_in('09');
select ok(public.admin_decide_appeal(pg_temp.appeal_of('15'), 'overturned', 'Hacked account', 'Somebody else used the account.'),
  'the appeal is won');
select pg_temp.as_owner();
select is((public.active_sanction(pg_temp.member('15'), 'ban')).id, null, 'the ban is gone');
select is(pg_temp.letter_to('15') #> '{items,0,appeal_outcome}' ->> 'is_open', 'true', 'and the email says that the account is open');
select pg_temp.letters_leave();

/* ---------- 4. No address, not told yet, and appeals sent on the site ---------- */

select isnt(pg_temp.moderator_bans('16'), null, 'a third ban');
create temporary table told as select * from public.statements_of_reasons where user_id = pg_temp.member('16') and action = 'ban';
delete from public.statements_of_reasons where id = (select id from told);
grant select on told to authenticated;
select pg_temp.sign_in('11');
select is(public.admin_ban_appeal(pg_temp.member('16')) -> 'appeal_until', 'null'::jsonb, 'a person who wasn''t told yet has no last day');
select is(pg_temp.problem($$ select public.admin_record_appeal(pg_temp.member('16'), pg_temp.today(), 'Why?') $$), '23514:not_told',
  'and nothing to appeal yet');
select pg_temp.as_owner();
insert into public.statements_of_reasons select * from told;
select public.erase_closed_account(pg_temp.member('16'));
select pg_temp.letters_leave();
select pg_temp.sign_in('11');
select is(public.admin_ban_appeal(pg_temp.member('16')) -> 'has_email', 'false'::jsonb, 'support sees that the address is deleted');
select ok(public.admin_record_appeal(pg_temp.member('16'), pg_temp.today(), 'Why?') is not null, 'the appeal is still recorded');
select pg_temp.sign_in('09');
select is((select answer_by from public.admin_appeals_queue('open') where id = pg_temp.appeal_of('16')), 'hand', 'the queue says the answer goes by hand');
select ok(public.admin_decide_appeal(pg_temp.appeal_of('16'), 'upheld', 'Clear', 'It stands.'), 'it is decided');
select pg_temp.as_owner();
select is((select count(*)::integer from public.email_outbox where sent_at is null and user_id = pg_temp.member('16')), 0,
  'and no email goes to an address that is gone');

select pg_temp.sign_in('10');
select isnt(public.admin_apply_sanction(pg_temp.member('15'), 'warning', null, null, 'Spam', 'Spam again.'), null, 'a warning, which leaves sign-in open');
select pg_temp.as_owner();
update public.profiles set deleted_at = null where id = pg_temp.member('15');
insert into public.appeals (reference, user_id, statement_id, explanation, original_decider_user_id)
  select 'A-63901', user_id, id, 'Sent on the site', pg_temp.member('10') from public.statements_of_reasons
  where user_id = pg_temp.member('15') and action = 'warn';
select pg_temp.letters_leave();
select pg_temp.sign_in('09');
select public.admin_decide_appeal((select id from public.appeals where reference = 'A-63901'), 'upheld', 'Stands', 'It stands.');
select pg_temp.as_owner();
select is((select count(*)::integer from public.email_outbox where sent_at is null and delivery = 'appeal_outcome'), 0,
  'an appeal sent on the site is answered on the site');

select * from finish();
rollback;
