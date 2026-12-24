/*
 * Migration: the Oz page and its campaign prompt open on 1 January 2027, not 4 January (S1-E11-111;
 * epic S1-E11).
 *
 * Why: the daily reading series starts on 1 January with The Wonderful Wizard of Oz (BUILD ORDER
 * thread, 24 Dec 2026, 21:40 UTC). Until 4 January, a viewer who follows it to the page would read
 * "page not found". The old day was only the first Monday of the year.
 * What it does:
 * - /c/retell-the-wonderful-wizard-of-oz shows from 1 January, Romanian time;
 * - its campaign prompt runs from 1 January. Its last day stays 28 February.
 * What it leaves alone: the weekly prompts, which still start on Monday 4 January, and a page or a
 * prompt that staff changed. Running it again changes nothing. No table or rule changes.
 * Who reads the result: src/features/landing-pages/ (the page) and src/features/hub/ (the prompt).
 */

-- Step 1: the page's first day. Only while the version the site loaded itself is the page's only one
-- and still waits for the old day; a page that staff changed or took down stays theirs.
update public.landing_page_versions as versions
set show_from = date '2027-01-01'
from public.landing_pages as pages
where pages.id = versions.page_id
  and pages.slug = 'retell-the-wonderful-wizard-of-oz'
  and pages.user_id is null and pages.archived_at is null
  and versions.user_id is null and versions.show_from = date '2027-01-04'
  and (select count(*) from public.landing_page_versions as others where others.page_id = pages.id) = 1;

-- Step 2: the prompt's first day. A prompt that staff edited has their name on it and stays. When
-- staff planned another campaign on 1, 2 or 3 January, the prompt keeps its day too, because two
-- campaigns can never share one.
update public.writing_prompts as prompts
set starts_on = date '2027-01-01'
where prompts.prompt_kind = 'campaign' and prompts.deleted_at is null
  and prompts.updated_by_user_id is null
  and prompts.campaign_slug = 'retell-the-wonderful-wizard-of-oz'
  and prompts.starts_on = date '2027-01-04'
  and not exists (
    select 1 from public.writing_prompts as others
    where others.prompt_kind = 'campaign' and others.deleted_at is null and others.id <> prompts.id
      and daterange(others.starts_on, others.ends_on, '[]') && daterange('2027-01-01', '2027-01-03', '[]'));
