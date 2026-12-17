-- Database tests: a classic's Label cover takes the colour its load pack chooses (story
-- CLASSIC-COLOUR-1; Robert, 17 Dec 2026: scripture covers in the darkest colour, Ink).
-- Migration classiccolour1_classic_cover_colour_from_pack.
-- What it proves:
-- - set_classic_cover_colour() gives a classic's drawn Label cover the chosen colour, background
--   and design alike, and says whether anything changed (a second run changes nothing);
-- - a key outside the twelve new-look colours is refused (22023);
-- - a writer's own story and a classic whose cover is no longer a Label are left as they are;
-- - members can't call it: only the classics loader (the database owner) does.
-- Personas: adult_writer (…01) holds the test stories. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(10);

-- The SQLSTATE a statement raises, or null when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return null;
exception when others then
  return sqlstate;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Three stories with drawn covers in Sky: a classic with a Label (the loader's case), a classic
-- whose cover is a Big title, and a writer's own story with a Label. A fresh database has no
-- classics account, so a seed writer holds them here.
insert into public.classic_authors (name, died_year) values ('Scripture Author 538', null);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
    completion_status, rating, classic_author_id, cover_kind, cover_style, cover_design,
    cover_background, cover_accent)
select '00000000-0000-4000-8000-000000000001', slug, title, 'x', 'ro',
    (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages',
    case when is_classic then (select id from public.classic_authors where name = 'Scripture Author 538') end,
    'drawn', style::public.cover_style, 'sky', 'sky', 'ink'
from (values ('colour-538-label', 'Psalms 538', true, 'label'),
             ('colour-538-big-title', 'Proverbs 538', true, 'big_title'),
             ('colour-538-writer', 'My own story 538', false, 'label'))
  as wanted (slug, title, is_classic, style);

/* ---------- 1. The loader's case: a classic's Label cover ---------- */

select ok(public.set_classic_cover_colour((select id from public.stories where slug = 'colour-538-label'), 'ink'),
  'a classic''s Label cover takes the pack''s colour');
select results_eq(
  $$ select cover_background, cover_design from public.stories where slug = 'colour-538-label' $$,
  $$ values ('ink'::text, 'ink'::text) $$,
  'the cover''s background and design are both Ink');
select ok(not public.set_classic_cover_colour((select id from public.stories where slug = 'colour-538-label'), 'ink'),
  'a second run with the same colour changes nothing');

/* ---------- 2. What it refuses or leaves alone ---------- */

select is(pg_temp.refusal($$ select public.set_classic_cover_colour(
    (select id from public.stories where slug = 'colour-538-label'), 'black') $$),
  '22023', 'a colour outside the twelve is refused');
select is(pg_temp.refusal($$ select public.set_classic_cover_colour(
    (select id from public.stories where slug = 'colour-538-label'), null) $$),
  '22023', 'an empty colour is refused');
select ok(not public.set_classic_cover_colour((select id from public.stories where slug = 'colour-538-writer'), 'ink'),
  'a writer''s own story is not a classic, so nothing changes');
select is((select cover_background from public.stories where slug = 'colour-538-writer'), 'sky',
  'the writer''s cover keeps its colour');
select ok(not public.set_classic_cover_colour((select id from public.stories where slug = 'colour-538-big-title'), 'ink'),
  'a classic whose cover is no longer a Label is left alone');
select is((select cover_background from public.stories where slug = 'colour-538-big-title'), 'sky',
  'the Big title cover keeps its colour');

/* ---------- 3. Members can't call it ---------- */

select set_config('role', 'authenticated', true),
       set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select is(pg_temp.refusal($$ select public.set_classic_cover_colour(
    (select id from public.stories where slug = 'colour-538-label'), 'sky') $$),
  '42501', 'a member can''t change a classic''s cover colour');
reset role;

select * from finish();
rollback;
