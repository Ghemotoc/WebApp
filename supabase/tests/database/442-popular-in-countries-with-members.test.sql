-- Database tests for "Popular in" listing every country we have members in (Robert, 30 Nov 2026:
-- only countries with members, and any country, not only the focus markets on the setting).
-- What it proves:
-- - a country shows once a confirmed, not deleted member lives there, on the setting or not;
-- - a country whose only member hasn't confirmed their email, or deleted their account, doesn't;
-- - the codes come in code order;
-- - signed-out visitors and members may both call it, and it answers codes only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

/* ---------- Set-up: a clean slate, then members in three countries ---------- */

-- Start from no country on any profile, so the seed personas don't decide the answer.
update public.profiles set country_code = null;
update public.settings set value = '["GB", "SE", "NO", "RO"]'::jsonb where key = 'popular_in_countries';

-- A confirmed member in Sweden and one in Romania.
update public.profiles set country_code = 'SE' where id = '00000000-0000-4000-8000-000000000001';
update public.profiles set country_code = 'RO' where id = '00000000-0000-4000-8000-000000000002';
update auth.users set email_confirmed_at = now()
where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002');
-- The only member in the UK hasn't confirmed their email yet.
update public.profiles set country_code = 'GB' where id = '00000000-0000-4000-8000-000000000003';
update auth.users set email_confirmed_at = null where id = '00000000-0000-4000-8000-000000000003';
-- The only member in Norway deleted their account.
update public.profiles set country_code = 'NO', deleted_at = now() where id = '00000000-0000-4000-8000-000000000004';
-- A confirmed member in Denmark, which isn't on the focus-markets setting.
update public.profiles set country_code = 'DK' where id = '00000000-0000-4000-8000-000000000005';
update auth.users set email_confirmed_at = now() where id = '00000000-0000-4000-8000-000000000005';

/* ---------- The answer ---------- */

select is(
  (select array_agg(code) from public.popular_in_countries_with_members() as code),
  array['DK', 'RO', 'SE'],
  'every country with a confirmed, not deleted member shows, in code order');

select ok(
  not exists (select 1 from public.popular_in_countries_with_members() as code where code = 'GB'),
  'a country whose only member has not confirmed their email does not show');

select ok(
  exists (select 1 from public.popular_in_countries_with_members() as code where code = 'DK'),
  'a country with members shows even when it is not on the focus-markets setting');

/* ---------- Who may call it ---------- */

set local role anon;
select is(
  (select count(*)::integer from public.popular_in_countries_with_members()), 3,
  'a signed-out visitor may read the countries');
reset role;

select set_config('request.jwt.claims',
  json_build_object('sub', '00000000-0000-4000-8000-000000000001', 'role', 'authenticated')::text, true);
set local role authenticated;
select is(
  (select count(*)::integer from public.popular_in_countries_with_members()), 3,
  'a signed-in member may read the countries');
reset role;

select * from finish();
rollback;
