-- Database tests for the guides an empty Write page lists (board D04, user story 5.4; migrations
-- books_d04_first_story_guides and guides6_launch_guides; CLAUDE.md rule 4).
-- What it proves (GUIDES-6 criterion 1: the three first-story pages become Start guides):
-- - the three first-story help pages are no longer live, for a visitor in either language, but
--   their earlier versions are kept for Restore;
-- - two of the three Start guides that replaced them are live, and the third is part of "Show,
--   don't tell" (S1-E11-69); these three are picked for the Write page, each with the one line it
--   shows;
-- - the Romanian guides use ș and ț with a comma below, never a cedilla.
-- Personas: adult_writer (…01). Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

select is(
  (select count(*) from public.cms_versions
   where content_kind = 'help_page' and entry_key like 'first-story-%' and status = 'published'
     and not is_removal),
  6::bigint, 'the first-story help pages keep their English and Romanian versions for Restore');

select is(
  (select count(*) from public.cms_versions
   where content_kind = 'guide' and language_code = 'ro'
     and entry_key in ('your-first-chapter', 'show-then-tell', 'keeping-the-work-yours')
     and content::text ~ '[şţŞŢ]'),
  0::bigint, 'the Romanian guides use ș and ț with a comma below, never a cedilla');

-- A signed-out visitor no longer finds the help pages, in either language.
set local role anon;
select is(
  (select count(*) from public.website_content('help_page', 'RO', 'en') as live
   where live.entry_key like 'first-story-%')
  + (select count(*) from public.website_content('help_page', 'RO', 'ro') as live
     where live.entry_key like 'first-story-%'),
  0::bigint, 'the first-story help pages are taken down');

-- The guides picked for the Write page, the ones in Start first.
select is(
  (select array_agg(live.entry_key
     order by live.content ->> 'area' desc, (live.content ->> 'order')::integer)
   from public.published_guides('RO', 'en') as live
   where live.content -> 'picks' ? 'write'),
  array['your-first-chapter', 'keeping-the-work-yours', 'show-and-tell'],
  'a visitor reads the three guides picked for the Write page');
select is(
  (select count(*) from public.published_guides('RO', 'en') as live
   where live.content -> 'picks' ? 'write' and coalesce(live.content ->> 'summary', '') = ''),
  0::bigint, 'each has the one line the Write page shows');
reset role;

-- A writer reading in Romanian gets the three guides too. Romanian shows where its text has every
-- part of the English one; from the day a longer English text starts (S1-E11-67), that guide shows
-- in English until its translation is done (LOCALISE-2), so the language isn't counted here.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  (select count(*) from public.published_guides('RO', 'ro') as live
   where live.content -> 'picks' ? 'write'),
  3::bigint, 'a writer reading in Romanian gets the three guides');
reset role;

select * from finish();
rollback;
