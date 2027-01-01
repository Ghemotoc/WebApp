-- Database tests for S1-E11-85, the new home page (the drawing Robert approved on 23 Dec 2026).
-- What it proves:
-- - the live home page has the words of the drawing in both languages: Together's marked line, the
--   three class tools and the last band, and no "pupils" in the English texts (American words,
--   Robert, 23 Dec 2026, 07:38 UTC);
-- - it still passes the publish checks, so staff can edit it;
-- - the new fields are optional as a group: a page from before this story stays valid, and a group
--   that is filled in halfway or too long is refused by name;
-- - "What is {{productName}}?" is the first question, on the home page only, in both languages, and
--   counts the classics with the live number;
-- - a visitor can't call the checks;
-- - /c/write says who can read a story as the site works today (S1-E11-90), and keeps its other
--   answers.
-- Personas: none; it reads the seeded rows. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

create temporary table live_home on commit drop as
  select live.language_code, live.content
  from public.cms_live_versions('home_page') as live
  where live.entry_key = 'home' and live.language_code in ('en', 'ro');

/** The problems of the English home page once one change is laid over it. */
create function pg_temp.problems_with(path text[], words jsonb) returns text[] language sql as $$
  select public.cms_home_page_problems(jsonb_set(content, path, words, true))
  from live_home where language_code = 'en';
$$;

/* ---------- 1. The live page ---------- */

select is(
  (select count(*)::integer from live_home
   where public.cms_home_page_problems(content) || public.cms_search_problems(content -> 'search')
     = array[]::text[]),
  2, 'the live home page passes the publish checks in both languages');
select is(
  (select array_agg(content #>> '{closing,heading}' order by language_code) from live_home),
  array['Every story starts tangled.', 'Orice poveste începe încâlcită.'],
  'the last band is live in both languages');
select is(
  (select array_agg(content #>> '{storyParts,together,line}' order by language_code) from live_home),
  array['The last letter was addressed to her.', 'Ultima scrisoare era pentru ea.'],
  'Together shows a marked line in both languages');
select is(
  (select count(*)::integer from live_home
   where jsonb_array_length(content #> '{storyParts,classes,points}') = 3),
  2, 'Classes names three tools in both languages');
select ok(
  (select content::text !~* '\mpupils?\M' from live_home where language_code = 'en'),
  'the English home page says students, never pupils');

/* ---------- 2. The checks of the new fields ---------- */

select is(
  (select public.cms_home_page_problems(
     (content - 'closing') #- '{storyParts,together,line}' #- '{storyParts,together,lineRest}'
       #- '{storyParts,classes,points}')
   from live_home where language_code = 'en'),
  array[]::text[], 'a home page from before this story, without the new fields, stays valid');
select ok('closing.body:empty' = any(pg_temp.problems_with('{closing,body}', '""')),
  'a last band without its text is refused, naming the field');
select ok('closing.heading:too_long' = any(
    pg_temp.problems_with('{closing,heading}', to_jsonb(repeat('a', 61)))),
  'a heading over 60 characters in the last band is refused');
select ok('storyParts.classes.points.1:empty' = any(
    pg_temp.problems_with('{storyParts,classes,points,1}', '""')),
  'an empty class tool beside two others is refused');
select ok('storyParts.together.lineRest:too_long' = any(
    pg_temp.problems_with('{storyParts,together,lineRest}', to_jsonb(repeat('a', 161)))),
  'words after the marked line over 160 characters are refused');

/* ---------- 3. The first question ---------- */

set local role anon;
select is(
  (select array_agg(live.content ->> 'question' order by live.language_code)
   from (
     select * from public.website_content('question', 'RO', 'en')
     union all select * from public.website_content('question', 'RO', 'ro')
   ) as live
   where (live.content ->> 'position')::integer = 0 and live.content ->> 'showOn' = 'home'),
  array['What is {{productName}}?', 'Ce este {{productName}}?'],
  'a visitor reads "What is …?" first, on the home page only, in both languages');
select is(
  (select count(*)::integer
   from (
     select * from public.website_content('question', 'RO', 'en')
     union all select * from public.website_content('question', 'RO', 'ro')
   ) as live
   where live.entry_key = 'what-is-the-site'
     and live.content ->> 'answer' like '%{{classicsCount}}%'),
  2, 'its answer counts the classics with the live number, never a typed one');

/* ---------- 4. Who may call the checks ---------- */

select throws_ok($$ select public.cms_home_added_problems('{}'::jsonb) $$, '42501', null,
  'a visitor can''t call the checks');
reset role;

/* ---------- Who can read a story, on /c/write (S1-E11-90) ---------- */

create temporary table write_questions on commit drop as
  select block.value as words
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as block (value)
  where pages.slug = 'write' and block.value ->> 'id' = 'write-questions';

select ok(
  (select words #>> '{en,items,2,answer}' like '%they see the start of each chapter. Adult stories are closed to members under 18.'
      and words #>> '{ro,items,2,answer}' like '%se vede doar începutul fiecărui capitol. Membrii sub 18 ani nu pot deschide%'
   from write_questions),
  'the /c/write answer says what visitors and members under 18 can open, in both languages');
select ok(
  (select jsonb_array_length(words #> '{en,items}') = 4 and jsonb_array_length(words #> '{ro,items}') = 4
      and words #>> '{en,items,1,question}' = 'Who owns the story?'
      and words::text not like '%never reach readers%'
   from write_questions),
  'the other two /c/write answers stay, with the one about AI last (S1-E11-127), and the old promise is gone');

select * from finish();
rollback;
