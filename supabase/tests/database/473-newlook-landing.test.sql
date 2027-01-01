-- Database test: the landing page of the new look (NEWLOOK-3b; board A02, approved by Robert
-- 4 Dec 2026, 19:39 UTC).
-- Covers:
-- - version 1 of the home page carries the new blocks in English and Romanian and passes every
--   check (cms_home_page_problems());
-- - a new block is optional: empty it hides, half written it is refused, naming each empty field,
--   and a text over its limit is too long;
-- - a page in a new language need not carry the retired LOOK-2/LOOK-3 fields to count as fully
--   translated (cms_is_fully_translated());
-- - landing_passage() for a visitor (allowed): a passage of up to 60 words from a classic, with its
--   title, author and chapter; never a classic rated above 13+, hidden in a country or removed by staff (denied), and "Another passage" skips the
--   story shown; the internal helpers stay closed to visitors and members;
-- - HERO-1: with it come three choices for "Which story is this?", the passage's own story and two
--   others from the same pool (never a classic rated older, hidden in a country or removed), each
--   title once; fewer when the pool is that small;
-- - S1-E11-113: the paragraph comes from any chapter and never holds the title or the author's name;
--   genres and tags on the two lists in Staff › Settings, classics
--   without a genre stay out; first_chapter_passage() keeps to the first chapter.
begin;

create extension if not exists pgtap with schema extensions;

select plan(30);

-- Version 1 of the home page in each language. A later release adds versions of its own
-- (S1-E21-02), so a test about version 1 names it.
create temporary view first_home_pages as
  select distinct on (versions.language_code) versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'home_page' and versions.entry_key = 'home'
    and versions.market_code is null and versions.user_id is null
  order by versions.language_code, versions.created_at, versions.show_from, versions.published_at;

/* ---------- 1. Version 1 and the checks ---------- */

select is((select public.cms_home_page_problems(content) from first_home_pages
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'en' and user_id is null),
  '{}'::text[], 'version 1 in English, with the new blocks, passes every check');
select is((select public.cms_home_page_problems(content) from first_home_pages
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'ro' and user_id is null),
  '{}'::text[], 'and in Romanian');
select ok((select bool_and(content ? 'storyParts' and content ? 'steps' and content ? 'stay'
                           and content ->> 'heroNote' <> '')
           from first_home_pages
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and user_id is null and language_code in ('en', 'ro')),
  'version 1 carries the note under the buttons and the three new blocks in both languages');
select ok((select content #>> '{storyParts,heading}' ~ '[șțȘȚ]' or content::text ~ '[șț]'
           from first_home_pages
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'ro' and user_id is null),
  'the Romanian copy uses ș and ț (comma below)');

-- Start from the seeded English page, so only the block under test differs between the cases.
create temporary table seeded_page on commit drop as
  select content as page from first_home_pages
  where content_kind = 'home_page' and entry_key = 'home' and market_code is null
    and language_code = 'en' and user_id is null;

select is((select public.cms_home_page_problems(page - 'storyParts' - 'steps' - 'stay') from seeded_page),
  '{}'::text[], 'a page without the new blocks is fine: the landing simply leaves them out');
select is((select public.cms_landing_lists_problems(jsonb_build_object('steps',
             jsonb_build_object('heading', 'Start in 3 steps', 'items', '[]'::jsonb, 'button', ''))) ),
  array['steps.items.0.title:empty', 'steps.items.0.body:empty', 'steps.items.1.title:empty',
        'steps.items.1.body:empty', 'steps.items.2.title:empty', 'steps.items.2.body:empty',
        'steps.button:empty'],
  'a half-written block is refused, naming each empty field');
select ok((select 'storyParts.write.tab:too_long' = any(public.cms_home_page_problems(
             jsonb_set(page, '{storyParts,write,tab}', to_jsonb(repeat('a', 21))))) from seeded_page),
  'a tab name over 20 characters is too long');
select ok((select 'factsLine:too_long' = any(public.cms_home_page_problems(
             jsonb_set(page, '{factsLine}', to_jsonb(repeat('a', 161))))) from seeded_page),
  'a facts line over 160 characters is too long');

/* ---------- 2. Translations ---------- */

select ok(public.cms_is_fully_translated(
    '{"headlineFirst": "Skriv.", "points": []}'::jsonb,
    '{"headlineFirst": "Write.", "points": ["One", "Two"], "whyCards": [{"title": "t", "body": "b"}]}'::jsonb),
  'a new-look translation need not carry the retired points and reasons');
select ok(not public.cms_is_fully_translated(
    '{"headlineFirst": "Skriv."}'::jsonb,
    '{"headlineFirst": "Write.", "steps": {"heading": "Start in 3 steps"}}'::jsonb),
  'but it must carry the new blocks the English page has');

/* ---------- 3. The passage ---------- */

-- Only this test's classics may be picked: the seed's own classics are set aside for the test.
update public.stories set hidden_in_countries = array['ZZ'] where classic_author_id is not null;
insert into public.classic_authors (name, died_year) values ('Landing Author 473', 1890);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs, classic_author_id)
select '00000000-0000-4000-8000-000000000001', 'landing-473-' || name, 'Landing ' || name, 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed',
  (case when name = 'older' then '16_plus' else 'all_ages' end)::public.story_rating, now(), now(), array['short_stories'],
  (select id from public.classic_authors where name = 'Landing Author 473')
from unnest(array['open', 'older', 'blocked', 'removed', 'second']) as name;
update public.stories set hidden_in_countries = array['DE'] where slug = 'landing-473-blocked';
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select id, user_id, 'lnd47' || left(right(slug, -12), 3), 1, 'One', 'x', 1, 'published', 'One',
  '# A heading that is never a passage' || E'\n\n' || 'Too short to stand alone.' || E'\n\n'
    || 'The ' || right(slug, -12) || ' river ran quietly past the mill, and the miller''s daughter '
    || 'counted the boats until the evening bell called her home.',
  40, now()
from public.stories where slug like 'landing-473-%';
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
select user_id, 'story', id, 'hidden', '00000000-0000-4000-8000-000000000009', 'Test 473'
from public.stories where slug = 'landing-473-removed';
-- HERO-1: a third classic for all ages with no chapter yet: never the passage, but a wrong choice.
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs, classic_author_id)
values ('00000000-0000-4000-8000-000000000001', 'landing-473-third', 'Landing third', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now(), array['short_stories'],
  (select id from public.classic_authors where name = 'Landing Author 473'));

set local role anon;
select ok((select bool_and(public.landing_passage('en', null) ->> 'story_slug'
                           in ('landing-473-open', 'landing-473-second'))
           from generate_series(1, 40)),
  'allowed: a visitor gets a passage only from a classic every country may read, never one rated older, hidden in a country or removed');
select is(public.landing_passage('en', 'landing-473-second') - 'story_slug' - 'story_title' - 'choices',
  jsonb_build_object('passage', 'The open river ran quietly past the mill, and the miller''s daughter counted the boats until the evening bell called her home.',
    'author', 'Landing Author 473', 'chapter_code', 'lnd47ope', 'chapter_title', 'One'),
  'the passage is a paragraph that reads alone, never the heading or a short line, with its author and chapter');
select is(public.landing_passage('en', 'landing-473-open') ->> 'story_slug', 'landing-473-second',
  'Another passage skips the story shown');
select is(public.landing_passage('ro', null) ->> 'story_slug' in ('landing-473-open', 'landing-473-second'), true,
  'a language with no classic falls back to English');
select ok((select bool_and(jsonb_array_length(answer -> 'choices') = 3
                           and (answer -> 'choices') @> jsonb_build_array(jsonb_build_object(
                             'title', answer ->> 'story_title', 'author', 'Landing Author 473'))
                           and (select count(distinct choice ->> 'title') = 3
                                from jsonb_array_elements(answer -> 'choices') as choice))
           from (select public.landing_passage('en', null) as answer
                 from generate_series(1, 20)) as answers),
  'HERO-1: three choices, the passage''s own story among them, each title once');
select ok((select bool_and(choice ->> 'title' in ('Landing open', 'Landing second', 'Landing third'))
           from generate_series(1, 20),
                jsonb_array_elements(public.landing_passage('en', null) -> 'choices') as choice),
  'HERO-1: a wrong choice is never a classic rated older, hidden in a country or removed');
select is(jsonb_array_length(public.landing_passage('en', 'landing-473-second') -> 'choices'), 3,
  'HERO-1: Another passage still offers three choices: the skipped classic can be a wrong one');
select isnt(public.landing_passage('en', 'landing-473-second') ->> 'story_slug', 'landing-473-second',
  'HERO-1: the skipped classic is never the answer');
select throws_ok($$ select * from public.landing_paragraphs('x', false) $$, '42501', null,
  'denied: the paragraph helper stays closed to visitors');
reset role;

/* ---------- 4. What the game leaves out, and where a paragraph comes from (S1-E11-113) ---------- */

select is((select count(*)::integer from public.tags
           where normalised_name in ('hymn', 'anthem', 'carol') and status = 'approved'), 3,
  'S1-E11-113: Hymn, Anthem and Carol are approved tags');

-- With "second" left out one way at a time, only "open" can be the passage.
create function pg_temp.only_open_shows() returns boolean language sql as $$
  select bool_and(public.landing_passage('en', null) ->> 'story_slug' = 'landing-473-open')
  from generate_series(1, 15);
$$;
update public.stories set genre_slugs = array['short_stories', 'religious_fiction'] where slug = 'landing-473-second';
select ok(pg_temp.only_open_shows(), 'S1-E11-113: a classic in a genre on the list never shows');
update public.stories set genre_slugs = '{}' where slug = 'landing-473-second';
select ok(pg_temp.only_open_shows(), 'S1-E11-113: a classic without a genre waits until it has one');
update public.stories set genre_slugs = array['short_stories'] where slug = 'landing-473-second';
insert into public.story_tags (story_id, tag_id, user_id)
select stories.id, tags.id, stories.user_id from public.stories, public.tags
where stories.slug = 'landing-473-second' and tags.normalised_name = 'carol';
select ok(pg_temp.only_open_shows(), 'S1-E11-113: a classic with a tag on the list never shows');
update public.settings set value = '["hymn"]' where key = 'guess_game_hidden_tags';
select ok((select bool_or(public.landing_passage('en', null) ->> 'story_slug' = 'landing-473-second')
           from generate_series(1, 60)),
  'S1-E11-113: staff take a tag off the list and its classics show again');

-- A second chapter: over many tries both chapters are quoted, never the one with an older rating.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, own_rating)
select id, user_id, given.code, given.place, given.title, 'x', 1, 'published', given.title,
  'In the ' || given.title || ' chapter the ferry came back at dawn, and nobody on the quay could say who had steered it home.',
  24, now(), given.own_rating::public.story_rating
from public.stories
cross join (values ('lnd47two', 2, 'second', null), ('lnd47hig', 3, 'older', '16_plus'))
  as given (code, place, title, own_rating)
where slug = 'landing-473-open';
select is((select array_agg(distinct public.landing_passage('en', 'landing-473-second') ->> 'chapter_code')
           from generate_series(1, 60)), array['lnd47ope', 'lnd47two'],
  'S1-E11-113: the paragraph comes from any chapter, never from one rated older');

set local role anon;
select ok((select bool_and(public.first_chapter_passage('en', 'landing-473-second') ->> 'chapter_code' = 'lnd47ope')
           from generate_series(1, 20)),
  'S1-E11-113, allowed: a visitor asks for an opening and always gets the first chapter');
reset role;

select ok(not public.passage_reads_alone(given.passage, 'The Raven: a poem', 'Edgar Allan Poe', false), given.why)
from (values
  ('Nobody in the whole house had ever heard the raven speak before that long and very cold night.',
   'S1-E11-113: a paragraph with the title in it is never the puzzle'),
  ('Nobody in the whole house had ever seen Poe write a line before that long and very cold night.',
   'S1-E11-113: a paragraph with the author''s name in it is never the puzzle'),
  ('and nobody in the whole house had ever said a word about it before that long and cold night,',
   'S1-E11-113: a paragraph that is half a sentence is never the puzzle')) as given (passage, why);

-- When no classic fits, the panel stays away.
update public.stories set rating = '16_plus'
where slug in ('landing-473-open', 'landing-473-second', 'landing-473-third');
select is(public.landing_passage('en', null), null::jsonb,
  'no classic fits: the answer is empty and the panel stays away');

select * from finish();
rollback;
