-- Database tests for bigger invite links and copying a link again (S1-E11-17 follow-up; Robert,
-- 30 Nov 2026: "increase the amount of people that can be added on an invite to 150" and "grab the
-- link from the invites that have already been created").
-- What it proves:
-- - an admin can make a link for 150 people (151 is refused in 041);
-- - admin_list_invites() returns the link code of an active link made from now on, so the Invites
--   page can copy its link again;
-- - the code is not returned once the link is revoked or used up, nor for a link made before this
--   change (only its hash was kept, so link_code is empty);
-- - the code never goes into the audit log;
-- - a member reading invites directly sees nothing (invites_select_admin, denied).
-- Policy covered: invites_select_admin (allowed: the admin reads the link code; denied: a member).
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create temp table ids as select
  '00000000-0000-4000-8000-000000000001'::uuid as adult_writer,
  '00000000-0000-4000-8000-000000000009'::uuid as admin;
grant select on ids to authenticated, anon;

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

-- Keeps what admin_create_invite() returned, so later steps can compare the code.
create temp table made (name text, invite_id uuid, code text, expires_at timestamptz);
grant all on made to authenticated;

/* ---------- 1. A link for 150 people, and its code on the list ---------- */

set local role authenticated;
select pg_temp.sign_in_as((select admin from ids));
insert into made select 'big', * from public.admin_create_invite(150, 30, 'Trial wave two');
insert into made select 'small', * from public.admin_create_invite(2, 14, 'Workshop');
select is((select max_uses from public.admin_list_invites() where id = (select invite_id from made where name = 'big')),
  150, 'an admin makes a link that admits 150 people');
select is((select link_code from public.admin_list_invites() where id = (select invite_id from made where name = 'big')),
  (select code from made where name = 'big'), 'the list returns the code of an active link, so its link can be copied again');
select is((select link_code from public.invites where id = (select invite_id from made where name = 'big')),
  (select code from made where name = 'big'), 'the admin can read the link code (invites_select_admin, allowed)');

/* ---------- 2. No code once the link has ended, or for older links ---------- */

select ok(public.admin_revoke_invite((select invite_id from made where name = 'small'), 'Workshop cancelled'),
  'the admin revokes the small link');
select is((select link_code from public.admin_list_invites() where id = (select invite_id from made where name = 'small')),
  null, 'a revoked link returns no code');
select is((select link_code from public.admin_list_invites() where note = 'Seed: works for every test sign-up'),
  null, 'a link made before this change returns no code: only its hash was kept');

/* ---------- 3. Never in the audit log, never for members ---------- */

select is_empty(
  $$ select 1 from public.audit_log where action like 'invite.%'
       and (coalesce(after_values::text, '') like '%' || (select code from made where name = 'big') || '%'
         or coalesce(before_values::text, '') like '%' || (select code from made where name = 'big') || '%') $$,
  'the code never goes into the audit log');
select pg_temp.sign_in_as((select adult_writer from ids));
select is_empty($$ select link_code from public.invites $$,
  'a member reading invites directly sees nothing (invites_select_admin, denied)');

select * from finish();

rollback;
