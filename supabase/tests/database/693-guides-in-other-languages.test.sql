-- Database tests for the writing guides in the site's other languages (story S1-E18-17).
-- What it proves:
-- - a translated guide is on its page in its own language from the day of the release, also when the
--   newest English text only starts on a later day;
-- - every translated guide passes the checks Publish runs and has every text of the English guide on
--   show and of the one still to come;
-- - the English guide on writer's block says how many kinds of stuck it lists, and the one
--   on chapter endings has its corrected sentence;
-- - the guide areas and the author's lines are in every language, Romanian too;
-- - a guide's settings (picks, related, review day, an area's icon) never hide a translation, and a
--   missing text still does.
-- Who runs it: CI's database job. What it checks: migration s1_e18_17_guides_in_other_languages and
-- public.cms_is_fully_translated().
-- Personas: none. Test data: made-up content passed to the function; nothing is saved.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

/* ---------- The guides on the site ---------- */

-- The newest version of every guide in a language other than English. Two guides of
-- 2026 have an older Romanian text than their new English one, so they are not counted here.
create temporary table translated_guides on commit drop as
select distinct on (versions.entry_key, versions.language_code)
  versions.entry_key, versions.language_code, versions.content, versions as version_row
from public.cms_versions as versions
where versions.content_kind = 'guide' and versions.status = 'published'
  and versions.market_code is null and versions.language_code <> 'en'
  and versions.entry_key not in ('show-then-tell', 'keeping-the-work-yours')
order by versions.entry_key, versions.language_code, versions.show_from desc, versions.published_at desc;

select cmp_ok((select count(*) from translated_guides), '>', 0::bigint,
  'there are guides in the other languages');

select is(
  (select string_agg(entry_key || ' ' || language_code || ' '
     || array_to_string(public.cms_content_problems(version_row), ' '), ', ')
   from translated_guides
   where cardinality(public.cms_content_problems(version_row)) > 0),
  null, 'staff could publish each one as it is');

select is(
  (select string_agg(distinct translated.entry_key || ' ' || translated.language_code, ', ')
   from translated_guides as translated
   join public.cms_versions as english
     on english.content_kind = 'guide' and english.entry_key = translated.entry_key
     and english.language_code = 'en' and english.status = 'published'
     and not english.is_removal
   where not public.cms_is_fully_translated(translated.content, english.content)),
  null, 'each one has every text of the English guide on show and of the one to come');

select is(
  (select string_agg(translated.entry_key || ' ' || translated.language_code, ', ')
   from translated_guides as translated
   where (translated.version_row).show_from <= public.romania_today() and not exists (
     select 1
     from public.website_content('guide', null, translated.language_code) as shown
     where shown.entry_key = translated.entry_key
       and shown.language_code = translated.language_code
       and shown.content ->> 'title' = translated.content ->> 'title')),
  null, 'a reader gets each one in its own language today');

select is(
  (select string_agg(translated.entry_key || ' ' || translated.language_code, ', ')
   from translated_guides as translated
   where (translated.version_row).show_from < (
     select min(english.show_from) from public.cms_versions as english
     where english.content_kind = 'guide' and english.entry_key = translated.entry_key
       and english.language_code = 'en' and english.status = 'published')),
  null, 'and none is on the site before the English guide is');

select is(
  (select string_agg(english.entry_key || ' ' || languages.language_code, ', ')
   from public.cms_live_versions('guide_area') as english
   cross join unnest(array['ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'])
     as languages (language_code)
   where english.language_code = 'en' and not exists (
     select 1 from public.website_content('guide_area', null, languages.language_code) as shown
     where shown.entry_key = english.entry_key
       and shown.language_code = languages.language_code)),
  null, 'the Guides page and its areas are in every language, Romanian too');

select is(
  (select string_agg(languages.language_code, ', ')
   from unnest(array['ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'])
     as languages (language_code)
   where not exists (
     select 1 from public.website_content('guide_author', null, languages.language_code) as shown
     where shown.entry_key = 'robert' and shown.language_code = languages.language_code
       and shown.content ->> 'name' = 'Robert')),
  null, 'and so are the author''s lines, with the name as it is');

select is(
  (select versions.content ->> 'subtitle' from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.entry_key = 'beating-writers-block'
     and versions.language_code = 'en' and versions.status = 'published'
   order by versions.show_from desc, versions.published_at desc limit 1),
  'Five kinds of stuck, how Mary Shelley got out of hers, a scene restarted step by step and a ten-minute way back in.',
  'the newest English guide on writer''s block counts as many kinds of stuck as it lists');

select ok(
  (select strpos(versions.content #>> '{steps,3,body}', 'The day ends for us too, and we can sleep') > 0
   from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.language_code = 'en'
     and versions.entry_key = 'hooks-at-the-end-of-a-chapter' and versions.status = 'published'
   order by versions.show_from desc, versions.published_at desc limit 1),
  'the newest English guide on chapter endings has the corrected sentence about the boy');

select ok(
  (select strpos(versions.content #>> '{steps,3,body}', 'She left the papers there because') > 0
   from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.language_code = 'en'
     and versions.entry_key = 'planning-without-a-plan' and versions.status = 'published'
   order by versions.show_from desc, versions.published_at desc limit 1),
  'the newest English guide on planning has the corrected sentence about the bell');

select ok(
  (select strpos(versions.content #>> '{steps,3,body}', 'you will think that you failed on exactly those two days, and without Wednesday there would have been no Thursday.') > 0
   from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.language_code = 'en'
     and versions.entry_key = 'keeping-a-writing-habit' and versions.status = 'published'
   order by versions.show_from desc, versions.published_at desc limit 1),
  'the newest English guide on the writing habit has the clearer sentence about Wednesday');

select ok(
  (select strpos(versions.content #>> '{steps,6,body}', 'Go to Settings, then Reading and look, and find "Writing days".') > 0
   from public.cms_versions as versions
   where versions.content_kind = 'guide' and versions.language_code = 'en'
     and versions.entry_key = 'keeping-a-writing-habit' and versions.status = 'published'
   order by versions.show_from desc, versions.published_at desc limit 1),
  'the newest English guide on the writing habit names the settings page as the site does');

/* ---------- Settings are not words to translate ---------- */

select ok(
  public.cms_is_fully_translated(
    '{"title": "Titel", "summary": "Kort", "order": 1}',
    '{"title": "Title", "summary": "Short", "order": 1, "picks": ["home"],
      "related": ["another-guide"], "reviewBy": "2027-06-01", "icon": "book"}'),
  'picking an English guide for the home page does not hide its translation');

select ok(
  not public.cms_is_fully_translated(
    '{"title": "Titel", "order": 1}',
    '{"title": "Title", "summary": "Short", "order": 1, "picks": ["home"]}'),
  'a guide with a missing text still falls back to English');

select ok(
  not public.cms_is_fully_translated(
    '{"title": "Titel", "summary": "Kort", "order": 1, "steps": [{"heading": "Ett"}]}',
    '{"title": "Title", "summary": "Short", "order": 1,
      "steps": [{"heading": "One"}, {"heading": "Two"}]}'),
  'and so does a guide with a step less');

select ok(
  not public.cms_is_fully_translated('{"title": "Titel"}', '{"title": "Title", "related": ["a"]}'),
  'a field with one of those names on another kind of page still counts');

select ok(
  not public.cms_is_fully_translated('{"title": "Titel", "order": 1}',
    '{"title": "Title", "order": 1, "picks": ["home"]}'),
  'and so does one on a page with an order but no card line');

select * from finish();
rollback;
