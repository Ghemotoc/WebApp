-- Database tests for quiet hours and reminders on the member's own clock (S1-E7-04).
-- What it proves:
-- - while the switch is off nothing is saved and every rule keeps Romanian time, whatever the
--   country or a zone saved before;
-- - a signed-in member saves their zone, a later one replaces it, and "UTC", unknown names, visitors
--   and staff accounts save nothing;
-- - only the member reads it (allowed), another member or a moderator can't (denied), a member can't
--   write the column directly, the two helper functions are closed, and no log table gets it;
-- - without a saved zone the country's main zone counts, then Romania's; every country has a zone
--   Postgres knows;
-- - under-18 emails, message emails, the daily email and class reminders follow that clock, an
--   adult's own hours too, summer time included;
-- - the zone is in the data copy and goes with the account.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03), kid_14_waiting (…04), teacher (…07),
-- moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(41);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The zone kept for a persona, read as the database owner.
create function pg_temp.kept_zone(person_id uuid) returns text language sql security definer as $$
  select time_zone from public.profiles where id = person_id;
$$;
-- Sets where a persona lives: the saved zone and the country.
create function pg_temp.lives(person_id uuid, zone text, country text) returns void language sql as $$
  update public.profiles set time_zone = zone, country_code = country where id = person_id;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;
create temporary table kept (name text primary key, value text) on commit drop;
grant all on kept to anon, authenticated;

update public.feature_flags set is_enabled = false where key in ('adults_only', 'member_time_zone');
update public.profiles set message_quiet_hours_on = null, message_quiet_from = null, message_quiet_until = null
where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');

/* ---------- 1. The switch is off ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.save_my_time_zone('Australia/Sydney'), false, 'switch off: nothing is saved');
select pg_temp.as_postgres();
select is(pg_temp.kept_zone('00000000-0000-4000-8000-000000000002'), null, 'and the profile holds no zone');
select pg_temp.lives('00000000-0000-4000-8000-000000000002', 'Australia/Sydney', 'AU');
select is(public.person_time_zone('00000000-0000-4000-8000-000000000002'), 'Europe/Bucharest',
  'switch off: Romanian time counts, whatever is saved');
select is(public.instant_email_send_time('00000000-0000-4000-8000-000000000002', '2026-12-10 13:00+00'),
  '2026-12-10 13:00+00'::timestamptz, 'switch off: 15:00 in Romania is not a quiet hour');

/* ---------- 2. Saving the zone ---------- */

update public.feature_flags set is_enabled = true where key = 'member_time_zone';
select pg_temp.lives('00000000-0000-4000-8000-000000000002', null, 'RO');
insert into public.reading_habits (user_id, time_zone)
values ('00000000-0000-4000-8000-000000000002', 'Europe/Bucharest')
on conflict (user_id) do update set time_zone = excluded.time_zone;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.save_my_time_zone('Europe/Stockholm'), true, 'a member''s zone is saved');
select is(public.save_my_time_zone('Europe/Stockholm'), false, 'the same zone again changes nothing');
select is(public.save_my_time_zone('Australia/Sydney'), true, 'a new zone replaces it');
select is(public.save_my_time_zone('UTC'), false, '"UTC" counts as unknown');
select is(public.save_my_time_zone('Etc/GMT+5'), false, 'and so does a zone without a place');
select is(public.save_my_time_zone('Mars/Olympus'), false, 'and a name nobody knows');
select is(public.save_my_time_zone(null), false, 'and no name at all');
select is((select time_zone from public.profiles where id = '00000000-0000-4000-8000-000000000002'),
  'Australia/Sydney', 'allowed: the member reads their own zone, the last good one');
select is((select time_zone from public.reading_habits where user_id = '00000000-0000-4000-8000-000000000002'),
  'Australia/Sydney', 'their reading days follow the same clock');

/* ---------- 3. Nobody else ---------- */

select throws_ok($$ update public.profiles set time_zone = 'Asia/Tokyo' where id = auth.uid() $$,
  '42501', null, 'denied: a member can''t write the column directly');
select throws_ok($$ select public.person_time_zone('00000000-0000-4000-8000-000000000002') $$,
  '42501', null, 'denied: the clock of a member can''t be asked for');
select throws_ok($$ select public.main_time_zone_of_country('RO') $$, '42501', null, 'denied: the country list is internal');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*) from public.profiles where time_zone is not null), 0::bigint,
  'denied: another member reads no zone');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*) from public.profiles where time_zone is not null), 0::bigint,
  'denied: a moderator reads no zone either');
select pg_temp.as_postgres();
set local role anon;
select throws_ok($$ select public.save_my_time_zone('Europe/Stockholm') $$, '42501', null,
  'denied: a visitor saves nothing');
reset role;
update public.profiles set is_staff_account = true where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.save_my_time_zone('Europe/Stockholm'), false, 'a staff account''s zone is never kept');
select pg_temp.as_postgres();
update public.profiles set is_staff_account = false where id = '00000000-0000-4000-8000-000000000001';
select is((select count(*) from public.audit_log where audit_log::text like '%Australia/Sydney%'), 0::bigint,
  'saving a zone writes nothing in the staff log');
-- A new function that touches the zone needs a look at Vera's conditions first, then a place here.
select is((select string_agg(pg_proc.proname, ', ' order by pg_proc.proname) from pg_catalog.pg_proc
           where pg_proc.pronamespace = 'public'::regnamespace
             and pg_proc.prosrc ~ '(profiles\.time_zone|person_time_zone|main_time_zone_of_country)'),
  'instant_email_send_time, message_email_send_time, person_time_zone, save_my_time_zone, send_assignment_reminders',
  'only quiet hours and reminders use the zone');

/* ---------- 4. Without a saved zone ---------- */

select pg_temp.lives('00000000-0000-4000-8000-000000000002', null, 'BR');
select is(public.person_time_zone('00000000-0000-4000-8000-000000000002'), 'America/Sao_Paulo',
  'no zone yet: the main zone of the country counts');
select pg_temp.lives('00000000-0000-4000-8000-000000000002', null, null);
select is(public.person_time_zone('00000000-0000-4000-8000-000000000002'), 'Europe/Bucharest',
  'no zone and no country: Romanian time');
select is((select string_agg(countries.code, ', ')
           from (select chr(first) || chr(second) as code
                 from generate_series(65, 90) as first, generate_series(65, 90) as second) as countries
           where public.main_time_zone_of_country(countries.code) is not null
             and not public.is_known_time_zone(public.main_time_zone_of_country(countries.code))),
  null, 'every country''s zone is one Postgres knows');
select is((select count(*) from (select chr(first) || chr(second) as code
                 from generate_series(65, 90) as first, generate_series(65, 90) as second) as countries
           where public.main_time_zone_of_country(countries.code) is not null) >= 245, true,
  'and the list holds the countries of the world');

/* ---------- 5. Emails under 18 and at 18 or over ---------- */

select pg_temp.lives('00000000-0000-4000-8000-000000000002', 'Australia/Sydney', 'AU');
select is(public.instant_email_send_time('00000000-0000-4000-8000-000000000002', '2026-12-10 13:00+00'),
  '2026-12-10 20:00+00'::timestamptz, 'Sydney, midnight: the email waits for 07:00 there');
select is(public.instant_email_send_time('00000000-0000-4000-8000-000000000002', '2026-12-10 22:00+00'),
  '2026-12-10 22:00+00'::timestamptz, 'Sydney, 09:00: it goes at once, though Romania sleeps');
select is(public.message_email_send_time('00000000-0000-4000-8000-000000000002', '2026-12-10 13:00+00'),
  '2026-12-10 20:00+00'::timestamptz, 'a message email waits for the same morning');
select pg_temp.lives('00000000-0000-4000-8000-000000000002', 'America/New_York', 'US');
select is(public.instant_email_send_time('00000000-0000-4000-8000-000000000002', '2026-12-10 06:00+00'),
  '2026-12-10 12:00+00'::timestamptz, 'New York, 01:00 in winter: it waits for 07:00, 12:00 UTC');
select is(public.instant_email_send_time('00000000-0000-4000-8000-000000000002', '2026-07-10 06:00+00'),
  '2026-07-10 11:00+00'::timestamptz, 'and in summer time for 11:00 UTC');
select pg_temp.lives('00000000-0000-4000-8000-000000000001', 'Asia/Tokyo', 'JP');
select is(public.message_email_send_time('00000000-0000-4000-8000-000000000001', '2026-12-10 16:00+00'),
  '2026-12-10 16:05+00'::timestamptz, 'an adult without quiet hours gets it after 5 minutes');
update public.profiles set message_quiet_hours_on = true, message_quiet_from = '23:00', message_quiet_until = '08:00'
where id = '00000000-0000-4000-8000-000000000001';
select is(public.message_email_send_time('00000000-0000-4000-8000-000000000001', '2026-12-10 16:00+00'),
  '2026-12-10 23:00+00'::timestamptz, 'an adult''s own quiet hours are Tokyo''s, 23:00 to 08:00');

/* ---------- 6. The daily email ---------- */

delete from public.email_outbox;
delete from public.notifications where user_id = '00000000-0000-4000-8000-000000000002';
delete from public.notification_email_settings where user_id = '00000000-0000-4000-8000-000000000002';
insert into public.notifications (user_id, kind, actor_user_ids, actor_count)
values ('00000000-0000-4000-8000-000000000002', 'comment_reply', array['00000000-0000-4000-8000-000000000001'::uuid], 1);
select public.queue_daily_digests();
select is((select send_after from public.email_outbox
           where user_id = '00000000-0000-4000-8000-000000000002' and delivery = 'daily'),
  public.instant_email_send_time('00000000-0000-4000-8000-000000000002', now()),
  'the daily email to a 17-year-old waits for the end of their quiet hours');

/* ---------- 7. Class reminders, student by student ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.create_class_space('Clasa a IX-a', 'Atelier.');
insert into kept select 'thread', public.start_forum_thread('space-clasa-a-ix-a', 'Tema', 'Un poem.') ->> 'thread_number';
insert into kept select 'code', public.make_class_invite('clasa-a-ix-a', 30, 10) ->> 'code';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select public.join_class_space((select value from kept where name = 'code'));
select pg_temp.sign_in('00000000-0000-4000-8000-000000000004');
select public.join_class_space((select value from kept where name = 'code'));
select pg_temp.as_postgres();
select pg_temp.lives('00000000-0000-4000-8000-000000000003', 'Europe/Bucharest', 'RO');
select pg_temp.lives('00000000-0000-4000-8000-000000000004', 'Australia/Sydney', 'AU');
-- Due the day after tomorrow at 10:00 UTC, so both runs below fall in the 24 hours before.
update public.forum_threads set due_at = ((current_date + 2) + time '10:00') at time zone 'UTC'
where thread_number = (select value from kept where name = 'thread')::integer;
-- 13:00 UTC: the afternoon in Romania, the night in Sydney.
select is(public.send_assignment_reminders(((current_date + 1) + time '13:00') at time zone 'UTC'), 1,
  'in the Romanian afternoon only one student is reminded');
select is((select string_agg(right(user_id::text, 2), ',') from public.assignment_reminders
           where thread_id = (select id from public.forum_threads where thread_number = (select value from kept where name = 'thread')::integer)),
  '03', 'the one in Romania');
-- 22:30 UTC: the night in Romania, the morning in Sydney.
select is(public.send_assignment_reminders(((current_date + 1) + time '22:30') at time zone 'UTC'), 1,
  'the student in Sydney is reminded in their own morning');
select is(public.send_assignment_reminders(((current_date + 2) + time '08:00') at time zone 'UTC'), 0,
  'and nobody twice');

/* ---------- 8. The data copy and the end of the account ---------- */

select is(public.export_row_for_owner((select to_jsonb(profiles) from public.profiles
    where id = '00000000-0000-4000-8000-000000000002')) ->> 'time_zone',
  'America/New_York', 'the data copy holds the zone');
select public.erase_closed_account('00000000-0000-4000-8000-000000000002');
select is(pg_temp.kept_zone('00000000-0000-4000-8000-000000000002'), null, 'closing the account empties it');
select throws_ok($$ update public.profiles set time_zone = 'not a zone; at all' where id = '00000000-0000-4000-8000-000000000001' $$,
  '23514', null, 'the column takes only the shape of a zone''s name');

select * from finish();
rollback;
