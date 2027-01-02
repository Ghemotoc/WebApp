-- Database test for a writing guide whose English text is newer than its translations (S1-E11-122).
-- What it proves: each language keeps its own guide when a longer English one goes live, a language
-- without a translation still shows the English one, a new translation takes the old one's place, and a
-- new translation with a part missing still gives way to English. A draft, and a text whose day hasn't
-- come, never show in any language (asked by Quinn, TECHNOLOGY, 2 January 2027).
-- Who runs it: CI's database job. What it checks: migration s1_e11_122_guides_keep_their_translation.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- What a reader of each language gets for one guide.
create function pg_temp.guide_in(wanted_language text) returns table (shown_language text, title text)
language sql as $$
  select live.language_code, live.content ->> 'title'
  from public.website_content('guide', null, wanted_language) as live
  where live.entry_key = 'beating-writers-block';
$$;
create temporary table titles_before on commit drop as
select codes.code, shown.title
from unnest(array['ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as codes (code)
cross join lateral pg_temp.guide_in(codes.code) as shown
where shown.shown_language = codes.code;
select is((select count(*)::integer from titles_before), 9, 'the guide starts in nine languages beside English');

-- A longer English guide goes live: one more step, which no translation has.
insert into public.cms_versions (content_kind, entry_key, language_code, content, status, show_from, published_at)
select 'guide', english.entry_key, 'en',
  jsonb_set(
    english.content || '{"title": "A longer English guide"}',
    '{steps}', english.content -> 'steps' || jsonb_build_array(english.content -> 'steps' -> 0)),
  'published', public.romania_today(), clock_timestamp()
from public.website_content('guide', null, 'en') as english
where english.entry_key = 'beating-writers-block';

select is((select title from pg_temp.guide_in('en')), 'A longer English guide', 'English shows the new text at once');
select is(
  (select string_agg(before.code, ', ') from titles_before as before
   where not exists (
     select 1 from pg_temp.guide_in(before.code) as shown
     where shown.shown_language = before.code and shown.title = before.title)),
  null, 'each of the nine languages keeps the guide text it had');
select is(
  (select shown_language from pg_temp.guide_in('pl')), 'en',
  'a language without a translation shows the English guide');

-- The new Swedish text goes live later.
insert into public.cms_versions (content_kind, entry_key, language_code, content, status, show_from, published_at)
select 'guide', swedish.entry_key, 'sv',
  jsonb_set(
    swedish.content || '{"title": "En ny svensk guide"}',
    '{steps}', swedish.content -> 'steps' || jsonb_build_array(swedish.content -> 'steps' -> 0)),
  'published', public.romania_today(), clock_timestamp()
from public.website_content('guide', null, 'sv') as swedish
where swedish.entry_key = 'beating-writers-block';
select is((select title from pg_temp.guide_in('sv')), 'En ny svensk guide', 'a new translation takes the place of the old one');

-- A German text published after the longer English guide, without its last step, isn't complete.
insert into public.cms_versions (content_kind, entry_key, language_code, content, status, show_from, published_at)
select 'guide', german.entry_key, 'de', german.content || '{"title": "Nur halb fertig"}',
  'published', public.romania_today(), clock_timestamp()
from public.website_content('guide', null, 'de') as german
where german.entry_key = 'beating-writers-block';
select is((select shown_language from pg_temp.guide_in('de')), 'en', 'a new translation with a part missing shows in English');

-- A draft and a text for tomorrow, in every language.
insert into public.cms_versions (content_kind, entry_key, language_code, content, status, show_from, published_at)
select 'guide', english.entry_key, codes.code, english.content || jsonb_build_object('title', made.title),
  made.status, public.romania_today() + 1, case when made.status = 'published' then clock_timestamp() end
from public.website_content('guide', null, 'en') as english
cross join unnest(array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as codes (code)
cross join (values ('Only a draft', 'draft'), ('For tomorrow', 'published')) as made (title, status)
where english.entry_key = 'beating-writers-block';
select is(
  (select count(*)::integer from public.cms_versions
   where entry_key = 'beating-writers-block' and content ->> 'title' in ('Only a draft', 'For tomorrow')),
  20, 'a draft and a text for tomorrow wait in each of the ten languages');
select is(
  (select string_agg(codes.code || ' ' || shown.title, ', ')
   from unnest(array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt', 'pl']) as codes (code)
   cross join lateral pg_temp.guide_in(codes.code) as shown
   where shown.title in ('Only a draft', 'For tomorrow')),
  null, 'neither of them shows in any language');

select * from finish();
rollback;
