-- Database tests for writing days, the writing month, the streak and the milestones (NEWLOOK-3c;
-- boards A01, A03 and J34; handover Features tab: "Writing days with a weekly target; from 18 an
-- optional streak with two rest days" and "Milestones as text marks").
-- What it proves:
-- - writing_run_length() lets two days without words in each Monday-to-Sunday week pass without
--   breaking a run, and a third one ends it;
-- - my_writing_days() and save_writing_habit() refuse a signed-out caller; a writer starts with no
--   target, a 15,000-word goal and no streak, and the week runs Monday to Sunday;
-- - save_writing_habit() keeps the choices and refuses a target or goal outside the choices;
-- - writing_habits_select_own: the member reads their own row, another member reads none, and
--   nobody writes the table directly;
-- - the streak counts the run still going, and once it ends it shows the last run, never zero;
-- - a member under 18 can't ask for a streak and is never offered one;
-- - only contest staff switch the writing days or the milestones, each switch is logged, and a
--   switched-off box answers null;
-- - the milestones mark the first 5,000 words and the tenth note from someone else on one chapter
--   with the day they came, leave out "First 5,000 words" when the goal is 5,000, and stay "next"
--   until they come;
-- - the new table is in Download my data and goes with the account.
-- Personas: adult_writer (…01), teen_17 (…02), teacher (…07), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(33);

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
-- The milestones as "key=day" (or "key=next"), in the database's order.
create function pg_temp.milestones() returns text language sql as $$
  select string_agg(mark ->> 'key' || '=' || coalesce(mark ->> 'reached_on', 'next'), ',' order by place)
  from jsonb_array_elements(public.my_writing_days() -> 'milestones') with ordinality as marks (mark, place);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The teen persona is active only once the March flags are off.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'parental_consent');
-- A clean start for the writer, and one draft chapter readers' notes can sit on.
delete from public.writing_days where user_id = '00000000-0000-4000-8000-000000000001';
delete from public.writing_habits;
delete from public.comments where chapter_id in (
  select id from public.chapters where user_id = '00000000-0000-4000-8000-000000000001');
delete from public.contest_entries where user_id = '00000000-0000-4000-8000-000000000001';
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'wd476001', 951, 'Zile', '', 0, 'draft');

/* ---------- 1. The run's rule: two rest days a week ---------- */

-- Week of Monday 16 November 2026: words on Monday, Wednesday, Thursday and Friday.
select is(public.writing_run_length(array['2026-11-16', '2026-11-18', '2026-11-19', '2026-11-20']::date[], '2026-11-20'),
  4, 'a missed Tuesday is a rest day: the run counts the four days with words');
select is(public.writing_run_length(array['2026-11-16', '2026-11-20']::date[], '2026-11-20'),
  1, 'three missed days in one week end the run');
select is(public.writing_run_length(array['2026-11-13', '2026-11-16', '2026-11-17']::date[], '2026-11-17'),
  3, 'each week has its own two rest days: the weekend before carries the run back to Friday');

/* ---------- 2. Signed out, and the first look ---------- */

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.my_writing_days() $$), '42501',
  'a visitor who isn''t logged in gets no writing days');
select is(pg_temp.refusal($$ select public.save_writing_habit(4::smallint, 15000, false) $$), '42501',
  'and can''t save any');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_writing_days() - 'today' - 'week' - 'month' - 'milestones',
  '{"is_week_shown": true, "are_milestones_shown": true, "days_per_week": null, "month_goal": 15000,
    "can_show_streak": true, "shows_streak": false, "streak": null}'::jsonb,
  'a writer starts with no target, a 15,000-word goal and no streak');
select is(jsonb_array_length(public.my_writing_days() -> 'week'), 7, 'the week has seven days');
select is(extract(isodow from (public.my_writing_days() #>> '{week,0,day}')::date)::integer, 1,
  'and starts on Monday');

/* ---------- 3. The member's choices ---------- */

select is(pg_temp.refusal($$ select public.save_writing_habit(4::smallint, 50000, true) $$), 'ok',
  'a writer from 18 keeps a target of 4, a 50,000-word goal and a streak');
select is(public.my_writing_days() -> 'days_per_week', '4'::jsonb, 'and the target is kept');
select is(pg_temp.refusal($$ select public.save_writing_habit(8::smallint, 15000, false) $$), '23514',
  'a target of 8 days a week is refused');
select is(pg_temp.refusal($$ select public.save_writing_habit(4::smallint, 20000, false) $$), '23514',
  'a goal that isn''t one of the three choices is refused');

/* ---------- 4. Who reads the choices ---------- */

select is((select count(*)::integer from public.writing_habits), 1,
  'allowed: writing_habits_select_own: the member reads their own choices');
select is(pg_temp.refusal($$ insert into public.writing_habits (user_id) values ('00000000-0000-4000-8000-000000000001') $$),
  '42501', 'nobody writes the table directly, only through save_writing_habit()');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((select count(*)::integer from public.writing_habits), 0,
  'denied: writing_habits_select_own: another member reads none');

/* ---------- 5. The week and the streak ---------- */

reset role;
insert into public.writing_days (user_id, day, words)
select '00000000-0000-4000-8000-000000000001', public.romania_today() - back, 300
from generate_series(0, 3) as back;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select string_agg(day ->> 'day', ',') from jsonb_array_elements(public.my_writing_days() -> 'week') as days (day)
           where (day ->> 'wrote')::boolean and (day ->> 'day')::date > public.romania_today() - 1),
  to_char(public.romania_today(), 'YYYY-MM-DD'), 'today, with words, is marked in the week');
select is(public.my_writing_days() -> 'streak', '{"days": 4, "is_running": true}'::jsonb,
  'four days with words ending today are a running 4-day streak');
-- The run ends: only three days a month back are left.
reset role;
delete from public.writing_days where user_id = '00000000-0000-4000-8000-000000000001';
insert into public.writing_days (user_id, day, words)
select '00000000-0000-4000-8000-000000000001', public.romania_today() - back, 300
from generate_series(30, 32) as back;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_writing_days() -> 'streak', '{"days": 3, "is_running": false}'::jsonb,
  'once the run ends the last run shows, never zero');

/* ---------- 6. No streak under 18 ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.refusal($$ select public.save_writing_habit(3::smallint, 15000, true) $$), '42501',
  'a member under 18 can''t ask for a streak');
select is(pg_temp.refusal($$ select public.save_writing_habit(3::smallint, 15000, false) $$), 'ok',
  'but keeps a target and a goal');
select is(public.my_writing_days() -> 'can_show_streak', 'false'::jsonb,
  'and Settings never offers them a streak');

/* ---------- 7. Staff switches ---------- */

-- The flag log lines so far, so the switch below adds exactly one.
reset role;
create temp table flag_lines_before as select pg_temp.audit_count('settings.flag') as lines;
grant select on flag_lines_before to authenticated;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.admin_set_writing_feature_shown('writing_milestones', false) $$), '42501',
  'a member can''t switch the milestones');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_writing_feature_shown('writing_milestones', false), false,
  'contest staff switch the milestones off');
select is(pg_temp.audit_count('settings.flag') - (select lines from flag_lines_before), 1,
  'and the switch is in the audit log');
select is(pg_temp.refusal($$ select public.admin_set_writing_feature_shown('adults_only', false) $$), '23514',
  'no other flag switches here');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_writing_days() -> 'milestones', 'null'::jsonb, 'a switched-off box answers null');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_writing_feature_shown('writing_milestones', true), true,
  'and switch them on again');

/* ---------- 8. Milestones ---------- */

reset role;
delete from public.writing_days where user_id = '00000000-0000-4000-8000-000000000001';
insert into public.writing_days (user_id, day, words)
values ('00000000-0000-4000-8000-000000000001', public.romania_today(), 5200);
-- Nine notes from someone else and one of the writer's own: not ten yet.
insert into public.comments (user_id, chapter_id, body)
select '00000000-0000-4000-8000-000000000007', chapters.id, 'Frumos.'
from public.chapters, generate_series(1, 9) where chapters.code = 'wd476001';
insert into public.comments (user_id, chapter_id, body)
select '00000000-0000-4000-8000-000000000001', chapters.id, 'Mulțumesc.' from public.chapters where chapters.code = 'wd476001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.milestones(),
  'first_5000=' || to_char(public.romania_today(), 'YYYY-MM-DD') || ',notes_10=next,contest_entry=next,goal=next',
  '5,200 words today mark the first 5,000; nine notes and the writer''s own don''t make ten');
reset role;
insert into public.comments (user_id, chapter_id, body)
select '00000000-0000-4000-8000-000000000007', chapters.id, 'Al zecelea.' from public.chapters where chapters.code = 'wd476001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.milestones(),
  'first_5000=' || to_char(public.romania_today(), 'YYYY-MM-DD') || ',notes_10=' || to_char(public.romania_today(), 'YYYY-MM-DD')
    || ',contest_entry=next,goal=next',
  'the tenth note from someone else on one chapter marks "10 notes on one chapter"');
select public.save_writing_habit(4::smallint, 5000, false);
select is(pg_temp.milestones(),
  'notes_10=' || to_char(public.romania_today(), 'YYYY-MM-DD') || ',contest_entry=next,goal=' || to_char(public.romania_today(), 'YYYY-MM-DD'),
  'with a 5,000-word goal "First 5,000 words" is left out and the goal is reached');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_writing_days() #>> '{month,words}', '0', 'another member''s month shows none of it');

/* ---------- 9. Download my data and account deletion ---------- */

-- The two rule lists are internal, so the test reads them as the database owner.
reset role;
select is((select is_included from public.data_export_tables() where table_name = 'writing_habits'), true,
  'the choices are in Download my data');
select is((select action from public.account_deletion_rules() where table_name = 'writing_habits'), 'delete',
  'and they go with the account');

select * from finish();
rollback;
