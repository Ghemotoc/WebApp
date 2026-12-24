-- Database tests for the time limits of banned accounts (S1-E13-12; Laura, LEGAL, and Vera, PRIVACY,
-- 23 Dec 2026; GDPR art. 5(1)(e)).
-- What it proves:
-- - with the switch off nothing is planned, counted, emailed or deleted;
-- - switching it on keeps the day, and a ban older than that day counts from it and gets a copy link once;
-- - while the setting says "count only" nothing is deleted, and staff who handle data requests see how
--   many accounts it is about; nobody else sees it;
-- - with "delete" the email leaves 30 days before, with a new copy link, and the content goes 12 months
--   after the ban; an open appeal keeps its item; a copy that staff must check first waits for them;
-- - a lifted ban stops it, and an account closed for non-use gets its usual days again;
-- - the ban, its case and the scrambled address go after 3 years, 3 years after an appeal decision, or 5
--   years after a sexual image of a child, and never before the account itself is deleted;
-- - a new ban says whether the person was under 18; staff keep such a ban with a reason in the log;
-- - moderation staff find a banned account by its address after the address was deleted.
-- Personas: adult_writer (…01), teen_17 (…02), blocker (…15), blocked (…16), moderator with
-- safeguarding (…10), support (…11), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(62);

-- The switch is on since S1-E14-12; this test begins with it off, before any day was kept, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';
delete from public.settings where key = 'banned_account_rights_since';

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
create function pg_temp.address(persona text) returns text language sql security definer as $$
  select users.email from auth.users where users.id = pg_temp.member(persona);
$$;
-- The due email to one persona, as our email server gets it.
create function pg_temp.letter_to(persona text) returns jsonb language sql security definer as $$
  select email from jsonb_array_elements(public.email_worker_claim(
    (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100)) as email
  where email ->> 'to' = pg_temp.address(persona) limit 1;
$$;
create function pg_temp.letters_leave() returns void language sql security definer as $$
  update public.email_outbox set sent_at = now() where sent_at is null;
$$;
create function pg_temp.ban_of(persona text) returns uuid language sql security definer as $$
  select id from public.sanctions where user_id = pg_temp.member(persona) and kind = 'ban' limit 1;
$$;
-- A ban happened this long ago.
create function pg_temp.banned_since(persona text, ago interval) returns void language sql security definer as $$
  update public.sanctions set starts_at = now() - ago where id = pg_temp.ban_of(persona);
$$;
-- The deletion's date has come and the copy link ran out.
create function pg_temp.date_comes(persona text) returns void language sql security definer as $$
  update public.account_deletions set requested_at = now() - interval '40 days', delete_after = now() - interval '1 day'
  where user_id = pg_temp.member(persona) and cancelled_at is null and completed_at is null;
  update public.banned_account_copy_links set expires_at = now() - interval '1 day' where user_id = pg_temp.member(persona);
$$;
create function pg_temp.moderator_bans(persona text) returns uuid language plpgsql as $$
begin
  perform pg_temp.sign_in('10');
  perform public.admin_apply_sanction(pg_temp.member(persona), 'ban', null, null, 'Spam', 'Spam.');
  perform pg_temp.as_owner();
  return pg_temp.ban_of(persona);
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Test data ---------- */

select pg_temp.letters_leave();
-- The seed's own open cases about two personas would hold them.
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(), decided_by_user_id = pg_temp.member('10')
where cases.user_id in (pg_temp.member('01'), pg_temp.member('15')) and cases.status = 'open';
-- The seed's own banned account is already deleted, so that only the bans below count.
insert into public.account_deletions (user_id, delete_after, completed_at) values (pg_temp.member('14'), now() + interval '1 day', now());
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
  select '62500000-0000-4000-9000-000000000001', pg_temp.member('01'), 'end625-1', 'Goes', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing';
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, status,
  decision, decided_at, decided_by_user_id)
  values ('62500000-0000-4000-9500-000000000001', 'C-62501', pg_temp.member('01'), 'story', '62500000-0000-4000-9000-000000000001',
    'report', 'two_days', now(), 'harassment', 'decided', 'remove', now(), pg_temp.member('10'));
insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, reporter_age_band, reference, case_id)
  values (pg_temp.member('16'), 'story', '62500000-0000-4000-9000-000000000001', pg_temp.member('01'), 'harassment', '18_plus',
    'R-62501', '62500000-0000-4000-9500-000000000001');

/* ---------- 1. Off: nothing ---------- */

select isnt(pg_temp.moderator_bans('01'), null, 'the writer is banned');
update public.sanctions set case_id = '62500000-0000-4000-9500-000000000001' where id = pg_temp.ban_of('01');
update public.statements_of_reasons set case_id = '62500000-0000-4000-9500-000000000001' where sanction_id = pg_temp.ban_of('01');
select pg_temp.banned_since('01', interval '4 years');
select pg_temp.letters_leave();
select is(public.run_banned_account_terms(), '{"copies": 0, "planned": 0, "records": 0}'::jsonb, 'off: the nightly job does nothing');
select pg_temp.sign_in('11');
select is(public.admin_banned_content_count(), null, 'off: staff see no count');
select pg_temp.as_owner();
select is(public.setting_value('banned_account_rights_since'), null, 'off: no day is kept');

/* ---------- 2. On: the day, and older bans ---------- */

update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select is((public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz, now(), 'the switch keeps the day it went on');
update public.settings set value = to_jsonb(now() - interval '1 day') where key = 'banned_account_rights_since';
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';
update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select is((public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz, now() - interval '1 day',
  'and switching it off and on again changes nothing');
select is((select ends_at from public.banned_content_terms() where user_id = pg_temp.member('01')),
  now() - interval '1 day' + interval '12 months', 'an older ban has twelve months from that day');
select is(public.run_banned_account_terms(), '{"copies": 1, "planned": 0, "records": 0}'::jsonb,
  'the older ban gets the copy link its email never had');
select ok(pg_temp.letter_to('01') #> '{items,0,account_copy}' is not null, 'as an email with the link');
select pg_temp.letters_leave();
select is(public.run_banned_account_terms() -> 'copies', '0'::jsonb, 'once');
select isnt(pg_temp.moderator_bans('16'), null, 'a ban after the switch');
select is(public.run_banned_account_terms() -> 'copies', '0'::jsonb, 'gets no second email: its own has the link');
select pg_temp.letters_leave();

/* ---------- 3. Count only ---------- */

update public.settings set value = to_jsonb(now() - interval '6 years') where key = 'banned_account_rights_since';
select pg_temp.banned_since('16', interval '11 months 10 days');
select is(public.run_banned_account_terms() -> 'planned', '0'::jsonb, 'count only: nothing is planned');
select is((select count(*)::integer from public.email_outbox where sent_at is null), 0, 'count only: nobody is emailed');
select is(public.delete_banned_accounts(), 0, 'count only: nothing is deleted');
select pg_temp.sign_in('11');
select is(public.admin_banned_content_count() - 'next_on', '{"months": 12, "notice_days": 30, "over": 1, "soon": 1}'::jsonb,
  'allowed: support see how many accounts it is about');
select is((public.admin_banned_content_count() ->> 'next_on')::date,
  ((now() - interval '11 months 10 days' + interval '12 months') at time zone 'Europe/Bucharest')::date, 'and the next date');
select is(pg_temp.problem($$ select public.run_banned_account_terms() $$), '42501:', 'denied: staff can''t run the job');
select pg_temp.sign_in('10');
select is(pg_temp.problem($$ select public.admin_banned_content_count() $$), '42501:not_allowed',
  'denied: a moderator doesn''t handle data requests');
select pg_temp.sign_in('02');
select is(pg_temp.problem($$ select public.admin_banned_content_count() $$), '42501:not_allowed', 'denied: nor does a member');
select pg_temp.as_owner();

/* ---------- 4. Delete: 30 days' notice, then the content ---------- */

update public.settings set value = '"delete"' where key = 'banned_content_deletion';
select pg_temp.sign_in('11');
select is(public.admin_banned_content_count(), null, 'with "delete" there is nothing left to count');
select pg_temp.as_owner();
select is(public.run_banned_account_terms() -> 'planned', '2'::jsonb, 'both accounts are planned');
select is((select delete_after from public.account_deletions where user_id = pg_temp.member('16') and reason = 'banned_term'),
  greatest(now() + interval '30 days', now() - interval '11 months 10 days' + interval '12 months'),
  'never sooner than 30 days after the email');
select is(public.run_banned_account_terms() -> 'planned', '0'::jsonb, 'only once');
create temporary table letter as select pg_temp.letter_to('01') as document;
select matches((select document #>> '{items,0,account_copy,token}' from letter), '^[0-9a-f]{64}$', 'the email holds a new copy link');
select is((select (document #> '{items,0,account_deletion}') - 'delete_on' from letter),
  '{"reference": null, "keep_years": 3, "waits": false, "keeps_evidence": false, "username": null, "kept_months": 12}'::jsonb,
  'and says that the twelve months are over');
select pg_temp.letters_leave();
select is(public.delete_banned_accounts(), 0, 'nothing is deleted before the day');
update public.profiles set time_zone = 'Europe/Bucharest' where id = pg_temp.member('01');
insert into public.appeals (id, reference, user_id, statement_id, explanation, original_decider_user_id)
  select '62500000-0000-4000-9600-000000000001', 'A-62501', pg_temp.member('01'), id, 'I disagree.', pg_temp.member('10')
  from public.statements_of_reasons where sanction_id = pg_temp.ban_of('01');
select pg_temp.date_comes('01');
select is(public.delete_banned_accounts(), 1, 'on the day the content goes');
select is((select count(*)::integer from public.stories where user_id = pg_temp.member('01')), 1, 'except what an open appeal is about');
select is((select time_zone from public.profiles where id = pg_temp.member('01')), null, 'the time zone goes too');
select is(public.run_banned_account_terms() -> 'records', '0'::jsonb, 'the ban stays while the appeal is open');
update public.appeals set status = 'upheld', decided_by_user_id = pg_temp.member('09'), decided_at = now() - interval '2 years',
  decision_note = 'Stands' where id = '62500000-0000-4000-9600-000000000001';
select pg_temp.letters_leave();
select public.delete_banned_accounts();
select ok((select completed_at is not null from public.account_deletions where user_id = pg_temp.member('01')), 'then the account is deleted');

/* ---------- 5. A lifted ban ---------- */

select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_lift_sanction(pg_temp.ban_of('16'), 'Our mistake') $$, 'the second ban is lifted');
select pg_temp.as_owner();
select is((select count(*)::integer from public.account_deletions where user_id = pg_temp.member('16') and cancelled_at is null), 0,
  'and its deletion stops');
select is((select count(*)::integer from public.banned_email_hashes where sanction_id = pg_temp.ban_of('16')), 0,
  'the scrambled address goes at once');
select is((select count(*)::integer from public.banned_content_terms()), 0, 'no job touches the account any more');
-- An account that had closed because nobody used it.
insert into public.account_deletions (user_id, delete_after, reason) values (pg_temp.member('15'), now() + interval '2 days', 'unused');
select isnt(pg_temp.moderator_bans('15'), null, 'a ban of an account that was closing for non-use');
select pg_temp.letters_leave();
select pg_temp.banned_since('15', interval '2 years');
select is(public.run_banned_account_terms() -> 'planned', '1'::jsonb, 'follows the time limit of a ban');
select is((select count(*)::integer from public.account_deletions where user_id = pg_temp.member('15')), 1, 'with its own row');
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_lift_sanction(pg_temp.ban_of('15'), 'Our mistake') $$, 'its ban is lifted');
select pg_temp.as_owner();
select is((select row(letter_queued_at is null, cancelled_at is null, delete_after >= now() + interval '14 days')::text
           from public.account_deletions where user_id = pg_temp.member('15')), '(t,t,t)', 'and it gets its usual days again');

/* ---------- 6. A copy that staff must check first ---------- */

select isnt(pg_temp.moderator_bans('02'), null, 'a ban of a 17-year-old');
select pg_temp.letters_leave();
select pg_temp.banned_since('02', interval '2 years');
update auth.users set email_confirmed_at = null where id = pg_temp.member('02');
select is(public.run_banned_account_terms() -> 'planned', '0'::jsonb, 'without a confirmed address nothing is planned, staff check first');
update auth.users set email_confirmed_at = now() where id = pg_temp.member('02');

/* ---------- 7. Under 18 at the ban ---------- */

select is((select was_under_18 from public.sanctions where id = pg_temp.ban_of('02')), true, 'the ban says the person was under 18');
select is((select was_under_18 from public.sanctions where id = pg_temp.ban_of('01')), false, 'and that another was not');
select pg_temp.sign_in('10');
select is((select was_under_18 from public.admin_account_sanctions(pg_temp.member('02')) where kind = 'ban'), true, 'staff see it');
select is(pg_temp.problem($$ select public.admin_keep_ban(pg_temp.ban_of('02'), ' ') $$), '23514:', 'keeping the ban needs a reason');
select is(pg_temp.problem($$ select public.admin_keep_ban(pg_temp.ban_of('01'), 'x') $$), '23514:', 'and is only for a person who was under 18');
select lives_ok($$ select public.admin_keep_ban(pg_temp.ban_of('02'), 'The threats were repeated') $$, 'allowed: a moderator keeps it');
select pg_temp.sign_in('11');
select is(pg_temp.problem($$ select public.admin_keep_ban(pg_temp.ban_of('02'), 'x') $$), '42501:', 'denied: support can''t decide');
select pg_temp.as_owner();
select is((select count(*)::integer from public.audit_log where action = 'sanction.early_end_refused'
           and target_user_id = pg_temp.member('02') and reason = 'The threats were repeated'), 1, 'the reason is in the staff log');

/* ---------- 8. The end of the ban's record ---------- */

create temporary table old_address as select 'adult_writer@' || split_part(pg_temp.address('02'), '@', 2) as address;
grant select on old_address to authenticated;
select ok(public.is_email_banned((select address from old_address)), 'the deleted address is still refused');
select pg_temp.sign_in('10');
select is((select user_id from public.admin_user_lookup((select address from old_address))), pg_temp.member('01'),
  'a moderator finds the account by the address it had');
select pg_temp.sign_in('11');
select is((select count(*)::integer from public.admin_user_lookup((select address from old_address))), 0,
  'support, who can''t decide about bans, doesn''t');
select pg_temp.as_owner();
select is(public.run_banned_account_terms() -> 'records', '0'::jsonb, 'four years after the ban, but two after the appeal: it stays');
update public.appeals set decided_at = now() - interval '3 years' where id = '62500000-0000-4000-9600-000000000001';
update public.cases set top_reason = 'child_sexual_content' where id = '62500000-0000-4000-9500-000000000001';
select is(public.run_banned_account_terms() -> 'records', '0'::jsonb, 'after a sexual image of a child, three years aren''t enough');
update public.cases set top_reason = 'harassment' where id = '62500000-0000-4000-9500-000000000001';
select is(public.run_banned_account_terms() -> 'records', '1'::jsonb, 'three years after the appeal the ban goes');
select is((select count(*)::integer from public.sanctions where user_id = pg_temp.member('01'))
  + (select count(*)::integer from public.cases where id = '62500000-0000-4000-9500-000000000001')
  + (select count(*)::integer from public.reports where reference = 'R-62501')
  + (select count(*)::integer from public.appeals where id = '62500000-0000-4000-9600-000000000001')
  + (select count(*)::integer from public.statements_of_reasons where user_id = pg_temp.member('01') and action = 'ban'), 0,
  'with its case, reports, decision and appeal');
select ok(not public.is_email_banned((select address from old_address)), 'and the address can join again');
update public.sanctions set starts_at = now() - interval '9 years' where id = pg_temp.ban_of('02');
select is(public.run_banned_account_terms() -> 'records', '0'::jsonb, 'a ban never goes before the account itself is deleted');
select is((select count(*)::integer from cron.job where jobname = 'run-banned-account-terms'), 1, 'the job runs every night');

-- The words that staff cut out of a chapter go with the case (Vera, 23 Dec 2026).
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
  select '62500000-0000-4000-9000-000000000009', pg_temp.member('16'), 'end625-9', 'Cut', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing';
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
  values ('62500000-0000-4000-9100-000000000009', '62500000-0000-4000-9000-000000000009', pg_temp.member('16'), 'd6250009', 1,
    'Cut', 'Text.', 1, 'draft');
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, status, decision,
  decided_at, decided_by_user_id)
  values ('62500000-0000-4000-9500-000000000009', 'C-62509', pg_temp.member('16'), 'story', '62500000-0000-4000-9000-000000000009',
    'report', 'two_days', now(), 'harassment', 'decided', 'remove', now(), pg_temp.member('10'));
insert into public.story_revisions (id, story_id, user_id, changed_by_user_id, change_kind, reason_code,
  reason_text, before_values, after_values)
  values ('62500000-0000-4000-9200-000000000009', '62500000-0000-4000-9000-000000000009', pg_temp.member('16'), pg_temp.member('10'),
    'passage', 'community_rules', 'Cut.', '{}', '{}');
insert into public.removed_passages (user_id, story_id, chapter_id, story_revision_id, case_id, removed_by_user_id, removed_text,
  marker_starts_at, marker)
  values (pg_temp.member('16'), '62500000-0000-4000-9000-000000000009', '62500000-0000-4000-9100-000000000009',
    '62500000-0000-4000-9200-000000000009', '62500000-0000-4000-9500-000000000009', pg_temp.member('10'), 'Cut words.', 1, '[Removed]');
select public.delete_moderation_case('62500000-0000-4000-9500-000000000009');
select is((select count(*)::integer from public.removed_passages where user_id = pg_temp.member('16')), 0,
  'the words staff cut out go with the case');

select * from finish();
rollback;
