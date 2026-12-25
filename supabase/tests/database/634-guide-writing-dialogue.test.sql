-- Database tests for the new text of the guide "Writing dialogue" (story S1-E11-64; migration
-- s1_e11_60_guides_and_teachers_data).
-- What it proves: the earlier text shows until 2027-01-01 begins in Romania and the new one from then
-- on, at the same address, with the same staff pick; the new text passes the checks Publish runs;
-- and its related guides are live.
-- How it reads two days: romania_today() is replaced inside this test and rolled back with it, so
-- the test gives the same answer on any day it runs. The other guides start on the day a database
-- is built, so step 0 moves them back first.
-- Personas: none. Test data: none.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

/* ---------- 0. The first day, and the other guides there already ---------- */

-- The new text is the version whose first step is the new one.
create temporary table new_text as
select versions.id, versions.show_from from public.cms_versions as versions
where versions.content_kind = 'guide' and versions.entry_key = 'writing-dialogue'
  and versions.content -> 'steps' -> 0 ->> 'heading' = 'Watch it work: a wife, a husband and a rich neighbor';

select is(
  (select max(new_text.show_from) from new_text),
  (select greatest(date '2027-01-01', max(versions.show_from)) from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.entry_key = 'writing-dialogue'
     and versions.id not in (select new_text.id from new_text)),
  'the new text starts on 2027-01-01, or on the day a later database was built');

update public.cms_versions as versions
set show_from = case when versions.id in (select new_text.id from new_text)
                     then date '2027-01-01' else date '2026-12-01' end
where versions.content_kind in ('guide', 'guide_area', 'guide_author');

/* ---------- 1. The day before ---------- */

create or replace function public.romania_today() returns date
language sql stable set search_path = '' as $$ select date '2026-12-31' $$;

select is(
  (select live.content -> 'steps' -> 0 ->> 'heading' from public.cms_live_versions('guide') as live
   where live.entry_key = 'writing-dialogue' and live.language_code = 'en'),
  'Let people avoid the point.',
  'the day before, readers still see the earlier text');

/* ---------- 2. The day itself ---------- */

create or replace function public.romania_today() returns date
language sql stable set search_path = '' as $$ select date '2027-01-01' $$;

select results_eq(
  $$ select live.content ->> 'title', live.content -> 'steps' -> 0 ->> 'heading',
            live.content ->> 'area'
     from public.cms_live_versions('guide') as live
     where live.entry_key = 'writing-dialogue' and live.language_code = 'en' $$,
  $$ values ('How to write dialogue', 'Watch it work: a wife, a husband and a rich neighbor', 'scenes-and-structure') $$,
  'from its day, readers see the new text at the same address');

select is(
  (select live.content -> 'picks' from public.cms_live_versions('guide') as live
   where live.entry_key = 'writing-dialogue' and live.language_code = 'en'),
  '["home"]'::jsonb, 'the guide keeps the place staff picked for it');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   where live.entry_key = 'writing-dialogue' and live.language_code = 'en'
     and cardinality(public.cms_content_problems(live)) > 0),
  0::bigint, 'the new text passes the checks Publish runs, its links included');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral jsonb_array_elements_text(live.content -> 'related') as related (entry_key)
   where live.entry_key = 'writing-dialogue' and live.language_code = 'en'
     and exists (select 1 from public.cms_live_versions('guide') as target
                 where target.entry_key = related.entry_key)),
  3::bigint, 'its three related guides are live on that day');

select ok(
  (select live.content::text like '%/s/pride-and-prejudice-6jefuv%' from public.cms_live_versions('guide') as live
   where live.entry_key = 'writing-dialogue' and live.language_code = 'en'),
  'the new text keeps its link to /s/pride-and-prejudice-6jefuv');

-- S1-E11-116 changed some lines, as a second version of the same day.
select ok(
  (select count(*) from new_text) between 1 and 2, 'the new text was added once, and its lines changed at most once');

select * from finish();
rollback;
