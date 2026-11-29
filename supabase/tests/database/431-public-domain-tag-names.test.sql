-- Database tests for the public-domain tag's names (AUDIT-4; live vs design audit, 28 Nov 2026).
-- What it proves:
-- - name_public_domain_tag() gives the "domeniu public" tag the English name "public domain" and
--   the Romanian name "domeniu public", so English pages read it in English;
-- - running it again adds nothing (safe to repeat);
-- - with no such tag it does nothing;
-- - a signed-in member can't run it (denied: only migrations and tests do).
-- No new table or policy: the names are read through tag_names_select_public as before.
-- Personas: adult_writer (…01) for the denied call.
-- Test data: the tag itself, made here, since the local seed has no classics' tags.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- Step 1: with no public-domain tag yet, the function adds nothing.
delete from public.tag_names where tag_id in (
  select id from public.tags where normalised_name in ('domeniu public', 'public domain'));
delete from public.story_tags where tag_id in (
  select id from public.tags where normalised_name in ('domeniu public', 'public domain'));
delete from public.tags where normalised_name in ('domeniu public', 'public domain');
select is(public.name_public_domain_tag(), 0, 'with no public-domain tag, nothing is named');

-- Step 2: the tag as the demo classics made it, stored in Romanian.
insert into public.tags (name, normalised_name, status)
values ('domeniu public', public.normalise_tag('domeniu public'), 'approved');

select is(public.name_public_domain_tag(), 2, 'the tag gets two names, one per interface language');

select is(
  (select tag_names.name from public.tag_names join public.tags on tags.id = tag_names.tag_id
   where tags.normalised_name = 'domeniu public' and tag_names.language_code = 'en'),
  'public domain',
  'English readers see "public domain"');

select is(public.name_public_domain_tag(), 0, 'running it again adds nothing');

-- Step 3: a signed-in member is refused.
select set_config('role', 'authenticated', true),
       set_config('request.jwt.claims',
         '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.name_public_domain_tag()', '42501', null,
  'a signed-in member can''t run it');

select * from finish();
rollback;
