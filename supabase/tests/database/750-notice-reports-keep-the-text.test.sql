-- Database test for the site notice that a report keeps a copy of the text (S1-E10-40).
-- Covers: the notice has its words in all ten languages, each short enough for the strip; it is for
-- members only and links to the Privacy notice; a member reads it in the language of the page; and it
-- comes before the switch keep_reported_text goes on.
-- Who runs it: CI's database job. What it checks: the row of migration
-- 20270205101653_s1_e10_40_notice_reports_keep_the_text.sql. The seed ends the notice, so this test
-- brings it back inside its own transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

update public.cms_versions set show_from = public.romania_today(), show_until = public.romania_today() + 30
where content_kind = 'notice' and entry_key = 'reports-keep-the-text';
create temporary table the_notice on commit drop as
  select * from public.cms_versions where content_kind = 'notice' and entry_key = 'reports-keep-the-text';

select is(
  (select count(*)::integer from the_notice, jsonb_each_text(the_notice.content -> 'texts') as words
   where words.key in ('en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt')
     and char_length(words.value) between 1 and 120),
  10, 'the notice has its words in ten languages, each at most 120 characters');
select is(
  (select concat_ws(' ', content ->> 'audience', content ->> 'link', content ->> 'showOn') from the_notice),
  'members /legal/privacy all', 'only members see it, on every page, with a link to the Privacy notice');
select is(
  (select public.cms_content_problems(versions) from public.cms_versions as versions
   where versions.content_kind = 'notice' and versions.entry_key = 'reports-keep-the-text'),
  array[]::text[], 'it passes the checks of Publish');
select is(
  (select content -> 'texts' ->> language_code from public.website_content('notice', 'RO', 'ro')
   where entry_key = 'reports-keep-the-text'),
  'Termeni noi și Notă de confidențialitate nouă: păstrăm o copie a textelor raportate.',
  'a Romanian page shows it in Romanian');
select is(
  (select is_enabled from public.feature_flags where key = 'keep_reported_text'), false,
  'no text is copied before members could read the notice');

select * from finish();
rollback;
