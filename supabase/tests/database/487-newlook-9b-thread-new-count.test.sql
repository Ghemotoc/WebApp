-- Database tests for the thread list's new-post count (NEWLOOK-9b, board F03; S1-E8-04).
-- What it proves: forum_thread_header_json() carries `first_unread_post` (board F05);
-- forum_thread_summary_json() carries `new_count`, the number of posts new to
-- the caller, counted the same way as "New for you"; one's own posts are never new; reading
-- lowers the count; a visitor gets null. No policy changes, so no allowed/denied pair.
-- Personas: adult_writer (…01) and teacher (…07). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
create temporary table named (label text primary key, value text) on commit drop;
grant all on named to anon, authenticated;
create function pg_temp.named(wanted text) returns text language sql as $$
  select value from named where label = wanted;
$$;
-- The test's thread as the caller's forum list shows it.
create function pg_temp.listed() returns jsonb language sql as $$
  select thread from jsonb_array_elements((public.forum_thread_list('first-chapters')) -> 'threads') as thread
  where (thread ->> 'number') = pg_temp.named('thread');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The writer starts a thread and adds two replies: three posts in all.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into named select 'thread', (public.start_forum_thread('first-chapters', 'Câte sunt noi?', 'Prima postare.')) ->> 'thread_number';
select public.reply_to_forum_thread(pg_temp.named('thread')::bigint, 'A doua postare.');
select public.reply_to_forum_thread(pg_temp.named('thread')::bigint, 'A treia postare.');
select is(pg_temp.listed() -> 'new_count', '0'::jsonb, 'one''s own posts are never new');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.listed() -> 'new_count', '3'::jsonb, 'a reader who has seen nothing has three new posts');
select is(pg_temp.listed() -> 'new_count',
  (select item -> 'new_count' from jsonb_array_elements(public.forum_new_for_you(5, 'en')) as item
   where (item ->> 'number') = pg_temp.named('thread')),
  'the list counts the same way as "New for you"');
select is((public.forum_thread(pg_temp.named('thread')::bigint)) -> 'thread' -> 'first_unread_post', '1'::jsonb,
  'the thread''s page knows the first new post (F05)');
select public.mark_forum_thread_read(pg_temp.named('thread')::bigint, 2);
select is(pg_temp.listed() -> 'new_count', '1'::jsonb, 'reading to #2 leaves one new post');
select is((public.forum_thread(pg_temp.named('thread')::bigint)) -> 'thread' -> 'first_unread_post', '3'::jsonb,
  'and the first new post moves on to #3');
select public.mark_forum_thread_read(pg_temp.named('thread')::bigint, 3);
select is(pg_temp.listed() -> 'new_count', '0'::jsonb, 'reading to the end leaves none');

select pg_temp.sign_out();
select is(pg_temp.listed() -> 'new_count', 'null'::jsonb, 'a visitor gets no count');
select is((public.forum_thread(pg_temp.named('thread')::bigint)) -> 'thread' -> 'first_unread_post', 'null'::jsonb,
  'nor a first new post');

select * from finish();
rollback;
