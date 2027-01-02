-- Database tests for phone notifications, database part (story S1-E16-42a; Vera's and Nora's
-- rules of 1 Jan 2027).
-- What it proves:
-- - while phone_notifications is off, no address is stored and nothing is queued;
-- - the app saves, moves and forgets a phone; nobody but the server reads the three tables
--   (allowed and denied for every policy);
-- - only new chapters and finished stories are queued, and everything is checked again when it is
--   sent: Adult stories, blocks, unfollow, hidden country, read, sign-out, ban, closed account;
-- - a member under 18 gets nothing in the quiet hours and one message in the morning;
-- - the sender's key, its totals, dead addresses and the 90-day cleaning.
-- Test data: seeded personas following adult_writer (…01); rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(40);

create function pg_temp.persona(persona_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-' || lpad(persona_number::text, 12, '0'))::uuid;
$$;
-- Signs in as a persona; session_id is that persona's sign-in on the phone.
create function pg_temp.sign_in(persona_number integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', jsonb_build_object(
           'sub', pg_temp.persona(persona_number), 'role', 'authenticated',
           'session_id', ('00000000-0000-4000-a000-' || lpad(persona_number::text, 12, '0')))::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlstate;
end;
$$;

-- The local worker key, from the Vault as seeded.
create temporary table worker (worker_key text) on commit drop;
insert into worker select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key';
grant select on worker to anon, authenticated;

-- Under-18s are members here (the seed keeps the adults-only switch of the invited test on).
update public.feature_flags set is_enabled = false where key = 'adults_only';

-- The seed story with one published chapter of its own.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
  published_title, published_body, first_published_at, last_published_at)
values ('00000000-0000-4000-9000-000000000001', pg_temp.persona(1), 'phone767', 90, 'Vânt', 'Bate vântul.',
  'published', 'Vânt', 'Bate vântul.', now(), now());
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000001';
create temporary table target (story_id uuid, chapter_id uuid) on commit drop;
insert into target
select story_id, id from public.chapters where code = 'phone767';
grant select on target to anon, authenticated;

-- One sign-in for each persona used, and everyone follows adult_writer.
insert into auth.sessions (id, user_id, created_at, updated_at)
select ('00000000-0000-4000-a000-' || lpad(number::text, 12, '0'))::uuid, pg_temp.persona(number), now(), now()
from unnest(array[2, 3, 7, 16]) as personas(number);
insert into public.follows_users (user_id, followed_user_id)
select pg_temp.persona(number), pg_temp.persona(1) from unnest(array[2, 3, 7, 16]) as personas(number)
on conflict do nothing;
update public.profiles set consent_grace_until = now() + interval '30 days'
where id in (pg_temp.persona(2), pg_temp.persona(3), pg_temp.persona(16));

-- A new-chapter notification for a persona, as the job that publishes writes it.
create function pg_temp.notify_chapter(persona_number integer) returns void language sql security definer as $$
  insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id)
  select pg_temp.persona(persona_number), 'new_chapter', array[pg_temp.persona(1)], 1, story_id, chapter_id
  from target;
$$;
create function pg_temp.queued(persona_number integer) returns integer language sql security definer as $$
  select count(*)::integer from public.push_outbox where user_id = pg_temp.persona(persona_number);
$$;
create function pg_temp.phones(persona_number integer) returns integer language sql security definer as $$
  select count(*)::integer from public.phone_addresses where user_id = pg_temp.persona(persona_number);
$$;
-- The sender's claim as the anon role, and the message for one persona's phone.
create temporary table claimed (messages jsonb) on commit drop;
grant all on claimed to anon, authenticated;
create function pg_temp.claim() returns integer language plpgsql as $$
declare
  result jsonb;
begin
  perform pg_temp.sign_out();
  result := public.push_worker_claim((select worker_key from worker));
  perform pg_temp.as_postgres();
  delete from claimed;
  insert into claimed values (result);
  return jsonb_array_length(result);
end;
$$;
create function pg_temp.message_for(phone_address text) returns jsonb language sql as $$
  select message from claimed, jsonb_array_elements(claimed.messages) as message
  where exists (select 1 from jsonb_array_elements(message -> 'phones') as phone
                where phone ->> 'address' = phone_address);
$$;
create function pg_temp.reset_outbox() returns void language sql security definer as $$
  delete from public.push_outbox;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Switched off ---------- */

select pg_temp.sign_in(7);
select is(public.save_phone_address('teacher-phone-address-0001', 'ios'), false,
  'switched off, nothing is stored');
select is(pg_temp.phones(7), 0, 'no address while phone_notifications is off');

select pg_temp.as_postgres();
update public.feature_flags set is_enabled = true where key = 'phone_notifications';

/* ---------- The app saves and forgets a phone ---------- */

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.save_phone_address('teacher-phone-address-0001', 'ios') $$),
  '42501', 'a visitor can''t save a phone');

select pg_temp.sign_in(7);
select is(public.save_phone_address('teacher-phone-address-0001', 'ios'), true, 'a member saves their phone');
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select is(pg_temp.phones(7), 1, 'opening the app again keeps one row');

select pg_temp.sign_in(16);
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select is(pg_temp.phones(7), 0, 'another account signing in on that phone takes the address from the first');

select pg_temp.sign_in(7);
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select is(public.delete_phone_address(), true, 'null forgets the phone of this sign-in');
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select pg_temp.sign_in(2);
select public.save_phone_address('teen-phone-address-00001', 'android');
select pg_temp.sign_in(3);
select public.save_phone_address('kid-phone-address-000001', 'android');

/* ---------- Who reads the tables ---------- */

select pg_temp.sign_in(7);
select is(pg_temp.refusal($$ select * from public.phone_addresses $$), '42501',
  'denied: phone_addresses_server_only: a member can''t read phone addresses, not even their own');
select is(pg_temp.refusal($$ select * from public.push_outbox $$), '42501',
  'denied: push_outbox_server_only: a member can''t read what waits to be sent');
select is(pg_temp.refusal($$ select * from public.push_daily_counts $$), '42501',
  'denied: push_daily_counts_server_only: a member can''t read the totals');
select pg_temp.as_postgres();
set local role service_role;
select is((select count(*) from public.phone_addresses), 3::bigint,
  'allowed: phone_addresses_server_only: the server reads the phone addresses');
select lives_ok($$ select * from public.push_outbox $$,
  'allowed: push_outbox_server_only: the server reads the outbox');
select lives_ok($$ select * from public.push_daily_counts $$,
  'allowed: push_daily_counts_server_only: the server reads the totals');
reset role;

/* ---------- What is queued and sent ---------- */

select pg_temp.as_postgres();
insert into public.notifications (user_id, kind, actor_user_ids, actor_count)
values (pg_temp.persona(7), 'new_follower', array[pg_temp.persona(2)], 1);
select is(pg_temp.queued(7), 0, 'only new chapters and finished stories go to the phone');

select pg_temp.notify_chapter(7);
select is(pg_temp.queued(7), 1, 'a new chapter waits for the sender');
select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.push_worker_claim('wrong-key') $$), '42501',
  'only the sender with the key may ask');
select pg_temp.as_postgres();
select pg_temp.claim();
select is(pg_temp.message_for('teacher-phone-address-0001') ->> 'kind', 'new_chapter',
  'the sender gets the message for the adult''s phone');
select is(pg_temp.message_for('teacher-phone-address-0001') ->> 'writer_name',
  (select coalesce(nullif(btrim(pen_name), ''), handle) from public.profiles where id = pg_temp.persona(1)),
  'it names the writer by pen name or username, and nothing else');

-- Sent rows go; only a total is left.
select pg_temp.sign_out();
select public.push_worker_finish((select worker_key from worker),
  (select array_agg(value::uuid) from claimed, jsonb_array_elements_text(claimed.messages -> 0 -> 'outbox_ids')),
  '{}', '{}');
select pg_temp.as_postgres();
select is(pg_temp.queued(7), 0, 'a sent row is deleted, so no list of who got what stays');
select is((select sent_count from public.push_daily_counts), 1, 'one sent is counted');

-- An Adult story: nothing, to a child or to an adult (Nora's and Vera's rule).
update public.stories set rating = '18_plus' where id = (select story_id from target);
select pg_temp.reset_outbox();
select pg_temp.notify_chapter(3);
select pg_temp.notify_chapter(7);
select is(pg_temp.claim(), 0, 'a 14-year-old and an adult get nothing for an 18+ story');
update public.stories set rating = 'all_ages' where id = (select story_id from target);

-- Quiet hours for a member under 18: nothing now, one message later.
select pg_temp.reset_outbox();
update public.profiles
set message_quiet_from = ((now() at time zone public.person_time_zone(id))::time - interval '1 hour'),
    message_quiet_until = ((now() at time zone public.person_time_zone(id))::time + interval '1 hour')
where id = pg_temp.persona(2);
select pg_temp.notify_chapter(2);
select pg_temp.notify_chapter(2);
select is(pg_temp.claim(), 0, 'a 17-year-old gets nothing in the quiet hours');
-- Later: quiet hours that don't cover this moment, whatever time the test runs.
update public.profiles
set message_quiet_from = ((now() at time zone public.person_time_zone(id))::time + interval '2 hours'),
    message_quiet_until = ((now() at time zone public.person_time_zone(id))::time + interval '3 hours')
where id = pg_temp.persona(2);
update public.push_outbox set send_after = now() - interval '1 minute';
select pg_temp.claim();
select is(pg_temp.message_for('teen-phone-address-00001') ->> 'kind', 'several',
  'several chapters that waited come as one message');

-- Each of these is checked again when it is sent.
select pg_temp.reset_outbox();
select pg_temp.notify_chapter(7);
delete from public.follows_users where user_id = pg_temp.persona(7);
select is(pg_temp.claim(), 0, 'nothing goes out once the member no longer follows');
insert into public.follows_users (user_id, followed_user_id) values (pg_temp.persona(7), pg_temp.persona(1));

select pg_temp.notify_chapter(7);
insert into public.blocks (user_id, blocked_user_id) values (pg_temp.persona(1), pg_temp.persona(7));
select is(pg_temp.claim(), 0, 'nothing goes out once one blocked the other');
delete from public.blocks where user_id = pg_temp.persona(1) and blocked_user_id = pg_temp.persona(7);

select pg_temp.notify_chapter(7);
update public.stories set hidden_in_countries = array[
  (select country_code from public.profiles where id = pg_temp.persona(7))] where id = (select story_id from target);
select is(pg_temp.claim(), 0, 'nothing goes out for a story closed in the member''s country');
update public.stories set hidden_in_countries = '{}' where id = (select story_id from target);

select pg_temp.notify_chapter(7);
update public.notifications set read_at = now() where user_id = pg_temp.persona(7);
select is(pg_temp.claim(), 0, 'a notification already read isn''t pushed');

-- Signed out on the phone: nothing, and the phone is forgotten.
select pg_temp.notify_chapter(7);
delete from auth.sessions where user_id = pg_temp.persona(7);
select is(pg_temp.claim(), 0, 'nothing goes to a phone that is signed out');
select is(pg_temp.phones(7), 0, 'and its address is forgotten');

/* ---------- Deleting ---------- */

-- Apple 410 or Google UNREGISTERED: the row goes after that one try.
create temporary table dead (id uuid) on commit drop;
insert into dead select id from public.phone_addresses where user_id = pg_temp.persona(3);
grant select on dead to anon;
select pg_temp.sign_out();
select public.push_worker_finish((select worker_key from worker), '{}', '{}', array(select id from dead));
select pg_temp.as_postgres();
select is(pg_temp.phones(3), 0, 'a dead address is forgotten after one try');

update public.phone_addresses set last_opened_at = now() - interval '91 days' where user_id = pg_temp.persona(2);
select public.purge_phone_notifications();
select is(pg_temp.phones(2), 0, 'an app not opened for 90 days is forgotten');

select pg_temp.sign_in(16);
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select pg_temp.as_postgres();
insert into public.sanctions (user_id, kind, applied_by_user_id, note)
values (pg_temp.persona(16), 'ban', pg_temp.persona(9), 'test ban');
select is(pg_temp.phones(16), 0, 'a ban forgets the phones');

insert into auth.sessions (id, user_id, created_at, updated_at)
values ('00000000-0000-4000-a000-000000000007', pg_temp.persona(7), now(), now());
select pg_temp.sign_in(7);
select public.save_phone_address('teacher-phone-address-0001', 'ios');
select pg_temp.as_postgres();
update public.profiles set deleted_at = now() where id = pg_temp.persona(7);
select is(pg_temp.phones(7), 0, 'a closed account keeps no phone');

-- A message whose only phone turned out to be gone is counted as failed and not kept.
insert into auth.sessions (id, user_id, created_at, updated_at)
values ('00000000-0000-4000-a000-000000000007', pg_temp.persona(7), now(), now()) on conflict do nothing;
update public.profiles set deleted_at = null where id = pg_temp.persona(7);
select pg_temp.sign_in(7);
select public.save_phone_address('teacher-phone-address-0002', 'ios');
select pg_temp.as_postgres();
select pg_temp.reset_outbox();
select pg_temp.notify_chapter(7);
select pg_temp.claim();
create temporary table gone (id uuid, outbox_ids uuid[]) on commit drop;
insert into gone select (select id from public.phone_addresses where user_id = pg_temp.persona(7)),
  (select array_agg(value::uuid) from claimed, jsonb_array_elements_text(claimed.messages -> 0 -> 'outbox_ids'));
grant select on gone to anon;
select pg_temp.sign_out();
select public.push_worker_finish((select worker_key from worker), '{}', (select outbox_ids from gone),
  array(select id from gone));
select pg_temp.as_postgres();
select is(pg_temp.queued(7), 0, 'with no phone left, nothing waits');
select is((select failed_count from public.push_daily_counts), 1, 'and it is counted as failed');

-- Nora, 2 Jan 2027: a 14-year-old and a 16+ story, a chapter staff hid while it waited, and the
-- night of a member under 18 who saved no quiet hours.
insert into auth.sessions (id, user_id, created_at, updated_at)
values ('00000000-0000-4000-a000-000000000003', pg_temp.persona(3), now(), now()) on conflict do nothing;
select pg_temp.sign_in(3);
select public.save_phone_address('kid-phone-address-000002', 'android');
select pg_temp.as_postgres();
update public.profiles set message_quiet_from = null, message_quiet_until = null where id = pg_temp.persona(3);
select is(public.instant_email_send_time(pg_temp.persona(3), timestamp '2027-03-01 23:00' at time zone
    public.person_time_zone(pg_temp.persona(3))),
  timestamp '2027-03-02 07:00' at time zone public.person_time_zone(pg_temp.persona(3)),
  'a member under 18 with no saved hours gets nothing at 23:00, and it goes at 07:00');
select ok(public.phone_message_expires_at(pg_temp.persona(3)) <= now() + interval '4 hours',
  'a message has an end time');

select pg_temp.reset_outbox();
update public.stories set rating = '16_plus' where id = (select story_id from target);
select pg_temp.notify_chapter(3);
update public.push_outbox set send_after = now() - interval '1 minute';
update public.profiles
set message_quiet_from = ((now() at time zone public.person_time_zone(id))::time + interval '6 hours'),
    message_quiet_until = ((now() at time zone public.person_time_zone(id))::time + interval '7 hours')
where id = pg_temp.persona(3);
select is(pg_temp.claim(), 0, 'a 14-year-old gets nothing for a 16+ story');
select is(pg_temp.queued(3), 0, 'and the row is dropped');
update public.stories set rating = 'all_ages' where id = (select story_id from target);

select pg_temp.notify_chapter(3);
update public.push_outbox set send_after = now() - interval '1 minute';
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
select pg_temp.persona(1), 'chapter', chapter_id, 'hidden', pg_temp.persona(9), 'test' from target;
select is(pg_temp.claim(), 0, 'a chapter that staff hid while it waited is not sent');

select * from finish();

rollback;
