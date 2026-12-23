-- Database tests for a poem's settings in the chapter editor (NEWLOOK-7b; board D15; CLAUDE.md
-- rules 1 and 18).
-- What it proves:
-- - set_chapter_line_numbers() turns the reader's line numbers on for the writer's own chapter
--   only, and get_chapter() answers show_line_numbers;
-- - set_chapter_rating() keeps a poem's rating the same as its book's (stored as null) or higher,
--   refuses lower, and only the writer may change it;
-- - a poem rated above its book is hidden from a reader younger than its rating
--   (chapter_is_readable through readable_chapter), opens for a reader old enough and always for
--   its writer; a writer of 17 may rate a poem up to 16+, never 18+ (ADULT-18a; Robert, 22 Dec
--   2026, replaces 4 Dec 2026; the whole rule is in test 590);
-- - a visitor is asked the 18+ question first for an 18+ poem in a book rated lower;
-- - visitors can't call either setter.
-- No new table or policy: the two chapters columns are read through chapters_select_own and
-- get_chapter(), as the other chapter settings.
begin;

create extension if not exists pgtap with schema extensions;

select plan(18);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's (…01) All ages seed story and teen_17's (…02) 13+ book of poems each get a
-- published poem (the seed has no chapters).
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'poem0001', 1,
   'Imn', 'x', 4, 'published', 'Imn', E'Caloriferul cântă la șase,\nun imn de fier.', 7, now(), 'poem'),
  ('00000000-0000-4000-9000-000000000003', '00000000-0000-4000-8000-000000000002', 'poem0002', 1,
   'Bloc', 'x', 3, 'published', 'Bloc', 'Scara trei, etajul patru.', 4, now(), 'poem');
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000003');

/* ---------- 1. Line numbers ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_line_numbers('poem0001', true), 'ok',
  'the writer turns the line numbers on');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.set_chapter_line_numbers('poem0001', false), 'not_found',
  'another member can''t change someone else''s chapter');
select is((public.get_chapter('statia-meteo-seed01', 'poem0001') ->> 'show_line_numbers')::boolean, true,
  'readers are told to show the line numbers');

/* ---------- 2. The poem's own rating ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_rating('poem0001', 'all_ages'), 'ok', 'the same rating as the book is allowed');
select is((select own_rating::text from public.chapters where code = 'poem0001'), null,
  'the same rating as the book is stored as "same as the book"');
select is(public.set_chapter_rating('poem0001', '16_plus'), 'ok', 'a higher rating is allowed');
select is((select own_rating::text from public.chapters where code = 'poem0001'), '16_plus',
  'the higher rating is kept');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.set_chapter_rating('poem0002', 'all_ages'), 'below_book',
  'a rating below the book''s is refused');
select is(public.set_chapter_rating('poem0002', '18_plus'), 'too_high_for_age',
  'a 17-year-old writer can''t rate their own poem 18+');
select is(public.set_chapter_rating('poem0002', '16_plus'), 'ok',
  'but may rate it 16+');
-- readable_chapter() is internal (no grant to members): it is called as the owner with the
-- member's claims still set, so auth.uid() and age_band() answer for that member.
reset role;
select is((select count(*)::int from public.readable_chapter('scrisori-din-cutia-postala-seed03', 'poem0002')), 1,
  'the writer still opens their own 16+ poem');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.set_chapter_rating('poem0001', '18_plus'), 'not_found',
  'nobody else can change a poem''s rating');

/* ---------- 3. Who opens a poem rated above its book ---------- */

-- kid_14_ok (…03) is 15: the All ages book opens, its 16+ poem doesn't.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
reset role;
select is((select count(*)::int from public.readable_chapter('statia-meteo-seed01', 'poem0001')), 0,
  'a 15-year-old can''t open a 16+ poem in an All ages book');
-- teacher (…07) is an adult.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
reset role;
select is((select count(*)::int from public.readable_chapter('statia-meteo-seed01', 'poem0001')), 1,
  'an adult opens it');

-- A visitor answers the 18+ question first for an 18+ poem in an All ages book.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
-- Asserted, not bare: a bare row reading "ok" is taken for a TAP line.
select is(public.set_chapter_rating('poem0001', '18_plus'), 'ok', 'the writer rates the poem Adult');
select pg_temp.sign_out();
select is((public.get_chapter('statia-meteo-seed01', 'poem0001') ->> 'needs_adult_answer')::boolean, true,
  'a visitor is asked whether they are 18 before an 18+ poem in a lower-rated book');

/* ---------- 4. Visitors can't call the setters ---------- */

select throws_ok($$ select public.set_chapter_line_numbers('poem0001', true) $$, '42501', null,
  'a visitor can''t change line numbers');
select throws_ok($$ select public.set_chapter_rating('poem0001', '18_plus') $$, '42501', null,
  'a visitor can''t change a rating');

select * from finish();
rollback;
