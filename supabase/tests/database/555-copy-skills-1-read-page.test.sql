-- Database test for COPY-SKILLS-1 (Robert, 18 Dec 2026: a skills review of the live public copy).
-- Covers: on /c/read the "Made for a short ride" cards no longer repeat their titles, and the
-- classics block says each classic is checked against its source, in English and Romanian.
-- Who runs it: CI's database job. What it checks: the version written by
-- 20270205101236_copy_skills_1_public_copy.sql.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

-- Step 1: the first card's body says what happens tomorrow, in English.
select is(
  (select live.content #>> '{blocks}' like '%Open it tomorrow at that line.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  true,
  'the first card on /c/read says the chapter opens at the same line tomorrow');

-- Step 2: the old repeating bodies are gone in both languages.
select is(
  (select live.content #>> '{blocks}' like any (array['%It waits at the same line.%', '%Te așteaptă la același rând.%', '%New chapters wait for you.%'])
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  false,
  'no card body on /c/read repeats its title');

-- Step 3: the Romanian classics block says each classic is checked against its source.
select is(
  (select live.content #>> '{blocks}' like '%fiecare verificat cuvânt cu cuvânt cu sursa.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  true,
  'the Romanian classics block on /c/read says each classic is checked against its source');

select * from finish();
rollback;
