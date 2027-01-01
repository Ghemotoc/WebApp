-- Database tests for the link picture of a book that isn't open in every country (S1-E5-55).
-- What it proves:
-- - a classic that is open everywhere quotes its opening line on its picture, as before;
-- - one that is closed in a country quotes nothing, and keeps its title, author and year;
-- - closing a book makes its picture due again with other details, and opening it brings the line back;
-- - a member's story never quotes its text, open or closed;
-- - members and visitors can't call the function.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1).
-- Test data: one classic author with two books and one member's story, inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

/* ---------- 1. The test books ---------- */

insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9400-000000000740', 'Test Author', 1889);
create temporary table books (slug text primary key, is_classic boolean, closed_in text[]);
insert into books values ('t740-open', true, '{}'), ('t740-closed', true, '{US}'), ('t740-member', false, '{US}');
insert into public.stories (user_id, title, slug, category_id, language_code, rating, visibility,
  first_published_at, classic_author_id, first_published_year, hidden_in_countries)
select '00000000-0000-4000-8000-000000000001', slug, slug,
  (select categories.id from public.categories order by categories.slug limit 1), 'en', 'all_ages', 'public', now(),
  case when is_classic then '00000000-0000-4000-9400-000000000740'::uuid end,
  case when is_classic then 1880 end, closed_in
from books;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c740000' || row_number() over (order by slug), 1, 'One', 'It was cold.', 3,
  'published', 'One', 'It was cold.', 3, now()
from public.stories join books using (slug);

/** What the picture of one test book may show. */
create function pg_temp.card(book text) returns jsonb language sql as $$
  select public.link_card_story_details(stories.id) from public.stories where stories.slug = book;
$$;

/* ---------- 2. What each picture shows ---------- */

select is(pg_temp.card('t740-open') ->> 'opening', 'It was cold.', 'a classic open in every country quotes its opening');
select is(pg_temp.card('t740-closed') ->> 'opening', null, 'one that is closed in a country quotes nothing');
select is(pg_temp.card('t740-closed') ->> 'title', 't740-closed', 'it still shows its title');
select is(pg_temp.card('t740-closed') ->> 'writer', 'Test Author', 'its author');
select is(pg_temp.card('t740-closed') ->> 'year', '1880', 'and its year');
select is(pg_temp.card('t740-member') ->> 'opening', null, 'a member''s story quotes nothing, as before');

/* ---------- 3. A book that closes or opens later ---------- */

/** Every picture counts as drawn from what it may show now. */
create function pg_temp.draw_cards() returns void language sql as $$
  update public.link_cards set stale = false, claimed_at = null, file_path = gen_random_uuid() || '.png',
    alt_text = 'A card', drawn_version = public.link_card_fingerprint(public.link_card_details(subject_kind, subject_id));
$$;
/** The opening in the details the worker is given for the one book that is due, or why there is none. */
create function pg_temp.drawn_again(book text) returns text language sql as $$
  select coalesce(card -> 'details' ->> 'opening', 'no opening')
  from jsonb_array_elements(public.link_card_worker_claim(50) -> 'due') as card
  where card -> 'details' ->> 'title' = book;
$$;
select pg_temp.draw_cards();
update public.stories set hidden_in_countries = '{US}' where slug = 't740-open';
select is(pg_temp.drawn_again('t740-open'), 'no opening', 'closing a book draws its picture again, without the line');
select pg_temp.draw_cards();
update public.stories set hidden_in_countries = '{}' where slug = 't740-open';
select is(pg_temp.drawn_again('t740-open'), 'It was cold.', 'opening it everywhere brings the line back');
select pg_temp.draw_cards();
update public.stories set hidden_in_countries = '{US,MX}' where slug = 't740-closed';
select is(pg_temp.drawn_again('t740-closed'), null, 'one more country changes nothing, so nothing is drawn');

/* ---------- 4. Who may call it ---------- */

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.link_card_story_details(gen_random_uuid())', '42501', null, 'a member can''t call it');
select throws_ok('select public.link_card_worker_claim(1)', '42501', null, 'nor take the pictures that are due');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok('select public.link_card_story_details(gen_random_uuid())', '42501', null, 'a visitor can''t call it');
select throws_ok('select public.link_card_worker_claim(1)', '42501', null, 'nor take the pictures that are due either');

select * from finish();
rollback;
