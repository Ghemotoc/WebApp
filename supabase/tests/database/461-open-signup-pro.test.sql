-- Database tests for open sign-up and the first members' Pro (OPEN-SIGNUP; Robert, 2 Dec 2026:
-- the invite-only link is removed; invite-link joiners get Pro for 24 months, everyone who joins
-- by 31 Jan 2027 gets Pro for 12 months (OFFER-1; it was 31 Dec 2026); Pro is every feature, with non-personalised ads).
-- What it proves:
-- - sign-up is open: invite_only and the waiting list are off, and no code is needed;
-- - a sign-up without a code gets 12 months of Pro (early_member);
-- - a sign-up with a working invite link uses one of its places and gets 24 months (invite_link);
-- - a code that ended is ignored: the sign-up goes on, gets 12 months and takes no place;
-- - after 31 Jan 2027 a sign-up without a code gets no Pro, and an invite link still gets 24 months;
-- - the end of free Pro counts from the day plans open: see 708 (S1-E2-33);
-- - has_pro(), can_use_premium() (with premium no longer open to all) and my_premium() follow
--   Pro; Pro never makes a reader ad-free (is_premium_reader() stays false);
-- - profiles_select_own: a member reads their own Pro (allowed) and never another's (denied), and
--   can't give themselves Pro.
-- Who runs it: npx supabase test db.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create temp table ids as select
  '00000000-0000-4000-8000-000000000009'::uuid as admin;
grant select on ids to authenticated, anon;

create temp table people (name text primary key, user_id uuid);
grant select on people to authenticated, anon;

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- The sign-up data the form sends (as in 310), with the country the person picked.
create function pg_temp.sign_up_data(handle text, country text, invite_code text default null,
  birth_year text default '1990')
returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'handle', handle, 'country', country, 'invite_code', invite_code, 'birth_year', birth_year,
    'locale', 'en', 'waitlist_interest', 'both',
    'accepted_terms_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'terms' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1),
    'accepted_privacy_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'privacy' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1)));
$$;

-- Inserts a confirmed account the way Supabase Auth does and remembers it by name.
create function pg_temp.sign_up(name text, sign_up_data jsonb) returns uuid language plpgsql as $$
declare
  new_id uuid := gen_random_uuid();
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data,
    raw_user_meta_data, created_at, updated_at, email_confirmed_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', new_id, 'authenticated', 'authenticated',
    name || '@open-signup-pro.test', 'not-a-real-hash', '{"provider": "email", "providers": ["email"]}',
    sign_up_data, now(), now(), now(), '', '', '', '');
  insert into people values (name, new_id);
  return new_id;
end;
$$;

-- Makes a platform invite from the admin with the given places and returns its code.
create function pg_temp.platform_invite(code text, places integer default 5) returns text
language sql as $$
  insert into public.invites (user_id, purpose, code_hash, max_uses)
  values ((select admin from ids), 'platform', public.invite_code_hash(code), places);
  select code;
$$;

create function pg_temp.places_taken(code text) returns integer language sql as $$
  select use_count from public.invites where code_hash = public.invite_code_hash(code);
$$;

-- The Pro of the account remembered by name.
create function pg_temp.pro_of(name text) returns table (reason text, months numeric) language sql as $$
  select profiles.pro_reason,
    round(extract(epoch from profiles.pro_until - now()) / (86400 * 30.4375))
  from public.profiles join people on people.user_id = profiles.id where people.name = pro_of.name;
$$;
grant execute on function pg_temp.pro_of(text) to authenticated;

/* ---------- 1. Sign-up is open ---------- */

select results_eq(
  $$ select key, is_enabled from public.feature_flags where key in ('invite_only', 'waitlist') order by key $$,
  $$ values ('invite_only', false), ('waitlist', false) $$,
  'sign-up is open: invite_only and the waiting list are off');

select pg_temp.platform_invite('PROINVITE01', 2);
select pg_temp.platform_invite('ENDEDINVITE1', 2);
update public.invites set revoked_at = now() where code_hash = public.invite_code_hash('ENDEDINVITE1');

/* ---------- 2. Pro at sign-up, by 31 Jan 2027 ---------- */

-- The offer's last day is a real date, so the test sets one that is still ahead (S1-E1-16):
-- the checks below then say the same after 31 January 2027.
update public.settings set value = to_jsonb((now() + interval '30 days')::text)
where key = 'pro_early_member_until';

select lives_ok($$ select pg_temp.sign_up('no_code', pg_temp.sign_up_data('no_code', 'RO')) $$,
  'a sign-up without any code makes the account');
select results_eq($$ select * from pg_temp.pro_of('no_code') $$, $$ values ('early_member'::text, 12::numeric) $$,
  'an early member gets 12 months of Pro');

select lives_ok($$ select pg_temp.sign_up('with_invite', pg_temp.sign_up_data('with_invite', 'RO', 'PROINVITE01')) $$,
  'a sign-up through an invite link makes the account');
select is(pg_temp.places_taken('PROINVITE01'), 1, 'and takes one of the invite''s places');
select results_eq($$ select * from pg_temp.pro_of('with_invite') $$, $$ values ('invite_link'::text, 24::numeric) $$,
  'an invite-link member gets 24 months of Pro');

select lives_ok($$ select pg_temp.sign_up('ended_code', pg_temp.sign_up_data('ended_code', 'SE', 'ENDEDINVITE1')) $$,
  'a code that ended doesn''t stop the sign-up, because nobody needs one');
select is(pg_temp.places_taken('ENDEDINVITE1'), 0, 'the ended invite gives up no place');
select results_eq($$ select * from pg_temp.pro_of('ended_code') $$, $$ values ('early_member'::text, 12::numeric) $$,
  'and the person gets the early member''s 12 months');

/* ---------- 3. Pro at sign-up, after 31 Jan 2027 ---------- */

update public.settings set value = to_jsonb((now() - interval '1 minute')::text)
where key = 'pro_early_member_until';
select lives_ok($$ select pg_temp.sign_up('late_no_code', pg_temp.sign_up_data('late_no_code', 'RO')) $$,
  'after the early members, a sign-up without a code still makes the account');
select results_eq($$ select * from pg_temp.pro_of('late_no_code') $$, $$ values (null::text, null::numeric) $$,
  'but gets no Pro');
select lives_ok($$ select pg_temp.sign_up('late_invite', pg_temp.sign_up_data('late_invite', 'RO', 'PROINVITE01')) $$,
  'after the early members, a sign-up through an invite link makes the account');
select results_eq($$ select * from pg_temp.pro_of('late_invite') $$, $$ values ('invite_link'::text, 24::numeric) $$,
  'and an invite link still earns 24 months of Pro');

/* ---------- 4. What Pro opens ---------- */

-- has_pro() and is_premium_reader() are internal, so these run as the owner with the member's
-- session claims, the way the functions that call them do.
update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';
select pg_temp.sign_in_as((select user_id from people where name = 'no_code'));
select ok(public.has_pro(), 'a member with Pro has it');
select ok(public.can_use_premium('atlas_series'), 'and may use every premium feature once premium closes');
select ok(not public.is_premium_reader(), 'but still sees non-personalised ads: Pro isn''t ad-free');
select is(public.my_premium() ->> 'proReason', 'early_member', 'my_premium() says why the member has Pro');
select is(public.my_premium() -> 'proUntil', 'null'::jsonb,
  'and names no end date, because plans are not open yet (S1-E2-33)');

select pg_temp.sign_in_as((select user_id from people where name = 'late_no_code'));
select ok(not public.has_pro(), 'a member without Pro doesn''t have it');
select ok(not public.can_use_premium('atlas_series'), 'and can''t use premium once it closes');
select is(public.my_premium() -> 'proUntil', 'null'::jsonb, 'my_premium() shows no end date');

/* ---------- 5. Who reads and changes Pro ---------- */

set local role authenticated;
select pg_temp.sign_in_as((select user_id from people where name = 'with_invite'));
select results_eq($$ select pro_reason from public.profiles where id = (select user_id from people where name = 'with_invite') $$,
  $$ values ('invite_link'::text) $$,
  'allowed: profiles_select_own: a member reads their own Pro');
select is_empty($$ select pro_until from public.profiles where id = (select user_id from people where name = 'no_code') $$,
  'denied: profiles_select_own: a member never reads another member''s Pro');
select throws_ok(
  $$ update public.profiles set pro_until = now() + interval '50 years', pro_reason = 'invite_link'
     where id = (select user_id from people where name = 'late_no_code') $$,
  '42501', null, 'a member can''t give themselves Pro');

reset role;
select * from finish();
rollback;
