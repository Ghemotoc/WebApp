-- Database tests for the first pieces that wait for a comment, on Staff › Metrics (S1-E15-08;
-- CLAUDE.md rule 1).
-- What it proves:
-- - a member's first piece from the last 14 days is listed until another member comments;
-- - the writer's own comment and a deleted comment leave it there;
-- - second pieces, older ones, works only some people can open, comments off or paused, removed
--   pieces, test accounts and closed accounts are left out;
-- - the longest wait comes first, with the public name only and no ID, rating or age;
-- - the owner and admins read the list (allowed); a moderator, support, a member and a visitor
--   don't (denied).
-- Test data: seed personas, which lose their test-account mark here; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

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
create function pg_temp.comment_on(chapter uuid, persona_number integer, written timestamptz) returns uuid language sql as $$
  insert into public.comments (user_id, chapter_id, body, created_at)
  values (pg_temp.persona(persona_number), chapter, 'Loved this.', written) returning id;
$$;

-- The list as the owner sees it: its story titles, in order.
create function pg_temp.answer() returns jsonb language plpgsql as $$
declare
  found_pieces jsonb;
begin
  perform pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
  found_pieces := public.admin_first_pieces_waiting();
  perform set_config('role', 'postgres', true);
  return found_pieces;
end;
$$;
create function pg_temp.titles() returns text[] language sql as $$
  select array(select piece ->> 'story_title'
               from jsonb_array_elements(pg_temp.answer() -> 'pieces') with ordinality as listed (piece, place)
               order by place);
$$;

/* ---------- 1. Which pieces wait ---------- */

select is(pg_temp.answer(), '{"total": 0, "pieces": []}'::jsonb, 'with only test accounts nothing waits');

update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona', email_confirmed_at = coalesce(email_confirmed_at, now())
where id in (select pg_temp.persona(number) from generate_series(1, 5) as number);
create temporary table first_out on commit drop as
select pg_temp.publish(1, 'Two days', array[2, 1]) as id;
select pg_temp.publish(2, 'Six days', array[6]);
select pg_temp.publish(3, 'Twenty days', array[20, 3]);
select is(pg_temp.titles(), array['Six days', 'Two days'],
  'first pieces from the last 14 days, longest wait first; not a second piece, nor an older first one');
select is((pg_temp.answer() ->> 'total')::integer, 2, 'and their number');

/* ---------- 2. Who answers ---------- */

select pg_temp.comment_on((select id from first_out), 1, now());
select is(cardinality(pg_temp.titles()), 2, 'the writer''s own comment leaves it on the list');
create temporary table answered on commit drop as
select pg_temp.comment_on((select id from first_out), 3, now()) as id;
select is(pg_temp.titles(), array['Six days'], 'a comment by another member takes it off');
update public.comments set deleted_at = now(), deleted_by = 'author', body = '' where id = (select id from answered);
select is(cardinality(pg_temp.titles()), 2, 'and it is back when that comment is deleted');

/* ---------- 3. What is left out ---------- */

update public.stories set visibility = 'private' where title = 'Two days';
select is(pg_temp.titles(), array['Six days'], 'a work only the writer can open is left out');
update public.stories set visibility = 'public', comments_enabled = false where title = 'Two days';
select is(pg_temp.titles(), array['Six days'], 'so is one with comments off');
update public.stories set comments_enabled = true, comments_paused_until = now() + interval '1 day' where title = 'Two days';
select is(pg_temp.titles(), array['Six days'], 'and one whose writer paused comments');
update public.stories set comments_paused_until = now() - interval '1 minute' where title = 'Two days';
select is(cardinality(pg_temp.titles()), 2, 'until the pause ends');
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
  values (pg_temp.persona(1), pg_temp.persona(8), 'chapter', (select id from first_out), 'hidden', 'Test.');
select ok(not ((pg_temp.answer() -> 'pieces')::text ~ 'p0101'), 'a hidden chapter is left out');
delete from public.moderated_items where item_id = (select id from first_out);
update public.profiles set deleted_at = now() where id = pg_temp.persona(1);
select is(pg_temp.titles(), array['Six days'], 'a deleted account''s piece is left out');
update public.profiles set deleted_at = null where id = pg_temp.persona(1);

/* ---------- 4. What the list says ---------- */

update public.profiles set pen_name = 'Ana Pana' where id = pg_temp.persona(1);
update public.profiles set pen_name = null where id = pg_temp.persona(2);
select is((select array[piece ->> 'writer_name', piece ->> 'chapter_title', piece ->> 'chapter_code'] from jsonb_array_elements(pg_temp.answer() -> 'pieces') as piece
           where piece ->> 'story_title' = 'Two days'),
  (select array['Ana Pana', 'One', code] from public.chapters where id = (select id from first_out)),
  'the pen name, the chapter''s title and its address');
select is((select piece ->> 'writer_name' from jsonb_array_elements(pg_temp.answer() -> 'pieces') as piece
           where piece ->> 'story_title' = 'Six days'),
  (select '@' || handle from public.profiles where id = pg_temp.persona(2)), 'the username when there is no pen name');
select is((select array(select jsonb_object_keys(pg_temp.answer() -> 'pieces' -> 0) order by 1)),
  array['chapter_code', 'chapter_title', 'published_at', 'story_slug', 'story_title', 'writer_name'],
  'and nothing else: no rating, no age, no email');
select ok(pg_temp.answer()::text !~ '00000000-0000-4000-', 'with no ID anywhere in the answer');
update public.stories set title_hidden_at = now() where title = 'Six days';
select ok(not ('Six days' = any (pg_temp.titles())) and cardinality(pg_temp.titles()) = 2, 'a title staff hid stays hidden');
update public.chapters set published_title = null where id = (select id from first_out);
select is((select piece -> 'chapter_title' from jsonb_array_elements(pg_temp.answer() -> 'pieces') as piece
           where piece ->> 'story_title' = 'Two days'), 'null'::jsonb, 'a chapter without a title says so');

/* ---------- 5. Who may read it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000008');
select lives_ok($$ select public.admin_first_pieces_waiting() $$, 'allowed: the owner reads the list');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_first_pieces_waiting() $$, 'allowed: an admin reads it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_first_pieces_waiting() $$, '42501', null, 'denied: a moderator doesn''t');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok($$ select public.admin_first_pieces_waiting() $$, '42501', null, 'denied: nor does support');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_first_pieces_waiting() $$, '42501', null, 'denied: nor does a member');
select ok(not has_function_privilege('anon', 'public.admin_first_pieces_waiting()', 'execute'), 'denied: a visitor can''t call it');

select * from finish();
rollback;
