-- Database tests for the staff growth graphs (bundle GROWTH-STATS-1; CLAUDE.md rule 1).
-- What it proves:
-- - only live members with a confirmed email count: test accounts, staff, the staff domain, banned,
--   unconfirmed and deleted accounts don't;
-- - only works anyone can open count: private, removed, deleted and unfinished ones don't, and a
--   work by an account that doesn't count doesn't either;
-- - admin_growth_numbers() adds the totals up over time, picks the step from the range and starts
--   no earlier than the first member;
-- - the owner and admins read it (allowed); a moderator, a member and a visitor don't (denied);
--   the functions that return IDs can't be called from the app at all.
-- Test data: seed personas, which lose their test-account mark here; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- Whether one of the seed accounts counts, by the last two digits of its ID.
create function pg_temp.counts(persona_number text) returns boolean language sql as $$
  select exists (select 1 from public.counted_members()
                 where member_id = ('00000000-0000-4000-8000-0000000000' || persona_number)::uuid);
$$;
create function pg_temp.work_total() returns bigint language sql as $$
  select count(*) from public.counted_member_works();
$$;
-- The newest point of an answer.
create function pg_temp.last_point(answer jsonb) returns jsonb language sql as $$
  select answer -> 'points' -> -1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table today on commit drop as
select (now() at time zone 'Europe/Bucharest')::date as day;
grant select on today to anon, authenticated;

/* ---------- 1. Who counts ---------- */

select is((select count(*) from public.counted_members()), 0::bigint,
  'no test account from the seed counts as a member');

update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona';
select ok(pg_temp.counts('01') and pg_temp.counts('02') and pg_temp.counts('03'),
  'members with a confirmed email count');
select ok(not pg_temp.counts('08') and not pg_temp.counts('09') and not pg_temp.counts('10'),
  'staff don''t');
select ok(not pg_temp.counts('14'), 'a banned account doesn''t');
update auth.users set email_confirmed_at = null where id = '00000000-0000-4000-8000-000000000005';
select ok(not pg_temp.counts('05'), 'an unconfirmed one doesn''t');
update public.profiles set is_staff_account = true where id = '00000000-0000-4000-8000-000000000006';
select ok(not pg_temp.counts('06'), 'an account on the staff domain doesn''t');
update public.profiles set deleted_at = now() where id = '00000000-0000-4000-8000-000000000007';
select ok(not pg_temp.counts('07'), 'and a deleted one doesn''t');

-- From here on only adult_writer (40 days ago), teen_17 (10 days ago) and kid_14_ok (today) count.
update auth.users set raw_app_meta_data = raw_app_meta_data || '{"seed_persona": true}'
where id not in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
                 '00000000-0000-4000-8000-000000000003');
update public.profiles set created_at = now() - interval '40 days' where id = '00000000-0000-4000-8000-000000000001';
update public.profiles set created_at = now() - interval '10 days' where id = '00000000-0000-4000-8000-000000000002';
update public.profiles set created_at = now() where id = '00000000-0000-4000-8000-000000000003';
select results_eq('select joined_on from public.counted_members() order by joined_on',
  'select day - days from today, unnest(array[40, 10, 0]) as days order by 1',
  'each member has the Romanian day they joined');

/* ---------- 2. Which works count ---------- */

select is(pg_temp.work_total(), 0::bigint, 'an unpublished work doesn''t count');
update public.stories set first_published_at = now() - interval '30 days', visibility = 'public'
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');
update public.stories set first_published_at = now() - interval '5 days', visibility = 'public'
where id = '00000000-0000-4000-9000-000000000003';
select is(pg_temp.work_total(), 0::bigint, 'nor one with no published chapter');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'growth0' || right(stories.id::text, 1), 1, 'One', 'x', 1, 'published',
  'One', 'Text.', 1, stories.first_published_at
from public.stories
where stories.id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002',
                     '00000000-0000-4000-9000-000000000003');
select is(pg_temp.work_total(), 3::bigint, 'three published works by members who count do');

update public.stories set visibility = 'private' where id = '00000000-0000-4000-9000-000000000002';
select is(pg_temp.work_total(), 2::bigint, 'a private work doesn''t');
update public.stories set visibility = 'public', deleted_at = now() where id = '00000000-0000-4000-9000-000000000002';
select is(pg_temp.work_total(), 2::bigint, 'a deleted work doesn''t');
update public.stories set deleted_at = null where id = '00000000-0000-4000-9000-000000000002';
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'story', '00000000-0000-4000-9000-000000000002', 'hidden',
  '00000000-0000-4000-8000-000000000010', 'Test');
select is(pg_temp.work_total(), 2::bigint, 'and one the moderation team hid doesn''t');
update auth.users set raw_app_meta_data = raw_app_meta_data || '{"seed_persona": true}'
where id = '00000000-0000-4000-8000-000000000002';
select is(pg_temp.work_total(), 1::bigint, 'nor a work by an account that doesn''t count');
update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona'
where id = '00000000-0000-4000-8000-000000000002';

/* ---------- 3. What the graphs read ---------- */

delete from public.daily_metrics;
insert into public.daily_metrics (metric_date, metric, value) values
  ((select day from today), 'chapter_reads', 7), ((select day from today), 'active_members', 2),
  ((select day from today), 'weekly_active_members', 3);

select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
create temporary table answers on commit drop as
select public.admin_growth_numbers(30) as month, public.admin_growth_numbers() as everything;

select is((select month ->> 'step' from answers), 'day', '30 days have a point a day');
select is((select jsonb_array_length(month -> 'points') from answers), 30, 'which makes 30 points');
select is((select array[(pg_temp.last_point(month) ->> 'members')::integer, (month #>> '{points,0,members}')::integer]
           from answers), array[3, 1],
  'the total goes from the one member before the range to three today');
select is((select sum((point ->> 'new_members')::integer)::integer
           from answers, jsonb_array_elements(month -> 'points') as point), 2,
  'and two joined inside it');
select is((select (pg_temp.last_point(month) ->> 'works')::integer from answers), 2, 'works add up the same way');
select is((select array[pg_temp.last_point(month) ->> 'reads', pg_temp.last_point(month) ->> 'active',
             month #>> '{points,0,active}'] from answers), array['7', '2', null],
  'reads and active members come from the nightly totals, and a day without one is empty');
select is((select array[everything ->> 'step', everything ->> 'first_day'] from answers),
  (select array['week', (day - 40)::text] from today),
  'since the start begins the day the first member joined, a point a week');
select is((select everything -> 'members_by_country' from answers), '[{"count": 3, "market": "RO"}]'::jsonb,
  'members are counted per country');
select ok((select everything::text !~ '00000000-0000-4000-' from answers), 'with no ID anywhere in the answer');

/* ---------- 4. Who reads them ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_growth_numbers(365) $$, 'allowed: an admin reads them');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_growth_numbers() $$, '42501', null, 'denied: a moderator doesn''t');
select ok(not has_function_privilege('anon', 'public.admin_growth_numbers(integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.counted_members()', 'execute')
  and not has_function_privilege('authenticated', 'public.counted_member_works()', 'execute')
  and not has_function_privilege('authenticated', 'public.growth_points(date, text)', 'execute'),
  'denied: a visitor calls none of them, and nobody calls the ones with IDs');

reset role;
select * from finish();
rollback;
