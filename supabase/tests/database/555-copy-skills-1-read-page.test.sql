-- Database test for COPY-SKILLS-1 (Robert, 18 Dec 2026: a skills review of the live public copy).
-- Covers: on /c/read the "Made for a short ride" cards no longer repeat their titles, and the
-- classics block says where each classic comes from, in English and Romanian.
-- Who runs it: CI's database job. What it checks: the version written by
-- 20270205101256_copy_skills_1_public_copy.sql, with the classics line of
-- S1-E11-87 and the page of S1-E11-94.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

-- Step 1: the page says what happens tomorrow, in English (the hero's words since S1-E11-94).
select is(
  (select live.content #>> '{blocks}' like '%Stop at any line. Pick up there tomorrow.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  true,
  '/c/read says the chapter opens at the same line tomorrow');

-- Step 2: the old repeating bodies are gone in both languages.
select is(
  (select live.content #>> '{blocks}' like any (array['%It waits at the same line.%', '%Te așteaptă la același rând.%', '%New chapters wait for you.%'])
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  false,
  'no card body on /c/read repeats its title');

-- Step 3: the Romanian classics block says that the source is named on each classic.
select is(
  (select live.content #>> '{blocks}' like '%fiecare cu sursa indicată.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  true,
  'the Romanian classics block on /c/read says that the source is named on each classic');

select * from finish();
rollback;
