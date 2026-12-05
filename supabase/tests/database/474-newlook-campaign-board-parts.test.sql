-- Database tests for the campaign landing page parts NEWLOOK-3d adds so the page matches board A10
-- of the website new look (migration 20270205100938_newlook_3d_board_parts).
-- What it proves:
-- - the hero takes an optional note under its buttons, up to 200 characters;
-- - landing_writers_this_month() says nothing under five writers and counts them from five,
--   leaving out a day with no words;
-- - visitors may ask for the count (allowed) but still can't read writing_days (denied).
-- Personas: seeded profiles write this month. Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- Step 1: the hero's note.
select is(
  (select longest from public.landing_block_field_rules() where block_kind = 'hero' and field_name = 'note'),
  200, 'the hero''s note holds up to 200 characters');
select is(
  (select is_required from public.landing_block_field_rules() where block_kind = 'hero' and field_name = 'note'),
  false, 'the hero''s note is optional, so saved pages still pass');

-- Step 2: the writer count. Start from an empty month so seeded rows don't count.
delete from public.writing_days where day >= date_trunc('month', public.romania_today())::date;
insert into public.writing_days (user_id, day, words)
select id, public.romania_today(), 1000 from public.profiles order by id limit 4;
select is(public.landing_writers_this_month(), null::bigint,
  'with four writers this month the writers line says nothing');
insert into public.writing_days (user_id, day, words)
select id, public.romania_today(), 1000 from public.profiles order by id offset 4 limit 1;
select is(public.landing_writers_this_month(), 5::bigint,
  'from five writers the count is how many wrote this month');
insert into public.writing_days (user_id, day, words)
select id, public.romania_today(), 0 from public.profiles order by id offset 5 limit 1;
select is(public.landing_writers_this_month(), 5::bigint,
  'a day with no words doesn''t count as a writer');

-- Step 3: a visitor may ask for the count, but can't read the rows behind it.
set local role anon;
select lives_ok('select public.landing_writers_this_month()',
  'a visitor can ask how many writers wrote this month');
select throws_ok('select count(*) from public.writing_days', '42501', null,
  'a visitor still can''t read writing_days');
reset role;

select * from finish();
rollback;
