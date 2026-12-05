-- Database tests for the reading goal (boards A01, C01 and C08; engagement idea 4, approved by
-- Robert on 4 Dec 2026: opt-in and private).
-- What it proves:
-- - my_reading_goal() and save_reading_goal() refuse a signed-out caller, and a staff account
--   can't set one (staff are view-only on the main site);
-- - a member starts with no goal (it is opt-in) and with the switch on;
-- - save_reading_goal() keeps how many and which story form, refuses a number outside 1 to 50
--   and a form that doesn't exist, and with no number removes the goal;
-- - only stories on the Finished shelf since the month began count, and only of the goal's form;
-- - reading_goals_select_own: the reader reads their own row, another member reads none, and
--   nobody writes the table directly;
-- - only contest staff switch the reading goal, the switch is logged, and members see it off;
-- - the new table is in Download my data and goes with the account.
-- Personas: adult_writer (…01), teacher (…07), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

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
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Three stories the teacher (…07) will have finished: two of the first story's form and, when
-- the seed has one, one of another form. The test reads the forms instead of guessing them.
create temp table picked as
  with first_story as (
    select stories.id, stories.category_id from public.stories
    where stories.deleted_at is null order by stories.id limit 1)
  select stories.id as story_id, categories.slug as form, 1 as place
  from first_story join public.stories on stories.id = first_story.id
  join public.categories on categories.id = stories.category_id
  union all
  select * from (
    select stories.id, categories.slug, 2 from public.stories
    join public.categories on categories.id = stories.category_id
    where stories.deleted_at is null
      and stories.category_id = (select category_id from first_story)
      and stories.id <> (select id from first_story)
    order by stories.id limit 1) as same_form
  union all
  select * from (
    select stories.id, categories.slug, 3 from public.stories
    join public.categories on categories.id = stories.category_id
    where stories.deleted_at is null and stories.category_id <> (select category_id from first_story)
    order by stories.id limit 1) as other_form;
grant select on picked to authenticated;

delete from public.reading_goals;
delete from public.library_entries where user_id = '00000000-0000-4000-8000-000000000007';

/* ---------- 1. Signed out, staff, and the first look ---------- */

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.my_reading_goal() $$), '42501',
  'a visitor who isn''t logged in gets no reading goal');
select is(pg_temp.refusal($$ select public.save_reading_goal(5::smallint, null) $$), '42501',
  'and can''t set one');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.refusal($$ select public.save_reading_goal(5::smallint, null) $$), '42501',
  'a staff account can''t set a reading goal');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_reading_goal() -> 'goal', 'null'::jsonb, 'a member starts with no goal: it is opt-in');
select is(public.my_reading_goal() -> 'is_shown', 'true'::jsonb, 'and the switch starts on');
select is((public.my_reading_goal() ->> 'finished_this_month')::integer, 0, 'with nothing finished yet');

/* ---------- 2. Saving ---------- */

select public.save_reading_goal(5::smallint, null);
select is(public.my_reading_goal() -> 'goal',
  '{"stories_per_month": 5, "category_slug": null}'::jsonb, 'the goal keeps how many, any story');
select is(pg_temp.refusal($$ select public.save_reading_goal(0::smallint, null) $$), '23514',
  'no goal of nothing');
select is(pg_temp.refusal($$ select public.save_reading_goal(51::smallint, null) $$), '23514',
  'and none past 50 a month');
select is(pg_temp.refusal($$ select public.save_reading_goal(3::smallint, 'cookbooks') $$), '23514',
  'a form must be one of the story forms');

/* ---------- 3. What counts ---------- */

reset role;
-- Finished this month: every picked story. One more on Reading doesn't count, and one finished
-- last month doesn't either (its row is older than the month and unchanged since).
insert into public.library_entries (user_id, story_id, shelf)
select '00000000-0000-4000-8000-000000000007', story_id, 'finished' from picked;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((public.my_reading_goal() ->> 'finished_this_month')::integer, (select count(*)::integer from picked),
  'each story moved to Finished this month counts once');
reset role;
-- The updated_at trigger would stamp now() over the old date, so it rests for this one update.
alter table public.library_entries disable trigger library_entries_set_updated_at;
update public.library_entries set updated_at = date_trunc('month', now()) - interval '2 days'
where user_id = '00000000-0000-4000-8000-000000000007'
  and story_id = (select story_id from picked where place = 1);
alter table public.library_entries enable trigger library_entries_set_updated_at;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is((public.my_reading_goal() ->> 'finished_this_month')::integer, (select count(*)::integer - 1 from picked),
  'a story finished last month doesn''t count this month');
select public.save_reading_goal(4::smallint, (select form from picked where place = 1));
select is((public.my_reading_goal() ->> 'finished_this_month')::integer,
  (select count(*)::integer from picked where form = (select form from picked where place = 1) and place <> 1),
  'with a form, only stories of that form count');

/* ---------- 4. Who reads and writes the table ---------- */

select is((select count(*)::integer from public.reading_goals), 1, 'allowed: reading_goals_select_own: the reader reads their own goal');
select is(pg_temp.refusal($$ insert into public.reading_goals (user_id, stories_per_month)
  values ('00000000-0000-4000-8000-000000000007', 9) $$), '42501',
  'nobody writes the table directly');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.reading_goals), 0, 'denied: reading_goals_select_own: another member reads none of it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.save_reading_goal(null, null);
select is(public.my_reading_goal() -> 'goal', 'null'::jsonb, 'no number removes the goal');

/* ---------- 5. The staff switch ---------- */

reset role;
create temp table flag_lines_before as select pg_temp.audit_count('settings.flag') as lines;
grant select on flag_lines_before to authenticated;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.refusal($$ select public.admin_set_writing_feature_shown('reading_goal', false) $$), '42501',
  'a member can''t switch the reading goal');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_writing_feature_shown('reading_goal', false), false,
  'contest staff switch the reading goal off');
select is(pg_temp.audit_count('settings.flag') - (select lines from flag_lines_before), 1,
  'and the switch is in the audit log');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.my_reading_goal() -> 'is_shown', 'false'::jsonb, 'members then see it switched off');

/* ---------- 6. Download my data and account deletion ---------- */

-- The two rule lists are internal, so the test reads them as the database owner.
reset role;
select is((select is_included from public.data_export_tables() where table_name = 'reading_goals')
            and (select action from public.account_deletion_rules() where table_name = 'reading_goals') = 'delete',
  true, 'the goal is in Download my data and goes with the account');

select * from finish();
rollback;
