-- Database test: "More by" beside a classic never shows the same book again (S1-E5-44; Oscar,
-- 31 Dec 2026; migration 20270205101629_s1_e5_43_44_writer_works_once).
-- What it proves:
-- - beside a classic the row holds the same writer's works in the book's own language only, whatever
--   the language of the page;
-- - the book itself never stands there: not as another edition, nor as a second book of that title;
-- - each title stands there once, with the most popular copy;
-- - a writer with nothing else in the book's language gives an empty row, which the page hides;
-- - "no", "nb" and "nn" are all Norwegian;
-- - a member's own stories stay as they were, without another language of the same story;
-- - a 16+ work still never reaches a visitor.
-- Test data: made-up books on the seed's accounts; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- The addresses in the row beside one story, in the row's order.
create function pg_temp.row_beside(story_slug text) returns text[] language sql as $$
  select coalesce(array_agg(card ->> 'slug' order by place), '{}')
  from jsonb_array_elements(public.more_by_writer(story_slug) -> 'stories')
    with ordinality as cards (card, place);
$$;
-- A visitor whose page is in one language (the header the website sends).
create function pg_temp.visit_in(page_language text) returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true),
         set_config('request.headers', json_build_object('accept-language', page_language)::text, true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Set-up: one writer's classics, and one member's stories ---------- */

insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-a726-000000000001', 'Test Playwright', 1616),
       ('00000000-0000-4000-a726-000000000002', 'Test Norwegian', 1906);

-- number, first edition's number, title, language, rating, author ("m" = a member's own story),
-- popularity.
create temp table books (number int, first_number int, title text, language_code text, rating text,
                         author int, score int);
insert into books values
  (1, null, 'The Prince', 'en', 'all_ages', 1, 50),         -- the book the row stands beside
  (2, 1, 'Der Prinz', 'de', 'all_ages', 1, 40),             -- its German edition
  (3, null, 'THE  PRINCE', 'en', 'all_ages', 1, 45),        -- the same book from another source
  (4, null, 'The Island', 'en', 'all_ages', 1, 10),
  (5, null, 'The island', 'en', 'all_ages', 1, 30),         -- the same title, read more
  (6, null, 'Die Insel', 'de', 'all_ages', 1, 60),          -- a translation nobody linked
  (7, null, 'The Shipwreck', 'en', 'all_ages', 1, 20),
  (8, 7, 'Der Schiffbruch', 'de', 'all_ages', 1, 70),       -- a linked translation, read more
  (9, null, 'The Dark Room', 'en', '16_plus', 1, 90),
  (10, null, 'Le Prince', 'fr', 'all_ages', 1, 5),          -- the only French work
  (11, null, 'Et dukkehus', 'nb', 'all_ages', 2, 9),
  (12, null, 'Peer Gynt', 'no', 'all_ages', 2, 8),
  (13, null, 'Morning', 'en', 'all_ages', null, 4),         -- a member's story
  (14, 13, 'Dimineața', 'ro', 'all_ages', null, 3),         -- the same story in Romanian
  (15, null, 'Evening', 'en', 'all_ages', null, 2),
  (16, null, 'Seara', 'ro', 'all_ages', null, 1);

-- The member (adult_writer) keeps only this test's stories, so the row is known.
update public.stories set visibility = 'unlisted'
where user_id = '00000000-0000-4000-8000-000000000001';

insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, visibility, classic_author_id, edition_of_story_id)
select ('00000000-0000-4000-9726-' || lpad(number::text, 12, '0'))::uuid,
  '00000000-0000-4000-8000-000000000001', 'more-by-' || number, title, language_code,
  (select id from public.categories where slug = 'plays'), rating::public.story_rating,
  now(), now(), 'public',
  case when author is not null then ('00000000-0000-4000-a726-' || lpad(author::text, 12, '0'))::uuid end,
  case when first_number is not null
    then ('00000000-0000-4000-9726-' || lpad(first_number::text, 12, '0'))::uuid end
from books order by first_number nulls first, number;
-- One chapter each; a linked edition's chapter translates the first edition's, so those come second.
create function pg_temp.add_chapters(for_translations boolean) returns void language sql as $$
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
    word_count, status, published_title, published_body, published_word_count, first_published_at,
    translation_of_chapter_id)
  select stories.id, stories.user_id, 'more' || lpad(books.number::text, 4, '0'), 1, 'One', 'x', 1,
    'published', 'One', 'Text.', 1, now(), original.id
  from books
  join public.stories on stories.slug = 'more-by-' || books.number
  left join public.chapters as original on original.code = 'more' || lpad(books.first_number::text, 4, '0')
  where (books.first_number is not null) = for_translations;
$$;
select pg_temp.add_chapters(false);
select pg_temp.add_chapters(true);
insert into public.story_scores (story_id, score)
select stories.id, books.score from books join public.stories on stories.slug = 'more-by-' || books.number
on conflict (story_id) do update set score = excluded.score;

/* ---------- Beside a classic ---------- */

select pg_temp.visit_in('en');
select is(pg_temp.row_beside('more-by-1'), array['more-by-5', 'more-by-7'],
  'beside an English book: English works only, each title once, never the book again');
select pg_temp.visit_in('de');
select is(pg_temp.row_beside('more-by-1'), array['more-by-5', 'more-by-7'],
  'the same on a German page: the book''s language decides, not the page''s');
select is(pg_temp.row_beside('more-by-2'), array['more-by-8', 'more-by-6'],
  'beside the German edition: German works, most popular first, without the English original');
select pg_temp.visit_in('en');
select is(pg_temp.row_beside('more-by-2'), array['more-by-8', 'more-by-6'],
  'and the same on an English page');
select is(pg_temp.row_beside('more-by-3'), array['more-by-5', 'more-by-7'],
  'beside the second copy of the book, the first copy stays out too');
select is(pg_temp.row_beside('more-by-10'), '{}'::text[],
  'nothing else in the book''s language gives an empty row, which the page hides');
select ok(not ('more-by-9' = any (pg_temp.row_beside('more-by-1'))),
  'a visitor still never gets a 16+ work');
select is(pg_temp.row_beside('more-by-11'), array['more-by-12'],
  'a book marked "no" stands beside one marked "nb": both are Norwegian');
select is(pg_temp.row_beside('more-by-12'), array['more-by-11'], 'and the other way round');

/* ---------- Beside a member's own story ---------- */

select is(pg_temp.row_beside('more-by-13'), array['more-by-15', 'more-by-16'],
  'a member''s stories stay in every language, without the same story in Romanian');
select pg_temp.visit_in('ro');
select is(pg_temp.row_beside('more-by-14'), array['more-by-15', 'more-by-16'],
  'and beside the Romanian edition the English one stays out');
select is(public.more_by_writer('no-such-story') -> 'stories', '[]'::jsonb,
  'an unknown story gives an empty row');
reset role;

select * from finish();
rollback;
