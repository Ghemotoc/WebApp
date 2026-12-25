-- Database tests for the list of data copies that wait for a staff check (S1-E13-13; Oscar, BUILD ORDER,
-- and Vera, PRIVACY, 23 Dec 2026; GDPR art. 12(3)).
-- What it proves:
-- - with the switch off, or when a copy leaves by itself, nothing is in the list;
-- - a copy held back by a case about a child is in it for safeguarding staff only, due one month after
--   the ban, and other staff learn nothing;
-- - an address that was never confirmed is in it once the person asks, due when the request is due;
-- - an account that was closing, and the end of the twelve months, count too, and the earliest day wins;
-- - the row goes when the check is done, and comes back when a later case closes a link nobody opened;
-- - a lifted ban, a deleted account and a request that wasn't theirs are never in it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

-- The switch is on since S1-E14-12; this test begins with it off, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';
-- The day the switch first went on goes too: a database built before midnight and tested after it kept yesterday.
delete from public.settings where key = 'banned_account_rights_since';

-- A fresh password sign-in, as Supabase's tokens carry it in "amr": staff changes need one.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
-- The SQLSTATE and the hint a statement raises, as "42501:hint", or null.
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
-- The day one month after a moment, in Romanian time.
create function pg_temp.month_after(moment timestamptz) returns text language sql as $$
  select (moment at time zone 'Europe/Bucharest' + interval '1 month')::date::text;
$$;
-- The list as one staff member sees it, as "handle:why it is owed:checks:due on", in its own order.
create function pg_temp.waiting_for(persona text) returns text[] language plpgsql as $$
declare
  listed jsonb;
begin
  perform pg_temp.sign_in(persona);
  listed := public.admin_banned_copies_waiting();
  perform set_config('role', 'postgres', true);
  return (select coalesce(array_agg(concat_ws(':', entry ->> 'handle', entry ->> 'owed_for',
      array_to_string(array(select jsonb_array_elements_text(entry -> 'checks')), '+'), entry ->> 'due_on')
      order by place), '{}')
    from jsonb_array_elements(listed) with ordinality as rows(entry, place));
end;
$$;
-- Bans a person as the seed does, on a day in the past.
create function pg_temp.ban(persona text, since interval) returns void language sql as $$
  insert into public.sanctions (user_id, kind, starts_at, note, applied_by_user_id)
  values (pg_temp.member(persona), 'ban', now() - since, 'Closed for good', pg_temp.member('10'));
$$;

-- The seed's own ban isn't part of this test.
update public.sanctions set lifted_at = now(), lifted_by_user_id = pg_temp.member('10'), lift_reason = 'Not part of this test' where kind = 'ban' and lifted_at is null;

/* ---------- 1. Who may see the list ---------- */

select pg_temp.sign_in('01');
select is(pg_temp.problem('select public.admin_banned_copies_waiting()'), '42501:not_allowed', 'a member can''t see the list');
select pg_temp.sign_in('12');
select is(pg_temp.problem('select public.admin_banned_copies_waiting()'), '42501:not_allowed', 'nor can a content editor');
reset role;
select ok(not has_function_privilege('anon', 'public.admin_banned_copies_waiting()', 'execute'), 'nor can a visitor');
select ok(not has_function_privilege('authenticated', 'public.banned_copies_waiting()', 'execute'),
  'nobody reads the whole list past the safeguarding rule');

/* ---------- 2. A case about a child ---------- */

select pg_temp.ban('01', interval '10 days');
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, is_safeguarding)
  values ('00000000-0000-4000-9300-000000063801', 'C-6381', pg_temp.member('01'), 'comment',
    '00000000-0000-4000-9200-000000063801', 'report', (select min(tier) from public.cases), now(), 'child_sexual_content', true);
select is(pg_temp.waiting_for('10'), '{}'::text[], 'with the switch off nothing is listed');
update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select is(pg_temp.waiting_for('10'), array['adult_writer:ban:case_open:' || pg_temp.month_after(now())],
  'an open case about a child is listed for safeguarding staff; an older ban counts from the day of the switch');
update public.settings set value = to_jsonb(now() - interval '60 days') where key = 'banned_account_rights_since';
select is(pg_temp.waiting_for('10'), array['adult_writer:ban:case_open:' || pg_temp.month_after(now() - interval '10 days')],
  'after that it is due one month after the ban');
select is(pg_temp.waiting_for('09'), '{}'::text[], 'an admin without the permission sees nothing');
select is(pg_temp.waiting_for('11'), '{}'::text[], 'and support see nothing');
update public.cases set status = 'decided', decision = 'remove', decided_at = now() - interval '1 hour',
  decided_by_user_id = pg_temp.member('10') where reference = 'C-6381';
select is(pg_temp.waiting_for('10'), array['adult_writer:ban:child_image:' || pg_temp.month_after(now() - interval '10 days')],
  'after the decision it still waits for the check');

/* ---------- 3. An address that was never confirmed ---------- */

select pg_temp.ban('02', interval '5 days');
select is(cardinality(pg_temp.waiting_for('10')), 1, 'a copy that leaves by itself isn''t listed');
update auth.users set email_confirmed_at = null where id = pg_temp.member('02');
select is(pg_temp.waiting_for('11'), '{}'::text[], 'an address never confirmed waits for the person first');
insert into public.data_requests (id, user_id, request_type, channel, received_on, due_on, identity, created_by_user_id, handled_by_user_id)
  values ('00000000-0000-4000-9e24-000000063801', pg_temp.member('02'), 'copy', 'email', current_date - 10,
    (current_date - 10 + interval '1 month')::date,
    'not_asked', pg_temp.member('11'), pg_temp.member('11'));
select is(pg_temp.waiting_for('11'), array['teen_17:request:email_not_confirmed:' || (current_date - 10 + interval '1 month')::date],
  'once the person asks, support see it, due when the request is due');
select is(cardinality(pg_temp.waiting_for('10')), 2, 'safeguarding staff see both');
select pg_temp.sign_in('11');
select is(public.admin_banned_copies_waiting() -> 0 ->> 'request_id', '00000000-0000-4000-9e24-000000063801',
  'support get the request to open');
select pg_temp.sign_in('10');
select is((select entry -> 'request_id' from jsonb_array_elements(public.admin_banned_copies_waiting()) as entry
    where entry ->> 'handle' = 'teen_17'), 'null'::jsonb, 'a moderator can''t open data requests, so they get only the account');
reset role;
update public.data_requests set identity = 'denied' where id = '00000000-0000-4000-9e24-000000063801';
select is(pg_temp.waiting_for('11'), '{}'::text[], 'a request that wasn''t theirs is owed nothing');
update public.data_requests set identity = 'not_asked' where id = '00000000-0000-4000-9e24-000000063801';

/* ---------- 4. The earliest day wins ---------- */

insert into public.account_deletions (user_id, requested_at, delete_after, reason)
  values (pg_temp.member('02'), now() - interval '25 days', now() + interval '5 days', 'requested');
select is(pg_temp.waiting_for('11'), array['teen_17:closing:email_not_confirmed:' || pg_temp.month_after(now() - interval '25 days')],
  'an account that was closing when the ban came is due one month after the person closed it');
update public.settings set value = '"delete"' where key = 'banned_content_deletion';
update public.sanctions set starts_at = now() - interval '13 months' where user_id = pg_temp.member('01') and kind = 'ban';
update public.settings set value = to_jsonb(now() - interval '13 months') where key = 'banned_account_rights_since';
insert into public.banned_account_copy_links (user_id, sanction_id, token_hash, sent_at, expires_at, opened_at)
  select sanctions.user_id, sanctions.id, repeat('a', 64), now() - interval '12 months', now() - interval '11 months', now() - interval '12 months'
  from public.sanctions where sanctions.user_id = pg_temp.member('01') and sanctions.kind = 'ban';
select is(pg_temp.waiting_for('10') @> array['adult_writer:twelve_months:child_image:'
    || ((now() - interval '13 months' + interval '12 months') at time zone 'Europe/Bucharest')::date], true,
  'a copy that must go before the content is deleted waits too, even when an earlier one was opened');
update public.settings set value = '"count"' where key = 'banned_content_deletion';
select is(cardinality(pg_temp.waiting_for('10')), 1, 'while the job only counts, that copy isn''t owed yet');

/* ---------- 5. The check is done ---------- */

select pg_temp.sign_in('11');
select public.admin_send_banned_copy(pg_temp.member('02'), 'Wrote from the address and named two drafts');
reset role;
select is(pg_temp.waiting_for('11'), '{}'::text[], 'sending the link takes the copy off the list');
update public.banned_account_copy_links set opened_at = null where user_id = pg_temp.member('01');
select is(cardinality(pg_temp.waiting_for('10')), 1, 'a link nobody opened that a case closed is owed again');
select pg_temp.sign_in('10');
select public.admin_send_banned_copy(pg_temp.member('01'), 'The case and the message checked');
reset role;
select is(pg_temp.waiting_for('10'), '{}'::text[], 'and goes after the safeguarding check');
update public.cases set decided_at = now() + interval '1 minute' where reference = 'C-6381';
select is(cardinality(pg_temp.waiting_for('10')), 1, 'a newer decision needs a new check');

/* ---------- 6. Never listed ---------- */

insert into public.account_deletions (user_id, requested_at, delete_after, reason, letter_queued_at, content_deleted_at)
  values (pg_temp.member('01'), now() - interval '1 day', now(), 'banned_term', now() - interval '1 day', now());
select is(pg_temp.waiting_for('10'), '{}'::text[], 'an account whose content is deleted has nothing to copy');
delete from public.account_deletions where user_id = pg_temp.member('01');
select is(cardinality(pg_temp.waiting_for('10')), 1, 'without the deletion it is back');
update public.sanctions set lifted_at = now(), lifted_by_user_id = pg_temp.member('10'), lift_reason = 'A mistake'
  where user_id = pg_temp.member('01') and kind = 'ban';
select is(pg_temp.waiting_for('10'), '{}'::text[], 'a lifted ban needs no copy');

select * from finish();
rollback;
