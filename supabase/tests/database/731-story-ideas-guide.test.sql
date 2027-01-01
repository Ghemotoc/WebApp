-- Database test for the story ideas in the guide "How to come up with a story idea" (S1-E11-131).
-- What it proves: each of the ten languages shows the new text, with ideas for three kinds of story in
-- step 7; staff could publish each one; a translation has every text of the English guide; the link to
-- the writing prompts of S1-E21-04 is still there; and the search words name the kinds.
-- Who runs it: CI's database job. What it checks: migration s1_e11_131_story_ideas_guide.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- What visitors read now, one row for each language.
create temporary table shown_guides on commit drop as
select live.*, versions as version_row
from public.cms_live_versions('guide') as live
join public.cms_versions as versions on versions.id = live.id
where live.entry_key = 'finding-a-story-idea';

select is((select count(*)::integer from shown_guides), 10, 'the guide is on show in ten languages');
select is(
  (select string_agg(language_code, ', ') from shown_guides
   where jsonb_array_length(content -> 'steps') <> 10
     -- One classic for each kind; a language links to its own edition where the site has one.
     or regexp_count(content #>> '{steps,6,body}', '\]\(/s/[a-z0-9-]+\)') <> 3),
  null, 'step 7 has ideas for three kinds of story in every language');
select is(
  (select string_agg(language_code || ' ' || array_to_string(public.cms_content_problems(version_row), ' '), ', ')
   from shown_guides where cardinality(public.cms_content_problems(version_row)) > 0),
  null, 'staff could publish each one as it is');
select is(
  (select string_agg(translated.language_code, ', ') from shown_guides as translated
   join shown_guides as english on english.language_code = 'en'
   where translated.language_code <> 'en'
     and not public.cms_is_fully_translated(translated.content, english.content)),
  null, 'each translation has every text of the English guide');
select is(
  (select string_agg(language_code, ', ') from shown_guides
   where content #>> '{steps,7,body}' not like '%](/prompts)%'),
  null, 'step 8 still leads to the writing prompts');
select is(
  (select content #>> '{search,title}' from shown_guides where language_code = 'en'),
  'Story ideas: fantasy, romance and how to come up with yours', 'the search title names two of the kinds');
select is(
  (select count(distinct content ->> 'subtitle')::integer from shown_guides), 10,
  'the line under the title is written in each language');

select * from finish();
rollback;
