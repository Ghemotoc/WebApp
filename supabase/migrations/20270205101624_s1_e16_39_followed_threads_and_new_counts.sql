/*
 * Migration: the threads a member follows, and how many threads are new in each forum and space
 * (story S1-E16-39, "Small reading and forum parts" of the apps; boards F01-Together and
 * F06-Spaces).
 *
 * Why: Together in the apps opens with the followed threads and writes "3 new" beside a forum or a
 * space. forum_thread_follows (GAPS-16a) could only be asked about one thread at a time, and
 * forum_index() says whether a forum has new posts, not in how many threads.
 * What it changes: two functions that only read, my_followed_threads() and
 * forum_new_thread_counts(). No table, policy or existing function changes, and both keep the rules
 * the forums already have: which threads a member may see (forum_thread_is_shown(): deleted and
 * moderated threads, blocks, and a space only for those who may read it) and what counts as new
 * (forum_first_unread_post(), forum_read_since(): S1-E8-04).
 * Who calls it: the apps, in ForumRepository.kt (shared/ui, forums). The website may use them too.
 * Tests: supabase/tests/database/724-followed-threads-and-new-counts.test.sql.
 */

/**
 * my_followed_threads: the threads the caller follows, the one with the latest post first.
 * Input: how_many (1 to 50, 20 by default).
 * Returns: [{ number, title, first_unread_post, new_count, last_post_at }]; first_unread_post is
 *   null and new_count 0 when the caller has read everything. An empty list for a visitor.
 * Errors: none of its own.
 * Where it fits: "Followed threads" on the apps' Together page (board F01).
 */
create function public.my_followed_threads(how_many integer default 20)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 2: the facts of each row, for the page of threads step 1 picked.
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'number', followed.thread_number,
      'title', followed.title,
      'first_unread_post', public.forum_first_unread_post(followed),
      'new_count', public.forum_unread_post_count(followed),
      'last_post_at', followed.last_post_at)
    order by followed.last_post_at desc, followed.thread_number desc), '[]'::jsonb)
  from (
    -- Step 1: the caller's own follows, without the threads they can't see (any more).
    select forum_threads.*
    from public.forum_thread_follows as follows
    join public.forum_threads on forum_threads.id = follows.thread_id
    where follows.user_id = (select auth.uid())
      and public.forum_thread_is_shown(forum_threads)
    order by forum_threads.last_post_at desc, forum_threads.thread_number desc
    limit least(greatest(coalesce(how_many, 20), 1), 50)
  ) as followed;
$$;

comment on function public.my_followed_threads(integer) is
  'The forum threads the caller follows and may still see, the latest post first, with what is new in each (S1-E16-39, board F01).';

revoke all on function public.my_followed_threads(integer) from public, anon;
grant execute on function public.my_followed_threads(integer) to authenticated;

/**
 * forum_new_thread_counts: in how many threads of each forum the caller has something new to read.
 * Input: none; the caller comes from the session.
 * Returns: [{ forum_slug, new_count }], only for forums with something new. A forum counts the
 *   threads of the forums inside it too, as forum_index() does for has_unread. A space is found by
 *   the slug of its forum. An empty list for a visitor.
 * Errors: none of its own.
 * Where it fits: "3 new" beside a forum or a space on the apps' Together and Spaces pages (boards
 *   F01 and F06). One question for the whole page, instead of one for each row.
 */
create function public.forum_new_thread_counts()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with recursive new_threads as (
    -- Step 1: every thread the caller may see with a post they haven't read; the same rules as
    -- forum_has_unread(). A visitor has no read marks, so nothing passes.
    select forum_threads.id as thread_id, forum_threads.forum_id
    from public.forum_threads
    where (select auth.uid()) is not null
      and forum_threads.last_post_at > public.forum_read_since(forum_threads.forum_id)
      and public.forum_thread_is_shown(forum_threads)
      and public.forum_first_unread_post(forum_threads) is not null
  ), counted_in as (
    -- Step 2: each of them counts in its own forum and in every forum above that one.
    select new_threads.thread_id, new_threads.forum_id from new_threads
    union
    select counted_in.thread_id, forums.parent_id
    from counted_in
    join public.forums on forums.id = counted_in.forum_id
    where forums.parent_id is not null
  ), counts as (
    -- Step 3: one row a forum.
    select forums.slug, count(*)::integer as new_count
    from counted_in
    join public.forums on forums.id = counted_in.forum_id and forums.deleted_at is null
    group by forums.slug
  )
  select coalesce(jsonb_agg(
    jsonb_build_object('forum_slug', counts.slug, 'new_count', counts.new_count) order by counts.slug), '[]'::jsonb)
  from counts;
$$;

comment on function public.forum_new_thread_counts() is
  'How many threads of each forum, the forums inside it included, hold something the caller has not read; spaces by their forum (S1-E16-39, boards F01 and F06).';

revoke all on function public.forum_new_thread_counts() from public, anon;
grant execute on function public.forum_new_thread_counts() to authenticated;
