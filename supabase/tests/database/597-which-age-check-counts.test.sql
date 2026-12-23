-- Database tests for who may read Adult (18+) work when signed in (S1-E10-16; Robert, decision card,
-- 22 Dec 2026, 23:47 UTC: a date of birth is enough, and the age check stays where the law asks).
-- What it proves:
-- - 17, 18 today and older, with only a date of birth, in Sweden and in the UK;
-- - in GB, AU and BR the "18 or over" result is needed, by the account's country or the connection's;
-- - only a year of birth, a "13 or over" result and a failed check stay out everywhere;
-- - the Erotica genre and the story page follow the same rule, and 16+ is unchanged;
-- - nobody outside the database calls the country rule.
begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

-- The secret that signs a country, as in 602-visitors-and-adult-work.test.sql.
delete from vault.secrets where name = 'signup_context_secret';
select vault.create_secret('test-signup-secret', 'signup_context_secret');
-- The live site: anyone may join, with a date of birth.
update public.feature_flags set is_enabled = false where key = 'adults_only';
-- The setup below writes birth dates that differ from the personas' sign-up years.
alter table public.profiles disable trigger user;

-- pending_check becomes a person of this age, with this result ('pending': never checked) and country.
create function pg_temp.person(born date, check_result text, country text) returns void
language sql security definer as $$
  update public.profiles
  set birth_date = born, birth_year = extract(year from coalesce(born, '1990-01-01'::date)),
      birth_month = null, age_check_result = check_result::public.age_check_result, country_code = country
  where id = '00000000-0000-4000-8000-000000000005';
$$;
-- The day somebody of this age was born who has their birthday today (Romanian time, as age_band()).
create function pg_temp.born(years integer) returns date language sql as $$
  select ((now() at time zone 'Europe/Bucharest')::date - make_interval(years => years))::date;
$$;
-- Whether that person may see a rating, on a connection from this country (null: unknown).
create function pg_temp.may(connection text, rating text default '18_plus') returns boolean
language plpgsql as $$
declare
  answer boolean;
  moment text := extract(epoch from now())::bigint::text;
begin
  perform set_config('role', 'authenticated', true),
    set_config('request.jwt.claims',
      '{"sub": "00000000-0000-4000-8000-000000000005", "role": "authenticated"}', true),
    set_config('request.headers', case when connection is null then '{}' else jsonb_build_object(
      'x-viewer-country', 'v1.' || connection || '.' || moment || '.'
        || encode(extensions.hmac('v1.' || connection || '.' || moment, 'test-signup-secret', 'sha256'),
             'hex'))::text end, true);
  answer := public.rating_allows(rating::public.story_rating);
  perform set_config('role', 'postgres', true);
  return answer;
end;
$$;

/* ---------- Sweden: the date of birth decides ---------- */

select pg_temp.person((pg_temp.born(18) + 1), 'pending', 'SE');
select is(pg_temp.may('SE'), false, 'a member who turns 18 tomorrow stays out');
select pg_temp.person(pg_temp.born(18), 'pending', 'SE');
select is(pg_temp.may('SE'), true, 'a member who turns 18 today reads Adult work with only a date of birth');
select pg_temp.person(pg_temp.born(40), 'pending', 'SE');
select is(pg_temp.may('SE'), true, 'so does a member of 40 who never took the age check');
select is(pg_temp.may(null), true, 'and one whose connection country is unknown');
select pg_temp.person(pg_temp.born(40), '18_or_over', 'SE');
select is(pg_temp.may('SE'), true, 'an adult with an "18 or over" result reads as before');
select pg_temp.person(pg_temp.born(40), '13_or_over', 'SE');
select is(pg_temp.may('SE'), false, 'a check that says only "13 or over" wins over the date');
select pg_temp.person(pg_temp.born(40), 'failed', 'SE');
select is(pg_temp.may('SE'), false, 'so does a check that failed');
select pg_temp.person(null, 'pending', 'SE');
select is(pg_temp.may('SE'), false, 'an account with only a year of birth stays out');
select pg_temp.person(null, '18_or_over', 'SE');
select is(pg_temp.may('SE'), false, 'also with a result, until it gives the date');
select is(pg_temp.may('SE', '16_plus'), true, 'but 16+ still opens by the year');

/* ---------- The countries where the law asks for the check ---------- */

select pg_temp.person(pg_temp.born(40), 'pending', 'GB');
select is(pg_temp.may('GB'), false, 'in the UK a date of birth alone is not enough');
select is(pg_temp.may('SE'), false, 'nor for a UK account that reads from Sweden');
select is(pg_temp.may(null), false, 'nor for a UK account on an unknown connection');
select pg_temp.person(pg_temp.born(40), 'pending', 'SE');
select is(pg_temp.may('GB'), false, 'nor for a Swedish account that reads from the UK');
select is(pg_temp.may('AU'), false, 'nor from Australia');
select is(pg_temp.may('BR'), false, 'nor from Brazil');
select pg_temp.person(pg_temp.born(40), '18_or_over', 'GB');
select is(pg_temp.may('GB'), true, 'an "18 or over" result opens it in the UK');
select pg_temp.person((pg_temp.born(18) + 1), '18_or_over', 'GB');
select is(pg_temp.may('GB'), false, 'but not for a member who is still 17 by the date of birth');
select pg_temp.person(pg_temp.born(40), 'failed', 'GB');
select is(pg_temp.may('GB'), false, 'a failed check stays out in the UK');

/* ---------- The same rule elsewhere ---------- */

-- What that person sees of the genres that are 18+, as the app reads the table.
create function pg_temp.adult_genres(connection text) returns bigint language plpgsql as $$
declare
  seen bigint;
begin
  perform pg_temp.may(connection);
  perform set_config('role', 'authenticated', true);
  select count(*) into seen from public.genres where minimum_rating = '18_plus';
  perform set_config('role', 'postgres', true);
  return seen;
end;
$$;
select pg_temp.person(pg_temp.born(40), 'pending', 'SE');
select cmp_ok(pg_temp.adult_genres('SE'), '>', 0::bigint, 'an adult with only a date of birth sees the Erotica genre in Sweden');
select is(pg_temp.adult_genres('GB'), 0::bigint, 'and not in the UK without the check');
select pg_temp.person((pg_temp.born(18) + 1), 'pending', 'SE');
select is(pg_temp.adult_genres('SE'), 0::bigint, 'a 17-year-old never sees it');

-- A staff account has no date of birth: it reads everything on the site (Robert, 1 Dec 2026).
select pg_temp.person(null, 'pending', 'SE');
insert into public.staff_roles (user_id, role) values ('00000000-0000-4000-8000-000000000005', 'support');
select is(pg_temp.may('SE'), true, 'a staff account without a date of birth reads Adult work');
delete from public.staff_roles where user_id = '00000000-0000-4000-8000-000000000005';
select is(pg_temp.may('SE'), false, 'and no longer once it has no staff role');

select is(has_function_privilege('anon', 'public.adult_check_needed_here()', 'execute'), false,
  'a visitor can''t call the country rule');
select is(has_function_privilege('authenticated', 'public.adult_check_needed_here()', 'execute'), false,
  'nor can a member');

select * from finish();
rollback;
