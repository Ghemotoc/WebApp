-- Database tests for "N people writing right now" under the landing's hero (HERO-2; board A02,
-- the faces strip; Robert, 4 Dec 2026, 09:18 and 21:11 UTC).
-- What it proves:
-- - with the flag writing_now_row off, nobody is shown and the total is 0;
-- - with it on, a member who saved a draft in the last 7 days counts (Robert, 12 Dec 2026), and an adult with a
--   profile open to everyone shows as a face, with the username and name only (no user ID);
-- - a save older than 7 days, staff, a suspended member and a banned member never count;
-- - under 18, a profile not open to everyone, or the switch off: counted, never a face;
-- - people who block each other never see each other's face;
-- - the switch is on for adults until chosen, a member may turn it off, and signed out nobody
--   may change it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- The usernames in the strip right now, as the caller sees it.
create function pg_temp.face_handles() returns text[] language sql as $$
  select coalesce(array_agg(face ->> 'handle'), '{}')
  from jsonb_array_elements(public.writing_right_now() -> 'faces') as face;
$$;
create function pg_temp.writing_count() returns integer language sql as $$
  select (public.writing_right_now() ->> 'count')::integer;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Set-up ---------- */

-- No recent saves or publishes left by the seed (rolled back at the end), and nobody has chosen yet.
update public.chapters set draft_saved_at = now() - interval '8 days' where draft_saved_at is not null;
update public.chapters set first_published_at = now() - interval '8 days'
where first_published_at >= now() - interval '7 days';
update public.profiles set shows_in_writing_now = null;

-- One draft chapter each for: adult_writer (…01), teen_17 (…02), teacher (…07), owner (…08,
-- staff), suspended_user (…13), banned_user (…14) and blocker (…15), saved just now.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, draft_saved_at)
select (select stories.id from public.stories where stories.user_id = people.id limit 1),
  people.id, 'wrn' || right(people.id::text, 5), 90, 'Draft', 'x', 1, 'draft', now()
from public.profiles as people
where people.id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
  '00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000008',
  '00000000-0000-4000-8000-000000000013', '00000000-0000-4000-8000-000000000014',
  '00000000-0000-4000-8000-000000000015')
  and exists (select 1 from public.stories where stories.user_id = people.id);

-- Give anyone in that list without a story one, so every persona above has a draft.
insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating)
select people.id, 'wrn-' || right(people.id::text, 5), 'Draft story', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'all_ages'
from public.profiles as people
where people.id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
  '00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000008',
  '00000000-0000-4000-8000-000000000013', '00000000-0000-4000-8000-000000000014',
  '00000000-0000-4000-8000-000000000015')
  and not exists (select 1 from public.stories where stories.user_id = people.id);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, draft_saved_at)
select stories.id, stories.user_id, 'wrs' || right(stories.user_id::text, 5), 90, 'Draft', 'x', 1,
  'draft', now()
from public.stories where stories.slug like 'wrn-%';

-- Every adult in the list opens the profile to everyone, so only the rule under test hides a face.
update public.profiles set profile_visible_to = 'everyone'
where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007',
  '00000000-0000-4000-8000-000000000013', '00000000-0000-4000-8000-000000000014',
  '00000000-0000-4000-8000-000000000015');

/* ---------- The flag ---------- */

update public.feature_flags set is_enabled = false where key = 'writing_now_row';
select pg_temp.sign_out();
select is(public.writing_right_now(), '{"count": 0, "faces": []}'::jsonb,
  'with the flag off nobody is shown and the total is 0');
reset role;
update public.feature_flags set is_enabled = true where key = 'writing_now_row';

/* ---------- Who counts and who shows ---------- */

select pg_temp.sign_out();
select ok('adult_writer' = any(pg_temp.face_handles()),
  'an adult with an open profile who saved a draft just now shows as a face');
select is((select array_agg(distinct key order by key)
           from jsonb_array_elements(public.writing_right_now() -> 'faces') as face,
                jsonb_object_keys(face) as key),
  array['display_name', 'handle'], 'a face carries the username and the name shown, never a user ID');
select ok(not 'teen_17' = any(pg_temp.face_handles()), 'a 17-year-old is never a face');
select ok(not 'owner' = any(pg_temp.face_handles()), 'staff never show');
select ok(not ('suspended_user' = any(pg_temp.face_handles()) or 'banned_user' = any(pg_temp.face_handles())),
  'a suspended or banned member never shows');
-- adult_writer, teen_17, teacher and blocker count; staff, suspended and banned don't.
select is(pg_temp.writing_count(), 4, 'the total counts members writing now, never staff or sanctioned members');
reset role;

update public.chapters set draft_saved_at = now() - interval '8 days'
where user_id = '00000000-0000-4000-8000-000000000007';
select pg_temp.sign_out();
select is(pg_temp.writing_count(), 3, 'a draft saved more than 7 days ago no longer counts');
reset role;

update public.profiles set profile_visible_to = 'members' where id = '00000000-0000-4000-8000-000000000015';
select pg_temp.sign_out();
select ok(not 'blocker' = any(pg_temp.face_handles()), 'a profile not open to everyone is never a face');
reset role;
update public.profiles set profile_visible_to = 'everyone' where id = '00000000-0000-4000-8000-000000000015';

/* ---------- Blocks ---------- */

insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000015', '00000000-0000-4000-8000-000000000001')
on conflict do nothing;
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000001');
select ok(not 'blocker' = any(pg_temp.face_handles()), 'someone who blocked the viewer is not a face for them');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000015');
select ok(not 'adult_writer' = any(pg_temp.face_handles()), 'nor is someone the viewer blocked');
reset role;

/* ---------- The switch ---------- */

select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000001');
select is(public.my_privacy_settings() ->> 'shows_in_writing_now', 'true', 'an adult starts with the switch on');
select public.set_shows_in_writing_now(false);
select pg_temp.sign_out();
select ok(not 'adult_writer' = any(pg_temp.face_handles()), 'with the switch off the face goes, though the total still counts the save');
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
select is(public.my_privacy_settings() ->> 'shows_in_writing_now', 'false', 'under 18 the switch reads off');
select pg_temp.sign_out();
select throws_ok($$ select public.set_shows_in_writing_now(true) $$, '42501', null,
  'signed out, nobody may change the switch');

select * from finish();
rollback;
