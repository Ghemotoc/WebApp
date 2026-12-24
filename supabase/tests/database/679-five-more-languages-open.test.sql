-- Database tests for the opening of German, French, Spanish, Italian and Portuguese (story S1-E18-22).
-- What it proves:
-- - the languages are open, with a name for every tag, genre and mood and checked report texts;
-- - a visitor is offered them, and search engines hear about their addresses;
-- - the audit log says that a release did it, not a member of staff;
-- - staff can close one of them and open it again on Settings, with the same checks.
-- Who runs it: CI's database job. What it checks: migration 20270205101511.
-- Personas: admin (…09). Test data: none of its own.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

/* ---------- The languages ---------- */

select is(
  (select count(*)::integer from public.languages
   where code in ('de', 'fr', 'es', 'it', 'pt') and is_interface and status = 'open' and are_report_texts_checked), 5,
  'every language of this group is open and its report texts are checked');
select is_empty(
  $$ select language_code, missing.kind, missing.english
     from unnest(array['de', 'fr', 'es', 'it', 'pt']) as language_code, public.names_missing_in(language_code) as missing $$,
  'no tag, genre or mood lacks a name in them');
select is(
  (select count(*)::integer from public.tag_names
   where language_code in ('de', 'fr', 'es', 'it', 'pt') and tag_id = public.tag_for_name('Coming of age')), 5,
  'a tag that the first lists left out has its name in each');

/* ---------- What a visitor and a search engine get ---------- */

set local role anon;
select is(
  (select count(*)::integer from public.story_language_choices() where code in ('de', 'fr', 'es', 'it', 'pt') and is_open), 5,
  'a visitor can choose each of them');
reset role;
select ok(
  (select listed_languages @> array['de', 'fr', 'es', 'it', 'pt'] from public.website_places() where country_code = 'RO'),
  'search engines hear about each of them');
select ok(exists (select 1 from public.sitemap_entries() where path = '/ro/de/help'),
  'the sitemap lists the help centre in German');

/* ---------- Who did it ---------- */

select is(
  (select count(*)::integer from public.audit_log
   where actor = 'system' and action in ('settings.language_status', 'settings.language_report_texts')
     and target_id in ('de', 'fr', 'es', 'it', 'pt') and reason like 'S1-E18-22:%'), 10,
  'the audit log names the release twice for each language: texts checked, language opened');

/* ---------- Staff can still close one ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_language_status('de', 'closed'), 'closed'::public.language_status,
  'an admin closes German on Settings');
reset role;
select ok(not (select listed_languages @> array['de'] from public.website_places() where country_code = 'RO'),
  'and search engines stop hearing about it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_language_status('de', 'open'), 'open'::public.language_status,
  'the Settings page finds nothing missing and opens it again');
reset role;

select * from finish();
rollback;
