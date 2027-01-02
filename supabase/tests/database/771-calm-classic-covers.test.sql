-- Database tests for classic covers without the strong blue (S1-E20-06).
-- What must hold: classic_cover_colour() never answers 'blue', an ID that was not blue keeps its
-- color, an ID that was blue takes another one and always the same, and a writer can still pick
-- blue for their own story.
-- Test data: 2,000 made-up IDs and one story by a seed writer, removed with the transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

/* ---------- 0. Test data ---------- */

-- The same 2,000 IDs every run, with the color the rule of 4 December 2026 gave each one.
create temporary table ids as
select made.id,
  (array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise', 'sky',
         'blue', 'lilac', 'pink'])[
    1 + (('x' || lpad(substr(md5(made.id::text), 1, 8), 16, '0'))::bit(64)::bigint % 12)::int]
    as old_colour
from (select md5('calm771-' || n)::uuid as id from generate_series(1, 2000) as n) as made;

/* ---------- 1. The rule ---------- */

select is(
  (select count(*)::integer from ids where public.classic_cover_colour(id) = 'blue'), 0,
  'no classic takes the strong blue');
select is(
  (select count(*)::integer from ids
   where old_colour <> 'blue' and public.classic_cover_colour(id) <> old_colour), 0,
  'a classic that was not blue keeps its color');
select ok(
  (select count(*) > 0 and bool_and(public.classic_cover_colour(id) = any (array['ink', 'violet',
     'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise', 'sky', 'lilac', 'pink']))
   from ids where old_colour = 'blue'),
  'an ID that was blue takes another color');
select is(
  (select count(distinct public.classic_cover_colour(id))::integer
   from ids where old_colour = 'blue'), 11,
  'and those IDs spread over all the other colors');

/* ---------- 2. A writer's choice ---------- */

insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  cover_kind, cover_design, cover_background, cover_accent)
values ('00000000-0000-4000-9771-000000000001', '00000000-0000-4000-8000-000000000001',
  'calm771-own', 'Blue by choice', 'ro',
  (select id from public.categories where slug = 'fiction'), 'all_ages', 'drawn', 'blue', 'blue',
  'yellow');

select is(
  (select cover_background from public.stories where slug = 'calm771-own'), 'blue',
  'a writer can still give their own story a blue cover');

select * from finish();
rollback;
