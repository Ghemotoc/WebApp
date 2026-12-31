-- Database test: the About us page after Robert's first look at it live, and the Classes page's
-- countries (ABOUT-4 to ABOUT-5e; Robert, 22 Dec 2026, 20:26 to 20:45 UTC, and 19 Dec 2026, 09:52
-- UTC). Migration about5_about_us_after_the_first_look.
-- What it proves:
-- - the cover wall shows one anthem at most, one work per classic author, one work per series and
--   one story per member, so covers don't look alike;
-- - the map pin is an icon Publish accepts and the sparkle no longer is;
-- - the new words are live in both languages and pass Publish's checks;
-- - class spaces are for schools in any country, with no list of countries left.
-- Personas: adult_writer (…01) writes two stories; teacher (…07) stands in for the classics
-- account; moderator (…10) added the works. Everything is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(11);

-- 1. Eight classics: three town anthems by three authors, two works by one author, two works
--    with no author in one series and one more of their own; and two stories by one member.
update public.settings set value = '"teacher"'::jsonb where key = 'classics_account_handle';
insert into public.classic_authors (name, died_year)
select 'Author 576 ' || letter, 1900 from unnest(array['a', 'b', 'c', 'd']) as letter;

create temporary table wall_works on commit drop as
select * from (values
  ('wall-576-anthem-1', 'Author 576 a', 'town', false),
  ('wall-576-anthem-2', 'Author 576 b', 'town', false),
  ('wall-576-anthem-3', 'Author 576 c', 'regional', false),
  ('wall-576-author-1', 'Author 576 d', null, false),
  ('wall-576-author-2', 'Author 576 d', null, false),
  ('wall-576-series-1', null, null, true),
  ('wall-576-series-2', null, null, true),
  ('wall-576-alone', null, null, false)
) as works (slug, author_name, anthem_kind, in_series);

insert into public.stories (user_id, slug, title, language_code, category_id, rating,
  classic_author_id, first_published_at, last_chapter_published_at)
select '00000000-0000-4000-8000-000000000007'::uuid, works.slug, works.slug, 'ro',
  (select id from public.categories where slug = 'fiction'), 'all_ages'::public.story_rating,
  (select id from public.classic_authors where name = works.author_name), now(), now()
from wall_works as works
union all
select '00000000-0000-4000-8000-000000000001', member_slug, member_slug, 'ro',
  (select id from public.categories where slug = 'fiction'), 'all_ages'::public.story_rating, null, now(), now()
from unnest(array['wall-576-member-1', 'wall-576-member-2']) as member_slug;

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'w576' || lpad(row_number() over (order by stories.slug)::text, 4, '0'),
  1, 'Unu', 'A fost odată.', 3, 'published', 'Unu', 'A fost odată.', 3, now()
from public.stories where stories.slug like 'wall-576-%';

insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
  added_by_user_id, anthem_kind)
select stories.id, 'short_story', 'ro', 'A source edition', 'https://example.org/source',
  '00000000-0000-4000-8000-000000000010', works.anthem_kind
from wall_works as works join public.stories on stories.slug = works.slug;

insert into public.story_series (id, user_id, name, slug)
values ('00000000-0000-4000-9576-000000000001', '00000000-0000-4000-8000-000000000007', 'Series 576', 'series-576');
insert into public.story_series_stories (series_id, story_id, user_id, position)
select '00000000-0000-4000-9576-000000000001'::uuid, stories.id, stories.user_id,
  row_number() over (order by stories.slug)
from public.stories where stories.slug like 'wall-576-series-%';

-- What a visitor's wall holds, one row per cover.
set local role anon;
create temporary table wall_covers on commit drop as
select card ->> 'slug' as slug from jsonb_array_elements(public.about_cover_wall()) as card;

select is((select count(*)::int from wall_covers where slug like 'wall-576-anthem-%'), 1,
  'three anthems by three authors give the wall one cover');
select is((select count(*)::int from wall_covers where slug like 'wall-576-author-%'), 1,
  'two works by one classic author give one cover');
select is((select count(*)::int from wall_covers where slug like 'wall-576-series-%'), 1,
  'two works of one series with no author give one cover');
select is((select count(*)::int from wall_covers where slug = 'wall-576-alone'), 1,
  'a work with no author and no series keeps its own cover');
select is((select count(*)::int from wall_covers where slug like 'wall-576-member-%'), 1,
  'two stories by one member give one cover');
-- The seed gives adult_writer public stories with no chapter to read, so one lucky draw proves
-- little: ten walls in a row must each hold the writer.
select is(
  (select count(*)::int from generate_series(1, 10) as visit
   where public.about_cover_wall()::text like '%wall-576-member-%'), 10,
  'a member with an empty story beside readable ones is on every wall');

-- 2. The new words, as a visitor reads them.
select is(
  (select array_agg((public.landing_page('about') #>> array['content', 'blocks', '0', code, 'title'])
     || ' ' || (public.landing_page('about') #>> array['content', 'blocks', '0', code, 'title_accent'])
     order by code) from unnest(array['en', 'ro']) as code),
  array['Every story starts tangled.', 'Orice poveste începe încâlcită.'],
  'the About us title is new in both languages');
select ok((public.landing_page('about') -> 'content')::text !~ '(spark \||Reducerea inegalităților|investitori angel)',
  'the sparkle and the old Romanian words are gone from the live page');
select ok((public.landing_page('teachers') -> 'content')::text ~* 'Schools in any country.*Școlile din orice țară'
    and (public.landing_page('teachers') -> 'content')::text !~ 'Moldova',
  'the Classes page is for schools in any country, with no list of countries');

-- 3. Publish knows the new icon and refuses the old one.
reset role;
select is(
  (select cardinality(public.landing_page_problems(pages.page_type,
     (public.landing_page_live_version(pages.id)).content))
   from public.landing_pages as pages where pages.slug = 'about'),
  0, 'the live page with the map pin passes Publish');
select ok(
  exists (select 1 from public.landing_pages as pages,
    unnest(public.landing_page_problems(pages.page_type, replace(
      (public.landing_page_live_version(pages.id)).content::text, 'pin | ', 'spark | ')::jsonb)) as found
    where pages.slug = 'about' and found like '%stops%bad_line%'),
  'Publish refuses the sparkle icon');

select * from finish();
rollback;
