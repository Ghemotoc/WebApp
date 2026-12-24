-- Database tests for the new texts of seventeen writing guides (stories S1-E11-67, S1-E11-68 and
-- S1-E11-70 to S1-E11-84; migration s1_e11_67_seventeen_guides).
-- What it proves: each guide keeps its earlier text until its own Friday begins in Romania and shows
-- the new one from then on, in the same area and with the places staff picked; every new text passes
-- the checks Publish runs, its links included; its related guides are live; and the poems keep the
-- two spaces that break their lines.
-- How it reads many days: romania_today() is replaced inside this test by a day the test sets, and
-- rolled back with it, so the answer is the same on any day it runs. The guides start on the day a
-- database is built, so step 0 moves the earlier texts back first.
-- Personas: none. Test data: none.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

/* ---------- 0. The seventeen guides, their days and their new texts ---------- */

create temporary table expected_guides (entry_key text, first_day date, first_heading text);
insert into expected_guides values
  ('writing-your-first-poem', '2027-01-15', 'Watch a poem work: a spider and a big question'),
  ('making-characters-people-care-about', '2027-01-22',
   'Take a famous character apart: Anne Shirley'),
  ('your-first-chapter', '2027-02-05', 'Take a first chapter apart: Treasure Island'),
  ('story-structure-in-three-parts', '2027-02-12',
   'See the three acts in The Wonderful Wizard of Oz'),
  ('beating-writers-block', '2027-02-19', 'What causes writer''s block? Find your kind of stuck'),
  ('finding-a-story-idea', '2027-02-26', 'Where one famous idea came from: a painted map'),
  ('endings-that-land', '2027-03-05', 'Five kinds of story endings, with a classic for each'),
  ('writing-in-chapters', '2027-03-12', 'How long should a chapter be?'),
  ('hooks-at-the-end-of-a-chapter', '2027-03-19', 'Seven chapter endings from famous books'),
  ('point-of-view', '2027-03-26', 'First person point of view: "I"'),
  ('writing-villains', '2027-04-02', 'What makes a good villain? Long John Silver'),
  ('goals-conflict-and-stakes', '2027-04-09', 'Goal, conflict and stakes in one famous story'),
  ('planning-without-a-plan', '2027-04-16', 'Treasure Island began with a map'),
  ('editing-your-own-draft', '2027-04-23', 'Jane Austen threw away an ending'),
  ('giving-and-getting-feedback', '2027-04-30', 'What Chekhov wrote to a younger writer'),
  ('keeping-a-writing-habit', '2027-05-07',
   'Anthony Trollope''s writing routine: a watch and a cup of coffee'),
  ('keeping-the-work-yours', '2027-05-14',
   'Copyright and A Christmas Carol: what happened to Dickens');

-- A guide's new text is the version whose first step has the new heading; a corrected line makes one
-- more version of it (S1-E18-17, third group), so the newest one counts.
create temporary table new_texts as
select distinct on (expected.entry_key) expected.entry_key, expected.first_day, versions.id, versions.show_from, versions.content
from expected_guides as expected
join public.cms_versions as versions
  on versions.content_kind = 'guide' and versions.entry_key = expected.entry_key
  and versions.language_code = 'en'
  and versions.content -> 'steps' -> 0 ->> 'heading' = expected.first_heading
order by expected.entry_key, versions.published_at desc;

select is((select count(*) from new_texts), 17::bigint, 'each of the seventeen new texts is there');

select is(
  (select count(*) from expected_guides where extract(isodow from first_day) <> 5),
  0::bigint, 'every new text starts on a Friday');

select is(
  (select array_agg(new_texts.entry_key) from new_texts
   where new_texts.show_from <> greatest(new_texts.first_day,
     (select max(versions.show_from) from public.cms_versions as versions
      where versions.content_kind = 'guide' and versions.entry_key = new_texts.entry_key
        and versions.language_code = 'en' and versions.id <> new_texts.id))),
  null, 'each new text starts on its own day, or on the day a later database was built');

-- Every version of a new text gets that text's own day; every other guide text goes back to a day
-- before the first Friday.
update public.cms_versions as versions
set show_from = coalesce(
  (select expected.first_day from expected_guides as expected
   where versions.language_code = 'en' and versions.entry_key = expected.entry_key
     and versions.content -> 'steps' -> 0 ->> 'heading' = expected.first_heading),
  date '2026-12-01')
where versions.content_kind in ('guide', 'guide_area', 'guide_author');

create or replace function public.romania_today() returns date
language sql stable set search_path = '' as $$ select current_setting('test.today')::date $$;

/*
 * pg_temp.live_on: the content of a guide's live English version on a given day.
 * Inputs: the guide's address and the day. Returns null when no version is live.
 */
create function pg_temp.live_on(guide_key text, wanted_day date) returns jsonb
language plpgsql as $$
begin
  perform set_config('test.today', wanted_day::text, true);
  return (select live.content from public.cms_live_versions('guide') as live
          where live.entry_key = guide_key and live.language_code = 'en');
end;
$$;

create temporary table around_the_day as
select expected.entry_key, expected.first_heading,
  pg_temp.live_on(expected.entry_key, expected.first_day - 1) as day_before,
  pg_temp.live_on(expected.entry_key, expected.first_day) as day_itself
from expected_guides as expected;

/* ---------- 1. The day before and the day itself ---------- */

select is(
  (select array_agg(entry_key) from around_the_day
   where day_before is null or day_before -> 'steps' -> 0 ->> 'heading' = first_heading),
  null, 'the day before, readers still see the earlier text');

select is(
  (select array_agg(entry_key) from around_the_day
   where day_itself -> 'steps' -> 0 ->> 'heading' is distinct from first_heading),
  null, 'from its Friday, each guide shows the new text');

select is(
  (select array_agg(entry_key) from around_the_day
   where day_itself ->> 'area' is distinct from day_before ->> 'area'
      or day_itself ->> 'order' is distinct from day_before ->> 'order'),
  null, 'each guide keeps its area, so its address stays the same, and its place in the area');

select is(
  (select array_agg(entry_key) from around_the_day
   where day_itself -> 'picks' is distinct from coalesce(day_before -> 'picks', '[]'::jsonb)),
  null, 'each guide keeps the places staff picked for it');

/* ---------- 2. The texts themselves ---------- */

select set_config('test.today', '2027-05-14', true);

select is(
  (select array_agg(live.entry_key) from public.cms_live_versions('guide') as live
   join new_texts on new_texts.id = live.id
   where cardinality(public.cms_content_problems(live)) > 0),
  null, 'every new text passes the checks Publish runs, its links included');

select is(
  (select array_agg(new_texts.entry_key || ' > ' || related.entry_key) from new_texts
   cross join lateral jsonb_array_elements_text(new_texts.content -> 'related') as related (entry_key)
   where not exists (select 1 from public.cms_live_versions('guide') as target
                     where target.entry_key = related.entry_key)),
  null, 'every related guide is live');

-- Markdown breaks a line of a poem only when two spaces end it, and an editor can strip them.
select ok(
  (select count(*) >= 29 from new_texts
   cross join lateral regexp_matches(new_texts.content::text, '  \\n', 'g')
   where new_texts.entry_key = 'writing-your-first-poem'),
  'the poems keep the two spaces at the end of their lines');

select is(
  (select array_agg(new_texts.entry_key) from new_texts
   where new_texts.content::text like '%/c/writing-prompts%'
      or new_texts.content::text like '%show-then-tell%'),
  null, 'no text links to a page that is not live yet or to the guide that moves in January');

select * from finish();
rollback;
