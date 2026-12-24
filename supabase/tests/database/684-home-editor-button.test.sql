-- Database test for the Romanian button under the home page's small editor (story S1-E11-103;
-- migration 20270205101524_s1_e11_103_home_editor_button).
-- What it proves: the live Romanian home page has the new words and still passes the checks that
-- Publish runs, so staff can edit it without a fix first; the English button stays as it was.
-- Who runs it: CI's database job. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(3);

select is(
  (select live.content #>> '{storyParts,write,button}'
   from public.cms_live_versions('home_page') as live
   where live.language_code = 'ro' and live.market_code is null),
  'Păstrează textul: cont gratuit', 'the Romanian button says what it keeps');
select is(
  (select public.cms_content_problems(live) from public.cms_live_versions('home_page') as live
   where live.language_code = 'ro' and live.market_code is null),
  '{}'::text[], 'the page still passes the checks Publish runs');
select is(
  (select live.content #>> '{storyParts,write,button}'
   from public.cms_live_versions('home_page') as live
   where live.language_code = 'en' and live.market_code is null),
  'Keep it: join free', 'the English button stays as it was');

select * from finish();
rollback;
