-- Database test for COPY-SKILLS-2 (Robert, 18 Dec 2026, 21:30 UTC: the public answers rewritten as
-- short passages that can be quoted on their own).
-- Covers: a landing page answer starts with the answer and names the product, the /c/plans
-- version from 1 Feb 2027 drops the offer sentence, the first /c/write card reads "Under one pen
-- name", and the Pro and Premium FAQ answer no longer promises offline chapters.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101257_copy_skills_2_quotable_answers.sql.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- Step 1: /c/read says that reading is free in a self-contained sentence (new page, S1-E11-94).
select ok(
  (select live.content::text like '%Every classic and every story on {{productName}} is free to read.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'read'),
  'the /c/read answer about reading names the product and stands on its own');

-- Step 2: /c/write's first card says "Under one pen name." in English and Romanian.
select ok(
  (select live.content::text like '%Under one pen name. Other members can''t see a draft.%'
      and live.content::text like '%Sub un singur pseudonim. Ceilalți membri nu pot vedea o ciornă.%'
   from public.landing_pages pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'write'),
  'the first /c/write card reads "Under one pen name" in both languages');

-- Step 3: the /c/plans version from 1 Feb 2027 answers without the offer sentence. S1-E20-14 wrote a
-- later version, whose answer names who already joined; test 732 checks that one.
select ok(
  (select bool_or(versions.content::text like '%Each member stays on Free or picks a plan."%'
      and versions.content::text not like '%31 January 2027%')
   from public.landing_page_versions versions
   join public.landing_pages pages on pages.id = versions.page_id
   where pages.slug = 'plans' and versions.show_from = date '2027-02-01'),
  'the /c/plans version from 1 Feb 2027 keeps the questions without the offer');

-- Step 4: "What do Pro and Premium add?" no longer promises offline chapters before the apps.
set local role anon;
select ok(
  (select live.content ->> 'answer' like '%Offline reading comes with the apps.%'
     and live.content ->> 'answer' not like '%chapters saved for offline%'
   from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'pro-and-premium'),
  'the Pro and Premium answer says offline reading comes with the apps');
reset role;

select * from finish();
rollback;
