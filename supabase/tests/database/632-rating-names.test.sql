-- Database tests for the three rating names (story S1-E3-15; migration s1_e3_15_rating_names).
-- What it proves:
-- - the Help pages about ratings say Everyone, Young Adult and Adult, in English and Romanian, no
--   live Help page or question uses an old name, and "Ratings and labels" holds no table;
-- - "Getting started" calls the page Read, as the menu does;
-- - the offer lines say the year;
-- - staff who filter for Everyone find the stories saved as all_ages and as 13_plus, in the story
--   list and in Featured this week, and no Young Adult story; other filters stay exact;
-- - a story saved as 13_plus keeps its stored value, and the age rules stay as they were.
-- Personas: adult_writer (…01), kid_14_ok (…03), owner (…08). Test data is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

-- A live Help page's body.
create function pg_temp.help_body(page_key text, page_language text) returns text language sql as $$
  select live.content ->> 'body' from public.cms_live_versions('help_page') as live
  where live.entry_key = page_key and live.language_code = page_language
    and live.market_code is null;
$$;

/* ---------- 1. The Help pages and the offer lines ---------- */

select ok(pg_temp.help_body('how-to-ratings-and-labels', 'en')
    ~ '- \*\*Everyone\*\*: .*- \*\*Young Adult\*\*: .*- \*\*Adult\*\*: ',
  'the English page lists Everyone, Young Adult and Adult');
select ok(pg_temp.help_body('how-to-ratings-and-labels', 'ro')
    ~ '- \*\*Pentru toți\*\*: .*- \*\*Young Adult\*\*: .*- \*\*Adulți\*\*: ',
  'the Romanian page lists Pentru toți, Young Adult and Adulți');
select is((select count(*)::integer from public.cms_live_versions('help_page') as live
    where live.entry_key = 'how-to-ratings-and-labels' and live.content ->> 'body' like '%| ---%'),
  0, 'neither holds a table, which Help pages can’t draw');
select ok(strpos(pg_temp.help_body('rules-walkthrough-3-ratings', 'en'),
    'Everyone, Young Adult or Adult.') > 0, 'the rules page names the three ratings');
select ok(strpos(pg_temp.help_body('rules-walkthrough-3-ratings', 'ro'),
    'Pentru toți, Young Adult sau Adulți.') > 0, 'and so does its Romanian text');
select is(
  (select array_agg(live.entry_key || ' ' || live.language_code)
   from unnest(array['help_page', 'question']) as kinds (kind)
   cross join lateral public.cms_live_versions(kinds.kind) as live
   where live.content::text ~ '(All ages|Toate vârstele|1[368][+])'),
  null, 'no live Help page or question uses an old rating name');
select ok(strpos(pg_temp.help_body('getting-started', 'en'), 'in [Read](/discover)') > 0
    and strpos(pg_temp.help_body('getting-started', 'ro'), 'În [Citește](/discover)') > 0,
  '"Getting started" calls the page by its name in the menu');
select is((select count(*)::integer from public.join_prompt_promotions
    where words ~ '31 (January|ianuarie)' and words !~ '31 (January|ianuarie) 2027'),
  0, 'every offer line with a date says the year');

/* ---------- 2. Everyone in the staff lists ---------- */

-- Four stories by an adult, one for each stored rating, with a chapter out yesterday.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at)
select ('00000000-0000-4000-9632-00000000000' || ratings.place)::uuid,
  '00000000-0000-4000-8000-000000000001', 'Rated632 ' || ratings.rating,
  'rated-qa632-' || ratings.place, ratings.rating, 'ro',
  (select id from public.categories where slug = 'fiction'), now() - interval '5 days'
from (values (1, 'all_ages'::public.story_rating), (2, '13_plus'), (3, '16_plus'), (4, '18_plus'))
  as ratings (place, rating);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q632' || right(stories.id::text, 1) || 'aa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like 'rated-qa632-%';
update public.stories set last_chapter_published_at = now() - interval '1 day'
where slug like 'rated-qa632-%';

-- The stored ratings a staff list returns for one filter, among the four stories.
create function pg_temp.listed(wanted public.story_rating) returns text[] language sql as $$
  select array_agg(story ->> 'rating' order by story ->> 'title')
  from jsonb_array_elements(
    public.admin_search_stories('Rated632', wanted_rating => wanted) -> 'stories') as story;
$$;
create function pg_temp.featured(wanted public.story_rating) returns text[] language sql as $$
  select array_agg(story ->> 'rating' order by story ->> 'title')
  from jsonb_array_elements(
    public.admin_featured_candidates(rating => wanted) -> 'stories') as story
  where story ->> 'title' like 'Rated632%';
$$;
grant execute on all functions in schema pg_temp to authenticated;

select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
  '{"sub": "00000000-0000-4000-8000-000000000008", "role": "authenticated"}', true);
select is(pg_temp.listed('all_ages'), array['13_plus', 'all_ages'],
  'Everyone in the story list finds all_ages and 13_plus');
select is(pg_temp.listed('13_plus'), array['13_plus', 'all_ages'], 'an old 13_plus filter does too');
select is(pg_temp.listed('16_plus'), array['16_plus'], 'Young Adult finds only 16_plus');
select is(pg_temp.featured('all_ages'), array['13_plus', 'all_ages'],
  'Everyone in Featured this week finds all_ages and 13_plus');
select is(pg_temp.featured('18_plus'), array['18_plus'], 'Adult finds only 18_plus');

/* ---------- 3. What stays ---------- */

select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
select is((select rating::text from public.stories where slug = 'rated-qa632-2'), '13_plus',
  'a story saved as 13_plus keeps its stored value');
-- kid_14_ok asks for each stored rating.
select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
  '{"sub": "00000000-0000-4000-8000-000000000003", "role": "authenticated"}', true);
select is(
  (select array_agg(public.rating_allows(ratings.rating) order by ratings.rating)
   from unnest(enum_range(null::public.story_rating)) as ratings (rating)),
  array[true, true, false, false], 'a member of 14 still reads Everyone only');

select * from finish();
rollback;
