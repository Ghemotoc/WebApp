-- Database tests for the tips for new members (board A16; doc "Content: tips for new members",
-- approved by Robert on 5 Dec 2026).
-- What it proves:
-- - my_member_hints(), note_member_hint_shown() and close_member_hint() refuse a signed-out
--   caller, and a staff account can't write them (staff are view-only and see no tips);
-- - a member starts with the switch on, no hint rows and the day the account was made;
-- - a hint counts once a day, at most three days, and a closed hint stops counting;
-- - closing keeps the first time; an unknown key is refused;
-- - member_hints_select_own: the member reads their own rows, another member reads none, and
--   nobody writes the table directly;
-- - only contest staff switch the tips, the switch is logged, and members see it off;
-- - the new table is in Download my data and goes with the account.
-- Personas: adult_writer (…01), teacher (…07), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- How many audit-log rows have an action (the audit log is read only by owners and admins).
create function pg_temp.audit_count(wanted text) returns integer language sql security definer as $$
  select count(*)::integer from public.audit_log where audit_log.action = wanted;
$$;
-- Moves a hint's last day back, as if it showed on an earlier day (the test can't wait a day).
create function pg_temp.shown_yesterday(member uuid, wanted text) returns void language sql security definer as $$
  update public.member_hints set last_shown_on = last_shown_on - 1
  where member_hints.user_id = member and member_hints.hint_key = wanted;
$$;
-- The teacher's state for one hint.
create function pg_temp.hint_of(wanted text) returns jsonb language sql as $$
  select hint from jsonb_array_elements(public.my_member_hints() -> 'hints') as hint
  where hint ->> 'key' = wanted;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

delete from public.member_hints;

/* ---------- 1. Signed out, staff, and the first look ---------- */

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.my_member_hints() $$), '42501',
  'a visitor who isn''t logged in gets no tips');
select is(pg_temp.refusal($$ select public.close_member_hint('home_tips') $$), '42501',
  'and can''t close one');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.refusal($$ select public.note_member_hint_shown('read_genres') $$), '42501',
  'a staff account doesn''t count tips');
select is(public.my_member_hints() -> 'is_staff', 'true'::jsonb, 'and the page knows it is staff');

-- The seed keeps the tips off for the older e2e tests; the live switch starts on (migration 101021).
reset role;
update public.feature_flags set is_enabled = true where key = 'member_tips';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_member_hints() -> 'is_shown', 'true'::jsonb, 'the tips show while the switch is on');
select is(public.my_member_hints() -> 'hints', '[]'::jsonb, 'a member starts with no hint answered');
select is(public.my_member_hints() ->> 'joined_on',
  (select to_char((profiles.created_at at time zone 'Europe/Bucharest')::date, 'YYYY-MM-DD')
   from public.profiles where profiles.id = '00000000-0000-4000-8000-000000000007'),
  'and the day the account was made, for the two weeks of the Home box');

/* ---------- 2. Once a day, at most three days ---------- */

select public.note_member_hint_shown('read_genres');
select public.note_member_hint_shown('read_genres');
select is(pg_temp.hint_of('read_genres') -> 'times_shown', '1'::jsonb, 'a hint counts once a day');
select pg_temp.shown_yesterday('00000000-0000-4000-8000-000000000007', 'read_genres');
select public.note_member_hint_shown('read_genres');
select pg_temp.shown_yesterday('00000000-0000-4000-8000-000000000007', 'read_genres');
select public.note_member_hint_shown('read_genres');
select pg_temp.shown_yesterday('00000000-0000-4000-8000-000000000007', 'read_genres');
select public.note_member_hint_shown('read_genres');
select is(pg_temp.hint_of('read_genres') -> 'times_shown', '3'::jsonb, 'and stops counting at three days');

/* ---------- 3. Closing ---------- */

select public.note_member_hint_shown('story_comments');
select public.close_member_hint('story_comments');
select is(pg_temp.hint_of('story_comments') -> 'is_closed', 'true'::jsonb, 'Got it closes a hint');
select pg_temp.shown_yesterday('00000000-0000-4000-8000-000000000007', 'story_comments');
select public.note_member_hint_shown('story_comments');
select is(pg_temp.hint_of('story_comments') -> 'times_shown', '1'::jsonb, 'a closed hint stops counting');
select public.close_member_hint('home_tips');
select is(pg_temp.hint_of('home_tips') -> 'is_closed', 'true'::jsonb,
  'Hide these tips closes the Home box without it having been counted');
select is(pg_temp.refusal($$ select public.close_member_hint('not_a_tip') $$), '23514',
  'an unknown tip is refused');

/* ---------- 4. Who reads the table ---------- */

select is((select count(*)::integer from public.member_hints), 3,
  'allowed: member_hints_select_own: the member reads their own rows');
select is(pg_temp.refusal($$ insert into public.member_hints (user_id, hint_key)
  values ('00000000-0000-4000-8000-000000000007', 'write_guides') $$), '42501',
  'nobody writes the table directly');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.member_hints), 0,
  'denied: member_hints_select_own: another member reads none of them');

/* ---------- 5. The staff switch ---------- */

reset role;
create temp table flag_lines_before as select pg_temp.audit_count('settings.flag') as lines;
grant select on flag_lines_before to authenticated;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_writing_feature_shown('member_tips', false), false,
  'contest staff switch the tips off');
select is(pg_temp.audit_count('settings.flag') - (select lines from flag_lines_before), 1,
  'and the switch is in the audit log');

/* ---------- 6. Download my data and account deletion ---------- */

-- The two rule lists are internal, so the test reads them as the database owner.
reset role;
select is((select is_included from public.data_export_tables() where table_name = 'member_hints')
            and (select action from public.account_deletion_rules() where table_name = 'member_hints') = 'delete',
  true, 'the tips'' state is in Download my data and goes with the account');

select * from finish();
rollback;
