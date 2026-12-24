-- Database tests for LANDING-FIX-1a: the landing pages' copy halved (Robert, 14 Dec 2026,
-- 09:15 UTC: "i approve the new landing pages"; website canvas V109).
-- What it proves:
-- - landing_classics_count() is open to visitors and counts only published, public classics, so
--   "{{classicsCount}} classics" says a real number;
-- - the home page's line above the title may be empty (Robert, 09:17 UTC: no eyebrows unless they
--   add something), but a line over 50 characters is still too long;
-- - the live home page has no line above the title, the new facts line and the Write tab words of
--   the new home page (S1-E11-85, 23 Dec 2026; they replace the sentence with "today");
-- - /c/write, /c/read, /c/together, /c/teachers and /c/plans are live without kickers or invented
--   activity counts, and pass the publish checks;
-- - the calls to action on Write and Together carry the offer line; Plans has a version from
--   1 February 2027 without the offer sentence, and has dropped the Read aloud row;
-- - the questions are halved.
-- Personas: adult_writer (…01). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The classics count ---------- */

create temporary table counted on commit drop as
  select coalesce(public.landing_classics_count(), 0) as before_count;
-- The visitor below reads it too.
grant select on counted to anon;

insert into public.classic_authors (name, died_year) values ('Landing Author 525', 1890);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
select '00000000-0000-4000-8000-000000000001', 'landing-525-' || name, 'Landing ' || name, 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages',
  case when name = 'draft' then null else now() end, now(),
  (select id from public.classic_authors where name = 'Landing Author 525')
from unnest(array['published', 'draft']) as name;
-- A story without a classic author is not a classic, whoever wrote it.
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at)
values ('00000000-0000-4000-8000-000000000001', 'landing-525-member', 'Landing member', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now());

set local role anon;
select is(public.landing_classics_count(), (select before_count + 1 from counted),
  'a visitor reads the classics count: one more published classic counts once; a draft classic and a member''s story don''t');
reset role;

/* ---------- 2. The home page's line above the title is optional ---------- */

create temporary table live_home on commit drop as
  select live.language_code, live.content
  from public.cms_live_versions('home_page') as live
  where live.entry_key = 'home' and live.language_code in ('en', 'ro');

select is(
  (select public.cms_home_page_problems(jsonb_set(content, '{eyebrow}', '""')) from live_home
   where language_code = 'en'),
  '{}'::text[], 'a home page with no line above the title passes the checks');
select ok(
  (select 'eyebrow:too_long' = any(public.cms_home_page_problems(
     jsonb_set(content, '{eyebrow}', to_jsonb(repeat('a', 51))))) from live_home
   where language_code = 'en'),
  'a line above the title over 50 characters is still too long');

/* ---------- 3. The live home page ---------- */

select is(
  (select count(*)::integer from live_home
   where coalesce(content ->> 'eyebrow', '') = ''
     and cardinality(public.cms_home_page_problems(content)) = 0),
  2, 'the live home page has no line above the title and passes the checks, in both languages');
select is(
  (select content ->> 'factsLine' from live_home where language_code = 'en'),
  'Notes on any line · No AI training on stories · Free to join',
  'the home page shows the new facts line');
select is(
  (select array_agg(content #>> '{storyParts,write,body}' order by language_code) from live_home),
  array['Got a story sitting in a notes app? Give it a cover and post chapter one. Or share your grandma’s secret recipe.',
        'Ai o poveste uitată în notițele din telefon? Pune-i o copertă și publică primul capitol. Sau dă mai departe rețeta secretă a bunicii.'],
  'the Write tab has the words of the new home page (S1-E11-85)');

/* ---------- 4. The landing pages ---------- */

create temporary table live_pages on commit drop as
  select pages.slug, pages.page_type, (public.landing_page_live_version(pages.id)).content as content
  from public.landing_pages as pages
  where pages.slug in ('write', 'read', 'together', 'teachers', 'plans');

select is(
  (select count(*)::integer from live_pages
   where cardinality(public.landing_page_problems(page_type, content)) = 0),
  5, 'the five pages are live and pass the publish checks');
select is(
  (select array_agg(slug order by slug) from live_pages
   where content::text ~ '"kicker": "[^"]'),
  null::text[], 'no live landing page has a line above a heading');
select is(
  (select array_agg(slug order by slug) from live_pages
   where content::text ~* '(38 replies|readers left a note|38 de răspunsuri)'),
  null::text[], 'no live landing page shows an invented activity count');
select is(
  (select array_agg(slug order by slug) from live_pages
   where slug in ('write', 'together')
     -- The redrawn pages end in a closing band (S1-E11-93); the others in a call to action.
     and (content -> 'blocks' -> -1 ->> 'kind') in ('call_to_action', 'closing')
     and (content -> 'blocks' -> -1 ->> 'offer_line')::boolean),
  array['together', 'write'], 'the last Join free on Write and Together carries the offer line');
select ok(
  (select content::text not like '%Read aloud%' and content::text like '%{{classicsCount}}%'
   from live_pages where slug = 'plans'),
  'the plans table drops Read aloud and counts the classics');
select is(
  (select count(*) > 0
   -- S1-E18-19 copied the waiting version into American spelling, so there may be more than one.
   from public.landing_page_versions as versions
   join public.landing_pages as pages on pages.id = versions.page_id
   where pages.slug = 'plans' and versions.status = 'published'
     and versions.show_from = date '2027-02-01'
     and versions.content::text not like '%31 January%'
     and versions.content::text not like '%31 ianuarie%'),
  true, 'Plans has a version from 1 February 2027 without the offer sentence');

/* ---------- 5. The questions ---------- */

set local role anon;
select is(
  (select live.content ->> 'answer' from public.website_content('question', 'RO', 'en') as live
   where live.entry_key = 'who-owns-my-story'),
  -- COPY-SKILLS-2 (Robert, 18 Dec 2026, 21:30 UTC card) replaced the halved answer with a
  -- quotable one that names the product and links the Terms (migration 20270205101257).
  $t$The writer owns the story. Publishing on {{productName}} only gives {{productName}} permission to show it, and that permission ends when the writer deletes it. The writer can publish the same story anywhere else too. [Terms of use](/legal/terms)$t$,
  'the questions are halved, then made quotable by COPY-SKILLS-2');
reset role;

select * from finish();
rollback;
