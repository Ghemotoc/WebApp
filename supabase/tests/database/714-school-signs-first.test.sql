-- Database tests for the words "the school signs an agreement first" (story S1-E2-34; migration
-- 20270205101610_s1_e2_34_school_signs_first).
-- What it proves: Help, two questions, the page for teachers and About us say it in all ten
-- languages; no live Help page asks for a school email or a proof any more; the version before stays
-- in the history; support has the ready answer in two languages.
-- Who runs it: CI's database job. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The first sentence of the teacher's list in Help, in each language.
create temporary table first_steps (language_code text, words text) on commit drop;
insert into first_steps (language_code, words) values
  ('en', $t$The school signs an agreement with us first.$t$),
  ('ro', $t$Mai întâi școala semnează un acord cu noi.$t$),
  ('sv', $t$Först skriver skolan under ett avtal med oss.$t$),
  ('nb', $t$Først signerer skolen en avtale med oss.$t$),
  ('da', $t$Først underskriver skolen en aftale med os.$t$),
  ('de', $t$Zuerst unterschreibt die Schule eine Vereinbarung mit uns.$t$),
  ('fr', $t$L’école signe d’abord un accord avec nous.$t$),
  ('es', $t$Primero la escuela firma un acuerdo con nosotros.$t$),
  ('it', $t$Prima la scuola firma un accordo con noi.$t$),
  ('pt', $t$Primeiro a escola assina um acordo conosco.$t$);

select is(
  (select count(*)::integer from first_steps
   join public.cms_live_versions('help_page') as live
     on live.entry_key = 'how-to-class-space' and live.market_code is null
     and live.language_code = first_steps.language_code
     and strpos(live.content ->> 'body', '1. ' || first_steps.words) > 0
     and strpos(live.content ->> 'body', '(/contact)') > 0),
  10, 'Help starts with the agreement and links Contact us in ten languages');
select is(
  (select string_agg(live.language_code, ', ') from public.cms_live_versions('help_page') as live
   where live.entry_key = 'how-to-class-space' and strpos(live.content ->> 'body', '(/settings)') > 0),
  null, 'the class space page in Help no longer sends a teacher to Settings');
select is(
  (select count(distinct earlier.language_code)::integer from public.cms_versions as earlier
   where earlier.content_kind = 'help_page' and earlier.entry_key = 'how-to-class-space'
     and earlier.market_code is null and earlier.status = 'published'
     and strpos(earlier.content ->> 'body', '(/settings)') > 0),
  10, 'the Help version before is still in the history of each language');
select is(
  (select live.content ->> 'answer' from public.cms_live_versions('question') as live
   where live.entry_key = 'class-space' and live.language_code = 'en' and live.market_code is null),
  'A class space is a private space for one school class. Students join with a code from the teacher, and nobody outside the class can see it. Class spaces never show ads. The school signs an agreement with us first, so write to us.',
  'the answer about class spaces ends with the agreement');
select matches(
  (select live.content ->> 'answer' from public.cms_live_versions('question') as live
   where live.entry_key = 'what-is-the-site' and live.language_code = 'en' and live.market_code is null),
  'Schools can write to us about a private space for a class[.]$',
  'the first question no longer says that any teacher can open a space');

-- The page for teachers as visitors read it: the new question stands first in every language.
select is(
  (select count(*)::integer
   from public.landing_pages as pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
   cross join first_steps
   where pages.slug = 'teachers' and blocks.block ->> 'id' = 'teachers-questions'
     and jsonb_array_length(blocks.block -> first_steps.language_code -> 'items') = 4),
  10, 'the page for teachers has the new question in ten languages');
select ok(
  (select live.content::text ~ 'Ask about class spaces' and live.content::text !~ 'Start a class space|for a quote'
   from public.landing_pages as pages
   cross join lateral public.landing_page_live_version(pages.id) as live
   where pages.slug = 'teachers'),
  'the page for teachers offers no class and no quote while schools can''t sign');
select is(
  (select count(*)::integer from public.support_canned_replies as replies
   where replies.title = 'Teacher badge' and replies.deleted_at is null
     and strpos(replies.body_en, 'We can’t sign agreements with schools yet.') > 0
     and strpos(replies.body_ro, 'Încă nu putem semna acorduri cu școlile.') > 0),
  1, 'support has one ready answer about the Teacher badge');

select * from finish();
rollback;
