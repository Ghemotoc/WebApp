-- Database tests for PICTURES-LIVE: picture uploads with no picture check (Robert, 18 Dec 2026,
-- 21:34 UTC: "no check at all. We only work with reports").
-- What it proves:
-- - the picture_check flag exists and stays server-side; the seed turns it on locally, so this
--   test sets the live switches (uploads on, check off) inside its own transaction;
-- - while picture_check is off, a member's picture is passed as it is registered, with provider
--   'none', and a profile picture becomes the profile's at once; visitors can see it;
-- - a sponsor creative still waits for staff;
-- - with picture_check on, the old path is unchanged: a registered picture starts pending;
-- - a report about a picture goes to the same-day tier, even for a reason that would wait longer.
-- No new table or policy: the picture policies keep their tests in 164.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- Back to the test's own role (not anon), so the checks below can read picture_checks directly.
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'none', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;

/* ---------- 1. The switch exists and is off unless turned on ---------- */

select ok(exists (select 1 from public.feature_flags where key = 'picture_check' and not is_public),
  'the picture_check flag exists and isn''t sent to the browser');

-- The live state: uploads on, no check. Files adult_writer (…01) uploaded.
update public.feature_flags set is_enabled = true where key = 'picture_uploads';
update public.feature_flags set is_enabled = false where key = 'picture_check';
insert into storage.objects (bucket_id, name, owner_id) values
  ('avatars', '55555555-5555-4555-8555-555555555555.png', '00000000-0000-4000-8000-000000000001'),
  ('avatars', '66666666-6666-4666-8666-666666666666.png', '00000000-0000-4000-8000-000000000001');

/* ---------- 2. No check: passed at once ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named values ('avatar',
  public.register_picture('avatars', '55555555-5555-4555-8555-555555555555.png', 'avatar'));
select pg_temp.sign_out();
select is((select status::text from public.picture_checks where id = (select id from named where label = 'avatar')),
  'passed', 'with the check off, a registered picture is passed at once');
select is((select provider from public.picture_checks where id = (select id from named where label = 'avatar')),
  'none', 'and no checking service is named');
select is((select avatar_picture_id from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  (select id from named where label = 'avatar'), 'a profile picture becomes the profile''s straight away');
set local role anon;
select ok(public.picture_is_visible('avatars', '55555555-5555-4555-8555-555555555555.png'),
  'and a visitor can see it');
reset role;

/* ---------- 3. Sponsor creatives keep their staff review ---------- */

insert into storage.objects (bucket_id, name, owner_id)
values ('sponsor-creatives', 'pictures-live-test.png', '00000000-0000-4000-8000-000000000001');
insert into public.picture_checks (user_id, bucket, path, kind)
values ('00000000-0000-4000-8000-000000000001', 'sponsor-creatives', 'pictures-live-test.png', 'sponsor_creative');
select is((select status::text from public.picture_checks where path = 'pictures-live-test.png'),
  'pending', 'a sponsor creative still waits for staff');

/* ---------- 4. With the check on, nothing changes from S1-E10-05 ---------- */

update public.feature_flags set is_enabled = true where key = 'picture_check';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named values ('checked',
  public.register_picture('avatars', '66666666-6666-4666-8666-666666666666.png', 'avatar'));
select pg_temp.sign_out();
select is((select status::text from public.picture_checks where id = (select id from named where label = 'checked')),
  'pending', 'with the check on, a registered picture starts pending');
select isnt((select avatar_picture_id from public.profiles where id = '00000000-0000-4000-8000-000000000001'),
  (select id from named where label = 'checked'), 'and a pending profile picture isn''t shown');

/* ---------- 5. Picture reports wait a day at most ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select lives_ok(format($$ select * from public.report_item('picture', %L, 'spam', null) $$,
    (select id from named where label = 'avatar')),
  'a member reports a picture that showed with no check');
select pg_temp.sign_out();
select is((select tier::text from public.cases
           where item_type = 'picture' and item_id = (select id from named where label = 'avatar') and status = 'open'),
  'same_day', 'a picture report goes to the same-day tier, though spam alone waits seven days');

select * from finish();

rollback;
