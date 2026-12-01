-- Database tests for the Library's Reading days chart (bundle READSET-2, board C01-Library).
-- What it proves:
-- - my_reading_habit() returns the last seven days, oldest first and today last, a day with no
--   reading as 0 and a day with reading as its minutes;
-- - it is still the caller's own: a visitor who isn't logged in is refused, and another reader's
--   minutes never show in the chart.
-- Personas: adult_writer (…01), teen_17 (…02). Rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Both readers have the streak on, on UTC; the writer read 12 minutes yesterday and the teen
-- 30 minutes the same day.
delete from public.reading_minutes where user_id in
  ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
delete from public.reading_habits where user_id in
  ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
insert into public.reading_habits (user_id, time_zone)
values ('00000000-0000-4000-8000-000000000001', 'UTC'), ('00000000-0000-4000-8000-000000000002', 'UTC');
insert into public.reading_minutes (user_id, read_on, minutes)
values ('00000000-0000-4000-8000-000000000001', (now() at time zone 'UTC')::date - 1, 12),
       ('00000000-0000-4000-8000-000000000002', (now() at time zone 'UTC')::date - 1, 30);

/* ---------- Allowed: the reader's own seven days ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(jsonb_array_length(public.my_reading_habit() -> 'lastSevenDays'), 7,
  'the chart has the last seven days');
select is(public.my_reading_habit() -> 'lastSevenDays' -> 6 ->> 'day',
  to_char((now() at time zone 'UTC')::date, 'YYYY-MM-DD'), 'today comes last');
select is((public.my_reading_habit() -> 'lastSevenDays' -> 5 ->> 'minutes')::integer, 12,
  'yesterday shows the minutes read');
select is((public.my_reading_habit() -> 'lastSevenDays' -> 0 ->> 'minutes')::integer, 0,
  'a day with no reading shows 0');

/* ---------- Denied: nobody else's minutes ---------- */

select ok(not (public.my_reading_habit() -> 'lastSevenDays') @> '[{"minutes": 30}]'::jsonb,
  'another reader''s minutes never show in the chart');
select set_config('role', 'anon', true);
select set_config('request.jwt.claims', '', true);
select throws_ok($$ select public.my_reading_habit() $$, '42501', null,
  'a visitor who isn''t logged in has no chart');

select * from finish();
rollback;
