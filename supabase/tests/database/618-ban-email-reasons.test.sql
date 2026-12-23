-- Database tests for the reasons in the email about a ban (S1-E13-14; Laura, LEGAL, and Vera, PRIVACY,
-- 23 Dec 2026; DSA art. 17).
-- What it proves:
-- - nobody can be banned without a message to the person: from the account page, from a case, or after
--   a suspected sexual image of a child; a warning still can;
-- - the email about a ban holds the statement of reasons, with staff's words and the last day to appeal;
-- - it never quotes a private message or a note, and never what is illegal to share;
-- - it says nothing about who reported, and an address that was never confirmed gets no email;
-- - after the ban is lifted the email holds no reasons: the person signs in and reads them there;
-- - members and visitors can't call the internal functions.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

-- A fresh password sign-in, as Supabase's tokens carry it in "amr": staff changes need one.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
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
create function pg_temp.member(persona text) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
-- The reasons for a ban in the emails our email server gets for one person; null without any.
create function pg_temp.emailed_reasons(persona text) returns jsonb language sql security definer as $$
  select item -> 'ban_reasons'
  from jsonb_array_elements(public.email_worker_claim(
    (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100)) as email,
    jsonb_array_elements(email -> 'items') as item
  where email ->> 'to' = (select users.email from auth.users where users.id = pg_temp.member(persona))
    and item ? 'ban_reasons';
$$;
-- Makes every waiting email due again, as before the worker asked.
create function pg_temp.make_due_again() returns void language sql security definer as $$
  update public.email_outbox set claimed_at = null, sent_at = null, attempts = 0;
$$;
create temporary table kept (label text primary key, id uuid, document jsonb);
grant all on kept to anon, authenticated;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Only this test's emails are due.
delete from public.email_outbox;

/* ---------- 1. A ban needs a message to the person ---------- */

select pg_temp.sign_in('10');
select is(pg_temp.problem($$ select public.admin_apply_sanction(pg_temp.member('01'), 'ban', null, null, 'Threats.') $$),
  '23514:person_message_missing', 'a ban from the account page needs a message to the person');
select is(pg_temp.problem($$ select public.admin_apply_sanction(pg_temp.member('01'), 'ban', null, null, 'Threats.', '  ') $$),
  '23514:person_message_missing', 'and spaces don''t count');
select is(pg_temp.problem($$ select public.admin_apply_sanction(pg_temp.member('01'), 'warning', null, null, 'Rude.') $$),
  null, 'a warning still goes without one');

-- A member reports a profile, and the moderator decides that case.
select pg_temp.sign_in('15');
select public.report_item('profile', 'teacher', 'hate', 'Reporter words');
select pg_temp.sign_in('10');
insert into kept (label, id)
  select 'case', cases.id from public.cases where user_id = pg_temp.member('07') and status = 'open' limit 1;
select isnt((select id from kept where label = 'case'), null, 'there is an open case');
select is(pg_temp.problem($$ select public.admin_decide_case((select id from kept where label = 'case'), 'ban', 'Hate speech.') $$),
  '23514:person_message_missing', 'a ban from a case needs one too');
select is((select status::text from public.cases where id = (select id from kept where label = 'case')), 'open',
  'the refused decision leaves the case open');
reset role;
select is((public.active_sanction(pg_temp.member('07'), 'ban')).id, null, 'and the account as it was');
select is(pg_temp.problem($$ select public.close_account_for_abuse_image(
    (select cases from public.cases where id = (select id from kept where label = 'case')), 'Note', ' ') $$),
  '23514:person_message_missing', 'closing the account after a sexual image of a child needs one too');

/* ---------- 2. The email holds the reasons ---------- */

select pg_temp.sign_in('10');
select ok(public.admin_decide_case((select id from kept where label = 'case'), 'ban', 'Internal note', null,
  'The bio attacked an ethnic group on 20 December.'), 'with a message the ban goes through');
reset role;
insert into kept (label, document) values ('email', pg_temp.emailed_reasons('07'));
select results_eq(
  $$ select document ->> 'facts', document ->> 'action', document ->> 'item_type', document ->> 'item_summary',
       (document ->> 'appeal_until')::timestamptz > now() + interval '5 months' from kept where label = 'email' $$,
  $$ values ('The bio attacked an ethnic group on 20 December.', 'ban', 'profile',
       '@teacher', true) $$,
  'the email gives staff''s words, what it is about and the last day to appeal');
select ok(not exists (select 1 from kept where label = 'email'
    and (document::text like '%Reporter words%' or document::text like '%Internal note%'
         or document::text like '%blocker%')),
  'and nothing about the reporter, their words or the staff note');

/* ---------- 3. What the email never quotes ---------- */

update public.statements_of_reasons set item_type = 'message', item_summary = 'Private message from @teacher: hello Ana'
  where user_id = pg_temp.member('07') and action = 'ban';
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07') -> 'item_summary', 'null'::jsonb, 'a private message is never quoted');
update public.statements_of_reasons set item_type = 'class_teacher_note', item_summary = 'Teacher''s note: Ana is late'
  where user_id = pg_temp.member('07') and action = 'ban';
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07') -> 'item_summary', 'null'::jsonb, 'nor a teacher''s note about a pupil');
update public.statements_of_reasons set item_type = 'comment', item_summary = 'Comment on chapter 1 of Salt: words',
    ground = 'law', ground_key = 'terrorism'
  where user_id = pg_temp.member('07') and action = 'ban';
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07') -> 'item_summary', 'null'::jsonb, 'nor words that are illegal to share');
update public.statements_of_reasons set item_type = 'chapter', item_summary = 'Chapter 1 of Salt'
  where user_id = pg_temp.member('07') and action = 'ban';
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07') ->> 'item_summary', 'Chapter 1 of Salt', 'a chapter is named by its number and story');

/* ---------- 4. Who gets no reasons by email ---------- */

update auth.users set email_confirmed_at = null where id = pg_temp.member('07');
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07'), null, 'an address that was never confirmed gets no email');
update auth.users set email_confirmed_at = now() where id = pg_temp.member('07');
select pg_temp.sign_in('10');
select public.admin_lift_sanction((select sanctions.id from public.sanctions
  where user_id = pg_temp.member('07') and kind = 'ban' and lifted_at is null), 'Lifted for the test.');
reset role;
select pg_temp.make_due_again();
select is(pg_temp.emailed_reasons('07'), null, 'after the ban ended the person signs in and reads them there');

/* ---------- 5. Who may call what ---------- */

select ok(not has_function_privilege('authenticated', 'public.ban_reasons_json(text)', 'execute')
  and not has_function_privilege('anon', 'public.ban_reasons_json(text)', 'execute'), 'nobody reads the reasons by reference');
select ok(not has_function_privilege('authenticated', 'public.with_ban_notice(uuid, jsonb)', 'execute')
  and not has_function_privilege('anon', 'public.with_ban_notice(uuid, jsonb)', 'execute'), 'nor through the email step');
select is(public.ban_reasons_json('S-999999'), null, 'without a statement there are no reasons');

select * from finish();
rollback;
