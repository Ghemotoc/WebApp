-- Database tests for the threads a member follows and the new threads of each forum and space
-- (story S1-E16-39; CLAUDE.md rules 1, 6 and 15).
-- What it proves:
-- - my_followed_threads() lists the caller's own follows only, the latest post first, with the
--   first new post and how many are new; how_many limits it, and a visitor may not ask;
-- - a thread behind a block, one the team hid and one in a space they may no longer read all drop out
--   of the list and out of the counts;
-- - forum_new_thread_counts() counts threads, not posts, for the forum, the category above it and
--   a space's forum, never one's own posts, and stops once the threads are read.
-- Personas: adult_writer (…01, writes) and teacher (…07, reads). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create temporary table named (label text primary key, value text) on commit drop;
grant all on named to anon, authenticated;
create function pg_temp.named(wanted text) returns bigint language sql as $$
  select value::bigint from named where label = wanted;
$$;
-- The numbers of the caller's followed threads, as the page lists them.
create function pg_temp.followed() returns jsonb language sql as $$
  select jsonb_path_query_array(public.my_followed_threads(), '$[*].number');
$$;
-- How many threads are new in one forum for the caller, or null when it isn't in the answer.
create function pg_temp.new_in(wanted_slug text) returns integer language sql as $$
  select (row_data ->> 'new_count')::integer from jsonb_array_elements(public.forum_new_thread_counts()) as row_data
  where row_data ->> 'forum_slug' = wanted_slug;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. The threads: two in a forum, one in a space for its members only ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'first', public.start_forum_thread('first-chapters', 'Primul fir', 'Prima postare.') ->> 'thread_number';
insert into named select 'second', public.start_forum_thread('first-chapters', 'Al doilea fir', 'Prima postare.') ->> 'thread_number';
select public.reply_to_forum_thread(pg_temp.named('first'), 'A doua postare.');
select public.create_space('Cercul firelor zq', 'Fire și povești.', '', 'members', 'open', 'members');
insert into named select 'space', public.start_forum_thread(
  'space-cercul-firelor-zq', 'Fir din cerc', 'Prima postare.') ->> 'thread_number';
select is(public.forum_new_thread_counts(), '[]'::jsonb, 'one''s own threads and posts are never new to oneself');

-- One transaction has one clock, so the posts get their own times here.
reset role;
update public.forum_threads set last_post_at = now() + interval '1 minute' where thread_number = pg_temp.named('second');
update public.forum_threads set last_post_at = now() + interval '2 minutes' where thread_number = pg_temp.named('first');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.join_space('cercul-firelor-zq');
select is(pg_temp.followed(), '[]'::jsonb, 'someone who follows nothing gets an empty list, whatever others follow');
select public.follow_forum_thread(pg_temp.named('first'), true);
select public.follow_forum_thread(pg_temp.named('second'), true);
select public.follow_forum_thread(pg_temp.named('space'), true);

/* ---------- 2. What the list says ---------- */

select is(pg_temp.followed(), jsonb_build_array(pg_temp.named('first'), pg_temp.named('second'), pg_temp.named('space')),
  'the followed threads come with the latest post first');
select is(public.my_followed_threads() -> 0 ->> 'title', 'Primul fir', 'each with its title');
select is(public.my_followed_threads() -> 0 -> 'first_unread_post', '1'::jsonb, 'the first post that is new');
select is(public.my_followed_threads() -> 0 -> 'new_count', '2'::jsonb, 'and how many are');
select is(jsonb_array_length(public.my_followed_threads(1)), 1, 'how_many limits the list');
select is(jsonb_array_length(public.my_followed_threads(0)), 1, 'and never asks for fewer than one');

/* ---------- 3. What is new in each forum ---------- */

select is(pg_temp.new_in('first-chapters'), 2, 'a forum counts its threads with something new, not the posts');
select is(pg_temp.new_in('writing-craft'), 2, 'the category above it counts them too');
select is(pg_temp.new_in('book-talk'), null, 'a forum with nothing new isn''t in the answer');
select is(pg_temp.new_in('space-cercul-firelor-zq'), 1,
  'a space is counted under the slug of its forum');
select public.mark_forum_thread_read(pg_temp.named('first'), 2);
select is(pg_temp.new_in('first-chapters'), 1, 'a thread that was read is no longer counted');
select is(public.my_followed_threads() -> 0 -> 'new_count', '0'::jsonb, 'and has nothing new in the list');

/* ---------- 4. What the caller can't see any more ---------- */

-- A 16+ space is read by everybody, so it becomes one that only its members read before they leave.
reset role;
update public.spaces set age_group = 'under_16', readers = 'members' where slug = 'cercul-firelor-zq';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.leave_space('cercul-firelor-zq');
select ok(not pg_temp.followed() @> jsonb_build_array(pg_temp.named('space')), 'a thread of a space the member may no longer read drops out');
select is(pg_temp.new_in('space-cercul-firelor-zq'), null, 'and the space drops out of the counts');
reset role;
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
select forum_threads.user_id, 'forum_thread', forum_threads.id, 'hidden', '00000000-0000-4000-8000-000000000001', 'Test.'
from public.forum_threads where thread_number = pg_temp.named('second');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.followed(), jsonb_build_array(pg_temp.named('first')), 'and so does one the team has hidden');
select is(pg_temp.new_in('first-chapters'), null, 'and out of the counts');
select is(pg_temp.new_in('writing-craft'), null, 'and out of the category above');
-- A thread of the reader's own, with a reply from the writer who blocks them next.
reset role;
delete from public.forum_thread_reads where user_id='00000000-0000-4000-8000-000000000007';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.new_in('first-chapters'), 1, 'with its read marks gone, the first thread is new again');
insert into named select 'mine', public.start_forum_thread('book-talk', 'Firul meu', 'Al meu.') ->> 'thread_number';
select public.follow_forum_thread(pg_temp.named('mine'), true);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.reply_to_forum_thread(pg_temp.named('mine'), 'Raspuns.');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.new_in('book-talk'), 1, 'and a reply in the reader''s own thread is new');
reset role;
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.followed(), jsonb_build_array(pg_temp.named('mine')), 'a block takes the writer''s thread away and keeps the reader''s own');
select is(pg_temp.new_in('first-chapters'), null, 'and takes that thread out of the counts');
select is(coalesce(pg_temp.new_in('book-talk'),0) + (public.my_followed_threads()->0->>'new_count')::int, 0, 'and the blocked member''s reply no longer counts as new');

/* ---------- 5. A visitor ---------- */

select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
select throws_ok($$ select public.my_followed_threads() $$, '42501', null, 'a visitor may not ask for followed threads');
select throws_ok($$ select public.forum_new_thread_counts() $$, '42501', null, 'nor for new threads');

select * from finish();
rollback;
