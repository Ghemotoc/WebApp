-- Database test for NOTICE-1 (Robert, 22 Dec 2026, 23:23 UTC): the site notice about the Privacy
-- notice is for signed-in members only.
-- Covers: the notice carries the audience the website checks, its words, link and place are kept,
-- and a notice with an audience still passes the checks of Publish in the editor.
-- Who runs it: CI's database job. What it checks: the row changed by migration
-- 20270205101317_notice1_privacy_notice_for_members.sql.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

select is(
  (select array_agg(distinct versions.content ->> 'audience') from public.cms_versions as versions
   where versions.content_kind = 'notice' and versions.entry_key like 'privacy-notice-%'),
  array['members'],
  'every notice about the Privacy notice is for members only');

select is(
  (select concat_ws(' ', versions.content ->> 'link', versions.content ->> 'showOn',
     versions.content -> 'texts' ->> 'en') from public.cms_versions as versions
   where versions.content_kind = 'notice' and versions.entry_key = 'privacy-notice-1-6'),
  '/legal/privacy all We updated the Privacy notice. We may now show how many members a country has, only for countries with five or more.',
  'the notice keeps its link, place and words');

select is(
  (select public.cms_content_problems(versions) from public.cms_versions as versions
   where versions.content_kind = 'notice' and versions.entry_key = 'privacy-notice-1-6'),
  array[]::text[],
  'a notice with an audience still passes the checks of Publish');

select * from finish();
rollback;
