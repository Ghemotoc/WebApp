-- Database tests for shelves public only from 18 (NEWLOOK-12a, board J03; Robert, 4 Dec 2026).
-- What it proves: set_library_audience() lets an adult show the library to everyone (allowed),
-- refuses `everyone` to a member under 18 with the hint library_public_from_18 (denied), and
-- still lets them pick people they follow or only themselves (S1-E13-01 keeps working).
-- No policy changes. Personas: teacher (…07, adult) and kid_14_ok (…03). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Allowed: an adult shows the library to everyone.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select lives_ok($$ select public.set_library_audience('everyone') $$,
  'an adult shows the library to everyone');
select is(public.my_privacy_settings() ->> 'library_audience', 'everyone',
  'and the choice is saved');

-- Denied: a member under 18 can't make the shelves public.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select throws_ok($$ select public.set_library_audience('everyone') $$, '23514',
  'Shelves can be public from 18.', 'a 14-year-old can''t show the library to everyone');
select is(public.my_privacy_settings() ->> 'library_audience', 'only_me',
  'and the library stays private');
select lives_ok($$ select public.set_library_audience('people_i_follow') $$,
  'a 14-year-old can still show the library to people they follow');
select lives_ok($$ select public.set_library_audience('only_me') $$,
  'and keep it to themselves');

select * from finish();
rollback;
