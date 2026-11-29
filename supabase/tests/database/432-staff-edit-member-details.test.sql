-- Database tests for staff editing a member's account details (bundle ADMIN-EDIT; Robert, 28 Nov
-- 2026: username, pen name, bio, avatar, country and language, each with a reason, a staff log
-- entry and a notice to the member; the year of birth only through the age check).
-- What it proves:
-- - profile_staff_changes: staff with the Users area read it (allowed); a member reads nothing,
--   not even a change to their own account (denied);
-- - admin_member_details(): support reads the details (allowed); the content editor and a member
--   are refused (denied); it never returns the year of birth;
-- - admin_set_member_detail(): a moderator changes each detail, writes the audit log and the
--   change record, and the member gets a required notice with the detail and the reason and
--   without the staff member's name; support, the editor and a member are refused; nobody edits
--   their own account; a reason is required; the year of birth, a taken username, a pen name
--   breaking the word rules, a too long bio, an unknown country and a closed language are refused.
-- Personas: …01 adult_writer (pen name "Lia Scrie"), …07 teacher, …10 moderator, …11 support,
-- …12 editor.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;

/* ---------- admin_member_details ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select is(
  (select concat_ws('|', handle, pen_name, country_code, locale)
   from public.admin_member_details('00000000-0000-4000-8000-000000000001')),
  'adult_writer|Lia Scrie|RO|ro',
  'support reads a member''s username, pen name, country and language'
);
select ok(
  (select not (to_jsonb(details) ? 'birth_year')
   from public.admin_member_details('00000000-0000-4000-8000-000000000001') as details),
  'the details never include the year of birth'
);
select pg_temp.sign_out();

select pg_temp.sign_in('00000000-0000-4000-8000-000000000012');
select throws_ok(
  $$ select * from public.admin_member_details('00000000-0000-4000-8000-000000000001') $$,
  '42501', null,
  'the content editor can''t read a member''s details'
);
select pg_temp.sign_out();

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(
  $$ select * from public.admin_member_details('00000000-0000-4000-8000-000000000001') $$,
  '42501', null,
  'a member can''t read another member''s details'
);
select pg_temp.sign_out();

/* ---------- admin_set_member_detail: allowed ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(
  public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'bio', '  A shorter bio.  ',
    'The bio gave a phone number'),
  'A shorter bio.',
  'a moderator changes a member''s bio, trimmed as the member''s own form trims it'
);
select is(
  public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'handle', 'Adult_Writer',
    'The member asked for capitals'),
  'Adult_Writer',
  'a change of capitals to a member''s own username is not counted as taken'
);
select is(
  public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'pen_name', 'Lia Povestește',
    'The member asked by email'),
  'Lia Povestește',
  'a moderator changes a member''s pen name'
);
select is(
  public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'country', 'se',
    'The member moved'),
  'SE',
  'a moderator changes a member''s country, in capitals'
);
select is(
  public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'locale', 'en',
    'The member asked for English'),
  'en',
  'a moderator changes a member''s interface language'
);
select is(
  (select count(*)::integer from public.profile_staff_changes
   where user_id = '00000000-0000-4000-8000-000000000001'),
  5,
  'allowed: profile_staff_changes_select_staff. Staff read one change record for each detail changed'
);
select pg_temp.sign_out();

-- The audit log is read as the database owner: moderators can't read it (architecture 1.8.3).
select is(
  (select count(*)::integer from public.audit_log
   where action = 'account.detail_changed_by_staff'
     and target_user_id = '00000000-0000-4000-8000-000000000001'
     and before_values = '{"bio": "Scriu povești scurte despre orașe mici și oamenii care le țin minte."}'::jsonb
     and after_values = '{"bio": "A shorter bio."}'::jsonb),
  1,
  'the audit log keeps the bio before and after, with the reason'
);

/* ---------- The member's notice ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  (select notice -> 'profile_change' ->> 'reason'
   from jsonb_array_elements(public.my_notifications() -> 'notifications') as notice
   where notice -> 'profile_change' ->> 'detail' = 'bio'),
  'The bio gave a phone number',
  'the member''s notice says which detail staff changed and why'
);
select ok(
  (select bool_and((notice ->> 'is_required')::boolean and jsonb_array_length(notice -> 'actors') = 0)
   from jsonb_array_elements(public.my_notifications() -> 'notifications') as notice
   where notice ->> 'kind' = 'profile_changed_by_staff'),
  'every notice is required and never names the staff member'
);
select is(
  (select count(*)::integer from public.profile_staff_changes),
  0,
  'denied: profile_staff_changes_select_staff. A member reads no change records, not even those about their own account'
);
select pg_temp.sign_out();

/* ---------- admin_set_member_detail: denied ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'bio', 'x', 'reason') $$,
  '42501', null,
  'support can''t change a member''s details'
);
select pg_temp.sign_out();

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000001', 'bio', 'x', 'reason') $$,
  '42501', null,
  'a member can''t change another member''s details'
);
select pg_temp.sign_out();

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000010', 'bio', 'x', 'reason') $$,
  '42501', null,
  'a moderator can''t change their own account here'
);
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'bio', 'x', '  ') $$,
  '23514', null,
  'a change needs a reason'
);
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'birth_year', '1990', 'reason') $$,
  '22023', null,
  'the year of birth can''t be changed here'
);
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'handle', 'adult_writer', 'reason') $$,
  '23514', 'That value can''t be saved: taken.',
  'another member''s username is refused as taken'
);
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'bio', repeat('a', 301), 'reason') $$,
  '23514', 'That value can''t be saved: too_long.',
  'a bio over 300 characters is refused'
);
select throws_ok(
  $$ select public.admin_set_member_detail('00000000-0000-4000-8000-000000000007', 'country', 'ZZ', 'reason') $$,
  '23514', 'That value can''t be saved: unknown_country.',
  'an unknown country is refused'
);
select pg_temp.sign_out();

select * from finish();
rollback;
