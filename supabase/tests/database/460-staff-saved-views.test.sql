-- Database tests for saved list views (story S1-E11-54).
-- What it proves:
-- - staff_preferences.saved_views starts empty and can't be left empty;
-- - the shape check takes {list: [{id, name, filters}]} and refuses an unknown list, an empty
--   name, a filter that isn't text and more than 20 views;
-- - allowed: a moderator saves their own view and reads it back (the S1-E11-42 policies);
-- - denied: another staff member neither sees nor changes it, and a member can't start a row.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- Persona IDs (supabase/README.md).
create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000009'::uuid as admin,
  '00000000-0000-4000-8000-000000000010'::uuid as moderator;
grant select on ids to authenticated;

-- A sign-in as Supabase's tokens carry it.
create function pg_temp.sign_in_as(user_id uuid) returns void
language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- One valid view, used below.
create temp table sample as select
  '{"queue": [{"id": "v-1", "name": "Urgent pictures", "filters": {"tier": "urgent", "source": "picture_check"}}]}'::jsonb as views;
grant select on sample to authenticated;

/* ---------- 1. The column and its shape ---------- */

select col_not_null('public', 'staff_preferences', 'saved_views',
  'saved_views can never be empty');
-- col_default_is would read the expected value as JSON, so compare the stored expression instead.
select is(
  (select column_default from information_schema.columns
    where table_schema = 'public' and table_name = 'staff_preferences'
      and column_name = 'saved_views'),
  '''{}''::jsonb',
  'nobody has a saved view until they save one');
select ok(public.saved_views_are_valid((select views from sample)),
  'a named view of the queue with its filters passes');
select ok(not public.saved_views_are_valid(
    '{"recipes": [{"id": "v-1", "name": "x", "filters": {}}]}'::jsonb),
  'an unknown list is refused');
select ok(not public.saved_views_are_valid(
    '{"queue": [{"id": "v-1", "name": "", "filters": {}}]}'::jsonb),
  'a view with no name is refused');
select ok(not public.saved_views_are_valid(
    '{"queue": [{"id": "v-1", "name": "x", "filters": {"tier": 3}}]}'::jsonb),
  'a filter that isn''t text is refused');
select ok(not public.saved_views_are_valid(jsonb_build_object('queue',
    (select jsonb_agg(jsonb_build_object('id', 'v-' || n, 'name', 'x', 'filters', '{}'::jsonb))
      from generate_series(1, 21) as n))),
  'more than 20 views on one list is refused');

set local role authenticated;

/* ---------- 2. Allowed: one's own views ---------- */

select pg_temp.sign_in_as((select moderator from ids));
select lives_ok(
  $$ insert into public.staff_preferences (user_id, saved_views)
     values ((select moderator from ids), (select views from sample))
     on conflict (user_id) do update set saved_views = excluded.saved_views $$,
  'allowed: a moderator saves a view of the queue');
select is(
  (select saved_views from public.staff_preferences where user_id = (select moderator from ids)),
  (select views from sample),
  'allowed: the moderator reads their own view back');

/* ---------- 3. Denied: someone else's views ---------- */

select pg_temp.sign_in_as((select admin from ids));
select is(
  (select count(*)::int from public.staff_preferences where user_id = (select moderator from ids)),
  0,
  'denied: an admin sees nothing of the moderator''s views');
update public.staff_preferences set saved_views = '{}'::jsonb
  where user_id = (select moderator from ids);
select pg_temp.sign_in_as((select moderator from ids));
select is(
  (select saved_views from public.staff_preferences where user_id = (select moderator from ids)),
  (select views from sample),
  'denied: the admin''s change reached no row, so the view is still there');

select pg_temp.sign_in_as((select adult_writer from ids));
select throws_ok(
  $$ insert into public.staff_preferences (user_id, saved_views)
     values ((select adult_writer from ids), '{}'::jsonb) $$,
  '42501', null,
  'denied: a member can''t start a staff preferences row');

select * from finish();
rollback;
