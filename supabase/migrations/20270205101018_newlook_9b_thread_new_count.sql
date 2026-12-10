-- NEWLOOK-9b (boards F03 and F05): a forum's thread list says how many posts are new ("2 new"),
-- and a thread's page knows the first post new to the reader ("First new post").
--
-- What it is for: the board's row shows "18 replies" and, under it, "2 new" for a signed-in
-- member. The thread JSON already said whether a thread had something new (is_unread) and
-- where it starts (first_unread_post), but not how many; New for you counted them with
-- forum_unread_post_count(). This migration adds that same count to every thread row.
-- Who calls it: forum_thread_summary_json() is read by forum_threads_page() and the other
-- thread lists; the front end reads `new_count` in src/features/forums/api/forumThreads.ts.
-- What it changes: only the JSON shapes (one new key in each function). No table, policy or grant changes;
-- CREATE OR REPLACE keeps the function's grants and comment.

/**
 * forum_thread_summary_json(target) — one thread as the lists show it.
 * Inputs: a forum_threads row the caller may see. Returns jsonb with the number, title,
 * author, counts, unread state and flags; `new_count` is how many posts are new to the
 * caller, or null for a visitor (nothing is "new" to someone who is not signed in).
 * Raises nothing of its own. Flow: thread list RPCs -> this -> ThreadRow on the forum page.
 */
create or replace function public.forum_thread_summary_json(target public.forum_threads)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  -- The first post the caller has not read yet, or null when nothing is new.
  first_unread integer := public.forum_first_unread_post(target);
  -- A visitor has no read marks, so the unread facts stay null for them (S1-E8-04).
  is_visitor boolean := (select auth.uid()) is null;
begin
  return jsonb_build_object(
    'number', target.thread_number,
    'title', target.title,
    'author', public.forum_person_json(target.user_id),
    'created_at', target.created_at,
    'reply_count', greatest(public.forum_live_post_count(target.id) - 1, 0),
    'last_post_at', target.last_post_at,
    'bumped_at', target.bumped_at,
    'last_poster', (select public.forum_person_json(latest.user_id) from public.forum_posts as latest
                    where latest.thread_id = target.id
                      and public.forum_post_state_for_caller(latest) in ('live', 'hidden')
                    order by latest.post_number desc limit 1),
    'is_unread', case when is_visitor then null else first_unread is not null end,
    'first_unread_post', first_unread,
    -- NEWLOOK-9b: how many posts are new, counted the same way as New for you.
    'new_count', case when is_visitor then null else public.forum_unread_post_count(target) end,
    'is_sticky', target.is_sticky,
    'is_locked', target.locked_at is not null,
    -- IDEAS-3f: the starter marked a reply that answered it, and that reply can still be read.
    'is_answered', (public.forum_answer_post(target)).id is not null);
end;
$$;

/**
 * forum_thread_header_json(target) — a thread's heading facts for its own page.
 * Inputs: a forum_threads row the caller may open. Returns jsonb; NEWLOOK-9b adds
 * `first_unread_post`, the first post new to the caller (null for a visitor or when nothing is
 * new), which the page reads once on opening, before it marks the thread read.
 * Raises nothing of its own. Flow: forum_thread() -> this -> ThreadHeader and the post list.
 */
create or replace function public.forum_thread_header_json(target public.forum_threads)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', target.id,
    'number', target.thread_number,
    'title', target.title,
    'forum_slug', (select forums.slug from public.forums where forums.id = target.forum_id),
    'space', (select jsonb_build_object('slug', space.slug, 'name', space.name)
              from public.space_of_forum(target.forum_id) as space where space.id is not null),
    'author', public.forum_person_json(target.user_id),
    'is_mine', target.user_id = (select auth.uid()),
    -- GAPS-16a: whether the reader follows this thread (false when signed out).
    'is_following', exists (select 1 from public.forum_thread_follows as follows
                            where follows.thread_id = target.id
                              and follows.user_id = (select auth.uid())),
    'state', case when public.moderated_state_of('forum_thread', target.id) = 'hidden' then 'hidden' else 'live' end,
    'created_at', target.created_at,
    'reply_count', greatest(public.forum_live_post_count(target.id) - 1, 0),
    'writer_count', (select count(distinct forum_posts.user_id)::integer from public.forum_posts
                     where forum_posts.thread_id = target.id
                       and public.forum_post_state_for_caller(forum_posts) in ('live', 'hidden')),
    'last_post_at', target.last_post_at,
    -- GAPS-16d: how many times the thread was opened, a total only (never who).
    'view_count', coalesce((select views.total from public.forum_thread_views as views
                            where views.thread_id = target.id), 0),
    'last_post_number', target.last_post_number,
    -- NEWLOOK-9b (board F05): the first post new to the reader, for "First new post" and the
    -- "New since the last visit" line; null for a visitor or when nothing is new.
    'first_unread_post', public.forum_first_unread_post(target),
    -- MUST-1d, CALM-7d: the moment a class assignment is due (null for every other thread).
    'due_at', target.due_at,
    'is_sticky', target.is_sticky,
    'lock', case when target.locked_at is null then null
                 else jsonb_build_object('locked_at', target.locked_at, 'reason', target.lock_reason,
                                         -- GAPS-9: where the conversation carries on.
                                         'next', public.forum_thread_pointer_json(target.continues_in_thread_id)) end,
    'can_reply', (select auth.uid()) is not null and target.locked_at is null and public.is_active_member()
                 and coalesce((select public.space_may_post(space) from public.space_of_forum(target.forum_id) as space
                               where space.id is not null), true),
    -- IDEAS-3f: the reply that answered it, linked at the top of the thread (criterion 1).
    'answer', (select jsonb_build_object('number', answer.post_number,
                                         'author', public.forum_person_json(answer.user_id))
               from public.forum_answer_post(target) as answer where answer.id is not null),
    'can_moderate', (select auth.uid()) is not null and (
                      public.staff_may('moderation', 'act')
                      or coalesce((select public.space_may_act(space, 'posts') from public.space_of_forum(target.forum_id) as space
                                   where space.id is not null), false)),
    -- GAPS-9: this thread is the forum's rules thread.
    'is_rules', exists (select 1 from public.forums
                        where forums.id = target.forum_id and forums.rules_thread_id = target.id),
    -- GAPS-9: the forum's rules thread, for the strip above every other thread of the forum.
    'rules', (select public.forum_thread_pointer_json(rules_thread.id)
              from public.forums
              join public.forum_threads as rules_thread on rules_thread.id = forums.rules_thread_id
              where forums.id = target.forum_id and rules_thread.id <> target.id
                and rules_thread.forum_id = forums.id));
$$;
