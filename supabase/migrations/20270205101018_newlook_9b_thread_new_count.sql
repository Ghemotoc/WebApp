-- NEWLOOK-9b (board F03): a forum's thread list says how many posts are new ("2 new").
--
-- What it is for: the board's row shows "18 replies" and, under it, "2 new" for a signed-in
-- member. The thread JSON already said whether a thread had something new (is_unread) and
-- where it starts (first_unread_post), but not how many; New for you counted them with
-- forum_unread_post_count(). This migration adds that same count to every thread row.
-- Who calls it: forum_thread_summary_json() is read by forum_threads_page() and the other
-- thread lists; the front end reads `new_count` in src/features/forums/api/forumThreads.ts.
-- What it changes: only the JSON shape (one new key). No table, policy or grant changes;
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
