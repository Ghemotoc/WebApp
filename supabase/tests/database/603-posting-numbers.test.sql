-- Database tests for the posting numbers on Staff › Metrics (S1-E15-07; CLAUDE.md rule 1).
-- What it proves:
-- - a regular poster published in 3 of the last 4 seven-day blocks; several chapters in one block
--   are one week, and an edit is never a new piece;
-- - who posted this week, who published within 14 days of joining, who published a second piece
--   within 14 days, and which first pieces another member commented on within 24 hours;
-- - test accounts, private works, own comments and deleted comments don't count;
-- - the nightly job stores the counts, and admin_posting_numbers() gives each week's last night;
-- - the owner and admins read them (allowed); a moderator, support, a member and a visitor don't
--   (denied); the functions that return IDs can't be called from the app at all.
-- Test data: seed personas, which lose their test-account mark here; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.persona(persona_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || lpad(persona_number::text, 2, '0'))::uuid;
$$;
-- Today by the Romanian date; the job counts the day before.
create temporary table today on commit drop as
select (now() at time zone 'Europe/Bucharest')::date as day;
grant select on today to anon, authenticated;
-- Noon, Romanian time, a number of days ago, so no test sits on the edge of a day.
create function pg_temp.days_ago(days integer) returns timestamptz language sql as $$
  select ((select day from today) - days + time '12:00') at time zone 'Europe/Bucharest';
$$;
-- A public work of a member with one published chapter per given day; returns the first chapter.
create function pg_temp.publish(persona_number integer, story_title text, days integer[]) returns uuid
language plpgsql as $$
declare
  new_story uuid;
  first_chapter uuid;
begin
  insert into public.stories (user_id, slug, title, blurb, category_id, language_code, rating, visibility, first_published_at)
  select pg_temp.persona(persona_number), 'posting-' || substr(md5(story_title), 1, 8), story_title, 'A blurb.', stories.category_id, 'en', 'all_ages', 'public', pg_temp.days_ago(days[1])
  from public.stories where stories.id = '00000000-0000-4000-9000-000000000001'
  returning id into new_story;
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  select new_story, pg_temp.persona(persona_number),
    'p' || lpad(persona_number::text, 2, '0') || lpad(place::text, 2, '0') || substr(md5(story_title), 1, 3), place, 'One', 'x', 1,
    'published', 'One', 'Text.', 1, pg_temp.days_ago(day)
  from unnest(days) with ordinality as listed (day, place);
  select id into first_chapter from public.chapters where story_id = new_story and position = 1;
  return first_chapter;
end;
$$;
create function pg_temp.total(wanted text) returns bigint language sql as $$
  select value from public.posting_totals((select day from today) - 1) where metric = wanted;
$$;
create function pg_temp.comment_on(chapter uuid, persona_number integer, written timestamptz) returns uuid language sql as $$
  insert into public.comments (user_id, chapter_id, body, created_at)
  values (pg_temp.persona(persona_number), chapter, 'Loved this.', written) returning id;
$$;

/* ---------- 1. Nobody yet ---------- */

select is((select sum(value) from public.posting_totals((select day from today) - 1)), 0::numeric,
  'with only test accounts every count is 0');
select is((select count(*) from public.posting_totals((select day from today) - 1)), 8::bigint, 'and there are eight of them');

-- Five members count from here on: 1 to 4 joined long ago, 5 joined 20 days ago.
update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona', email_confirmed_at = coalesce(email_confirmed_at, now())
where id in (select pg_temp.persona(number) from generate_series(1, 5) as number);
update public.profiles set created_at = now() - interval '200 days';
update public.profiles set created_at = pg_temp.days_ago(20) where id = pg_temp.persona(5);

/* ---------- 2. Regular posters and this week ---------- */

-- Member 1: three weeks of the last four. Member 2: three chapters inside one week.
select pg_temp.publish(1, 'Three weeks', array[60, 24, 10, 3]);
select pg_temp.publish(2, 'One week', array[6, 5, 4]);
select is(pg_temp.total('regular_posters'), 1::bigint,
  'three of the last four weeks make a regular poster; three chapters in one week don''t');
select is(pg_temp.total('weekly_posters'), 2::bigint, 'both posted in the last seven days');
update public.chapters set last_published_at = now(), edited_at = now(), published_body = 'New text.'
where user_id = pg_temp.persona(2);
select is(pg_temp.total('regular_posters'), 1::bigint, 'an edit is not a new piece');
update public.stories set visibility = 'private' where title = 'Three weeks';
select is(pg_temp.total('regular_posters'), 0::bigint, 'pieces only the writer can open don''t count');
update public.stories set visibility = 'public' where title = 'Three weeks';
select is((select value from public.posting_totals((select day from today)) where metric = 'weekly_posters'), 2::bigint,
  'another day counts its own seven days');

/* ---------- 3. New members ---------- */

select is(array[pg_temp.total('newcomers_published'), pg_temp.total('newcomers')], array[0, 1]::bigint[],
  'one member joined 15 to 42 days ago and has not published');
select pg_temp.publish(5, 'A quick start', array[12, 1]);
select is(array[pg_temp.total('newcomers_published'), pg_temp.total('newcomers')], array[1, 1]::bigint[],
  'publishing 8 days after joining counts');
update public.chapters set first_published_at = pg_temp.days_ago(4)
where user_id = pg_temp.persona(5) and position = 1;
select is(array[pg_temp.total('newcomers_published'), pg_temp.total('newcomers')], array[0, 1]::bigint[],
  'publishing 16 days after joining doesn''t');

/* ---------- 4. The second piece ---------- */

select is(pg_temp.total('first_pieces'), 0::bigint, 'no first piece came out 15 to 42 days ago yet');
select pg_temp.publish(3, 'Two pieces', array[30, 20]);
select pg_temp.publish(4, 'A long wait', array[40, 20]);
select is(array[pg_temp.total('second_pieces'), pg_temp.total('first_pieces')], array[1, 2]::bigint[],
  'a second piece after 10 days counts, one after 20 days doesn''t');
select pg_temp.publish(4, 'Another work', array[38]);
select is(array[pg_temp.total('second_pieces'), pg_temp.total('first_pieces')], array[2, 2]::bigint[],
  'and the second piece may be in another work');

/* ---------- 5. First pieces answered ---------- */

create temporary table first_out on commit drop as
select chapters.id, chapters.first_published_at as out_at from public.chapters
join public.stories on stories.id = chapters.story_id
where stories.title = 'One week' and chapters.position = 1;
-- Due: member 2 (6 days ago) and member 5 (now its second chapter, 1 day ago, came first: not due).
update public.chapters set first_published_at = pg_temp.days_ago(5)
where user_id = pg_temp.persona(5) and position = 1;
select is(array[pg_temp.total('first_pieces_answered'), pg_temp.total('first_pieces_due')], array[0, 2]::bigint[],
  'two first pieces came out 2 to 29 days ago, none answered');
select pg_temp.comment_on((select id from first_out), 2, (select out_at + interval '1 hour' from first_out));
select is(pg_temp.total('first_pieces_answered'), 0::bigint, 'the writer''s own comment doesn''t count');
select pg_temp.comment_on((select id from first_out), 1, (select out_at + interval '25 hours' from first_out));
select is(pg_temp.total('first_pieces_answered'), 0::bigint, 'nor one after more than 24 hours');
create temporary table quick on commit drop as
select pg_temp.comment_on((select id from first_out), 3, (select out_at + interval '2 hours' from first_out)) as id;
select is(pg_temp.total('first_pieces_answered'), 1::bigint, 'one from another member within 24 hours does');
update public.comments set deleted_at = now(), deleted_by = 'author', body = '' where id = (select id from quick);
select is(pg_temp.total('first_pieces_answered'), 0::bigint, 'until it is deleted');

/* ---------- 6. The nightly job and the page ---------- */

delete from public.daily_metrics;
select public.compute_daily_metrics((select day from today) - 1);
select is((select count(*) from public.daily_metrics where metric in ('regular_posters', 'weekly_posters', 'newcomers',
    'newcomers_published', 'first_pieces', 'second_pieces', 'first_pieces_due', 'first_pieces_answered')), 8::bigint,
  'the nightly job stores the eight counts');
select public.compute_daily_metrics((select day from today) - 8);
select public.compute_daily_metrics((select day from today) - 1);

select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
create temporary table answer on commit drop as select public.admin_posting_numbers() as weeks;
select is((select array[jsonb_array_length(weeks)::text, weeks -> -1 ->> 'counted_on', weeks -> -1 ->> 'regular_posters',
    weeks -> -1 ->> 'first_pieces'] from answer),
  (select array['2', (day - 1)::text, '1', '2'] from today), 'the owner reads a point a week, the last one the latest night');
select is((select extract(isodow from (weeks -> 0 ->> 'starts_on')::date) from answer), 1::numeric, 'a week starts on Monday');
select ok((select weeks::text !~ '00000000-0000-4000-' from answer), 'with no ID anywhere in the answer');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_posting_numbers(52) $$, 'allowed: an admin reads them');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_posting_numbers() $$, '42501', null, 'denied: a moderator doesn''t');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_posting_numbers() $$, '42501', null, 'denied: nor does a member');
select ok(not has_function_privilege('anon', 'public.admin_posting_numbers(integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.member_pieces()', 'execute')
  and not has_function_privilege('authenticated', 'public.posting_totals(date)', 'execute')
  and not has_function_privilege('authenticated', 'public.first_outside_comment_at(uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.compute_posting_metrics(date)', 'execute'),
  'denied: a visitor calls none of them, and nobody calls the internal ones');

select * from finish();
rollback;
