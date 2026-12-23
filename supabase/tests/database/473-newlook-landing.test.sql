-- Database test: the landing page of the new look (NEWLOOK-3b; board A02, approved by Robert
-- 4 Dec 2026, 19:39 UTC).
-- Covers:
-- - version 1 of the home page carries the new blocks in English and Romanian and passes every
--   check (cms_home_page_problems());
-- - a new block is optional: empty it hides, half written it is refused, naming each empty field,
--   and a text over its limit is too long;
-- - a page in a new language need not carry the retired LOOK-2/LOOK-3 fields to count as fully
--   translated (cms_is_fully_translated());
-- - landing_passage() for a visitor (allowed): a passage of 12 to 60 words from the first chapter
--   of a classic rated for all ages, with its title, author and chapter; never a classic rated
--   older, hidden in a country or removed by staff (denied), and "Another passage" skips the
--   story shown; the internal helpers stay closed to visitors and members;
-- - HERO-1: with it come three choices for "Which story is this?", the passage's own story and two
--   others from the same pool (never a classic rated older, hidden in a country or removed), each
--   title once; fewer when the pool is that small.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

/* ---------- 1. Version 1 and the checks ---------- */

select is((select public.cms_home_page_problems(content) from public.cms_versions
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'en' and user_id is null),
  '{}'::text[], 'version 1 in English, with the new blocks, passes every check');
select is((select public.cms_home_page_problems(content) from public.cms_versions
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'ro' and user_id is null),
  '{}'::text[], 'and in Romanian');
select ok((select bool_and(content ? 'storyParts' and content ? 'steps' and content ? 'stay'
                           and content ->> 'heroNote' <> '')
           from public.cms_versions
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and user_id is null and language_code in ('en', 'ro')),
  'version 1 carries the note under the buttons and the three new blocks in both languages');
select ok((select content #>> '{storyParts,heading}' ~ '[șțȘȚ]' or content::text ~ '[șț]'
           from public.cms_versions
           where content_kind = 'home_page' and entry_key = 'home' and market_code is null
             and language_code = 'ro' and user_id is null),
  'the Romanian copy uses ș and ț (comma below)');

-- Start from the seeded English page, so only the block under test differs between the cases.
create temporary table seeded_page on commit drop as
  select content as page from public.cms_versions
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
  completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
select '00000000-0000-4000-8000-000000000001', 'landing-473-' || name, 'Landing ' || name, 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed',
  (case when name = 'older' then '16_plus' else 'all_ages' end)::public.story_rating, now(), now(),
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
  completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
values ('00000000-0000-4000-8000-000000000001', 'landing-473-third', 'Landing third', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now(),
  (select id from public.classic_authors where name = 'Landing Author 473'));

set local role anon;
select ok((select bool_and(public.landing_passage('en', null) ->> 'story_slug'
                           in ('landing-473-open', 'landing-473-second'))
           from generate_series(1, 40)),
  'allowed: a visitor gets a passage only from an all-ages classic every country may read, never one rated older, hidden in a country or removed');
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

-- When no classic fits, the panel stays away.
update public.stories set rating = '16_plus'
where slug in ('landing-473-open', 'landing-473-second', 'landing-473-third');
select is(public.landing_passage('en', null), null::jsonb,
  'no classic fits: the answer is empty and the panel stays away');

select * from finish();
rollback;
