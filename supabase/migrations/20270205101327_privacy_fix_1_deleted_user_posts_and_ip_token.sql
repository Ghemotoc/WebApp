-- PRIVACY-FIX-1: the code does what the Privacy notice and the Terms say, in two places
-- (found by the PRIVACY review, 22 Dec 2026).
--
-- What was wrong, and what it changes:
-- 1. Forum posts. Robert's decision (16 Oct 2026, Q47; again for "Delete now", 4 Dec 2026), the
--    Terms and the Privacy notice say a deleted account's forum posts stay under "Deleted account".
--    FORUMS-1 did the opposite: asking to delete the account turned every post into a "Post
--    deleted" marker, and the deletion erased the words and threads nobody had answered.
--    hide_closing_account() now leaves the forums alone and delete_account_forum_posts() clears
--    only what the person or staff had already taken down. purge_deleted_forum_posts() needs no
--    change: it wipes posts with deleted_at set, and these no longer get one.
--    The posts show no name, link, picture or signature, because forum_person_json() and
--    signature_json() answer nothing for a closed account; rank_of() and the username filter of
--    search_forum_posts() now do the same.
-- 2. The sign-up IP token. The scrambled IP is kept 30 days in sign_up_ips, but its token stayed in
--    the login's sign-up data for the life of the account, and so in every session token.
--    record_sign_up_ips() now takes it out once it has read it, and drop_sign_up_sketch() keeps it
--    out when Supabase Auth writes its own copy back.
--    Existing accounts (Robert, 22 Dec 2026, "Delete them"): drop_old_sign_up_ip_tokens() takes it
--    out of every account older than 30 days, once at the end of this migration and then every
--    night, so a newer account loses its token at 30 days at the latest. No other key changes.
--    To see how many accounts it would change, before the release:
--      select count(*) from auth.users
--      where raw_user_meta_data ? 'signup_ip' and created_at < now() - interval '30 days';
-- 3. Accounts closing at the release. The old rule had hidden their forum posts, and the final
--    deletion would still erase them. restore_closing_accounts_forum_posts() brings them back
--    once, at the end of this migration, so they end up as if they had started closing today.
--    Posts of accounts already deleted are gone for good.
-- cancel_account_deletion() stays as it is: its two forum lines now find nothing to bring back.
-- Tests: supabase/tests/database/589-privacy-fix-1-deleted-user-posts-and-ip-token.test.sql.

/* ---------- 1. Forum posts stay under "Deleted account" ---------- */

/**
 * hide_closing_account: puts an account and what it published out of sight at once, when its
 * owner asks to delete it or it closes unused (S1-E13-03; INACTIVE-1).
 * What changed (PRIVACY-FIX-1): forum posts and threads are no longer marked deleted. They stay
 * readable, with "Deleted account" as their author, because the profile is closed.
 * Input: the account. Returns nothing. Raises nothing.
 * Where it fits: request_account_deletion() and close_unused_account().
 */
create or replace function public.hide_closing_account(target_user_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: the account closes: hidden everywhere, and online status forgotten.
  update public.profiles set deleted_at = now(), last_active_at = null where profiles.id = target_user_id;
  -- Step 2: the live stories and comments (chapters follow their story).
  update public.stories set deleted_at = now()
  where stories.user_id = target_user_id and stories.deleted_at is null;
  update public.comments set deleted_at = now(), deleted_by = 'author'
  where comments.user_id = target_user_id and comments.deleted_at is null;
end;
$$;

/**
 * delete_account_forum_posts: what the final deletion of an account does in the forums.
 * What changed (PRIVACY-FIX-1): live posts and threads keep their words (Q47), a thread nobody
 * answered included. Before, every post lost its words.
 * Input: the account. Returns nothing. Raises nothing.
 * Where it fits: delete_account_data().
 */
create or replace function public.delete_account_forum_posts(target_user_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: threads the person or staff had already taken down, with nobody else's posts in them,
  -- unless a case holds the thread or a post in it.
  delete from public.forum_threads
  where forum_threads.user_id = target_user_id
    and (forum_threads.deleted_at is not null
         or public.moderated_state_of('forum_thread', forum_threads.id) = 'removed')
    and not exists (select 1 from public.forum_posts
                    where forum_posts.thread_id = forum_threads.id and forum_posts.user_id <> target_user_id)
    and not public.content_is_held_for_moderation('forum_thread', forum_threads.id)
    and not exists (select 1 from public.forum_posts
                    where forum_posts.thread_id = forum_threads.id
                      and public.content_is_held_for_moderation('forum_post', forum_posts.id));
  -- Step 2: the earlier versions of every post, unless held: readers never saw them again after
  -- the edit, so nothing needs them (docs/retention.md).
  delete from public.forum_post_revisions
  where forum_post_revisions.user_id = target_user_id
    and not public.content_is_held_for_moderation('forum_post', forum_post_revisions.post_id);
  -- Step 3: posts the person deleted, or staff removed, lose their words now instead of waiting
  -- for the nightly job, unless held.
  update public.forum_posts set body = '', deleted_at = coalesce(forum_posts.deleted_at, now())
  where forum_posts.user_id = target_user_id
    and (forum_posts.deleted_at is not null
         or public.moderated_state_of('forum_post', forum_posts.id) = 'removed')
    and not public.content_is_held_for_moderation('forum_post', forum_posts.id);
end;
$$;

comment on function public.delete_account_forum_posts(uuid) is
  'Internal: a deleted account''s forum posts stay under "Deleted account" (Q47); only ones already deleted or removed lose their words, unless a case holds them (S1-E8-02, PRIVACY-FIX-1).';

/**
 * rank_of: a person's writer rank beside their forum post (S1-E8-09).
 * What changed (PRIVACY-FIX-1): a closed account has none, so its posts say only "Deleted account".
 * Input: the person. Returns the rank's name, or null. Raises nothing.
 * Where it fits: forum_post_json() and story_card_writer_rank().
 */
create or replace function public.rank_of(person_id uuid)
returns text
language sql stable security definer
set search_path = ''
as $$
  select writer_ranks.rank::text
  from public.writer_ranks
  join public.profiles on profiles.id = writer_ranks.user_id and profiles.deleted_at is null
  where writer_ranks.user_id = person_id;
$$;

/**
 * search_forum_posts: forum posts that match a term (S1-E8-10, user story 7.2).
 * What changed (PRIVACY-FIX-1): the "by username" filter skips closed accounts, so nobody can
 * tell which posts a deleted username wrote. The posts are still found by their words.
 * Inputs, answer and errors are as before.
 */
CREATE OR REPLACE FUNCTION "public"."search_forum_posts"("term" "text", "forum_slug" "text" DEFAULT NULL::"text", "author_handle" "text" DEFAULT NULL::"text", "skip" integer DEFAULT 0, "language_code" "text" DEFAULT 'ro'::"text", "sort" "text" DEFAULT 'best'::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  page_size constant integer := 20;
  query tsquery := public.search_query(term);
  pattern text := public.search_like_pattern(term);
  wanted_handle text := lower(ltrim(btrim(coalesce(author_handle, '')), '@'));
  wanted_sort text := case when sort in ('newest', 'replies') then sort else 'best' end;
  scope_id uuid;
  found jsonb;
  found_count integer;
  total integer;
begin
  -- Step 1: a term of under 2 characters finds nothing (a single letter matches everything).
  if char_length(public.search_fold(coalesce(term, ''))) < 2 then
    return jsonb_build_object('results', '[]'::jsonb, 'has_more', false, 'total', 0);
  end if;
  -- Step 2: the forum to search in, if one was picked; an unknown one finds nothing.
  if forum_slug is not null then
    select forums.id into scope_id from public.forums
    where forums.slug = search_forum_posts.forum_slug and forums.deleted_at is null;
    if scope_id is null then
      return jsonb_build_object('results', '[]'::jsonb, 'has_more', false, 'total', 0);
    end if;
  end if;
  -- Step 3: every live post the caller may read that matches, in its thread and forum. Class
  -- spaces and spaces the caller can't read fall out in forum_thread_is_shown(), and posts by
  -- blocked members in forum_post_state_for_caller() (user story 7.2).
  with candidates as (
    select forum_posts.id as post_id, forum_posts.post_number, forum_posts.user_id, forum_posts.created_at,
           forum_posts.body, forum_threads.id as thread_id, forum_threads.thread_number, forum_threads.title,
           forums.id as forum_id, forums.slug, public.forum_post_search_text(forum_posts, forum_threads.title) as text
    from public.forum_posts
    join public.forum_threads on forum_threads.id = forum_posts.thread_id
    join public.forums on forums.id = forum_threads.forum_id and forums.deleted_at is null
    where (scope_id is null or forums.id in (select public.forum_and_children(scope_id)))
      and (wanted_handle = '' or forum_posts.user_id in
            (select profiles.id from public.profiles where lower(profiles.handle) = wanted_handle
               -- A deleted account's username never finds the posts it left (Q47).
               and profiles.deleted_at is null))
      and public.forum_thread_is_shown(forum_threads)
      and public.forum_post_state_for_caller(forum_posts) = 'live'
  ), matched as (
    select candidates.*,
           candidates.post_number = 1 and public.search_fold(candidates.title) like pattern as title_matches,
           ts_rank(to_tsvector('pg_catalog.romanian', candidates.text) || to_tsvector('pg_catalog.english', candidates.text), query) as closeness,
           greatest(public.forum_live_post_count(candidates.thread_id) - 1, 0) as reply_count
    from candidates
    where (to_tsvector('pg_catalog.romanian', candidates.text) || to_tsvector('pg_catalog.english', candidates.text)) @@ query
       or candidates.text like pattern
  ), ordered as (
    -- The picked order becomes one row number, so the page and the list below agree.
    select matched.*,
           row_number() over (order by
             case when wanted_sort = 'best' then matched.title_matches end desc nulls last,
             case when wanted_sort = 'best' then matched.closeness end desc nulls last,
             case when wanted_sort = 'replies' then matched.reply_count end desc nulls last,
             matched.created_at desc, matched.post_id) as place,
           count(*) over () as matched_count
    from matched
  ), page as (
    select * from ordered
    where ordered.place > greatest(coalesce(skip, 0), 0)
    order by ordered.place
    limit page_size + 1
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'kind', case when page.title_matches then 'thread' else 'post' end,
           'thread_number', page.thread_number,
           'thread_title', page.title,
           'forum_slug', page.slug,
           'forum_name', (select names.name from public.forum_name_in(page.forum_id, search_forum_posts.language_code) as names),
           'post_number', page.post_number,
           'author', public.forum_person_json(page.user_id),
           'created_at', page.created_at,
           'reply_count', page.reply_count,
           'snippet', public.forum_search_snippet(page.body))
         order by page.place), '[]'::jsonb),
         count(*)::integer,
         coalesce(max(page.matched_count), 0)::integer
  into found, found_count, total
  from page;
  -- Step 4: past the last page there is no row to carry the total, so count again.
  if found_count = 0 and coalesce(skip, 0) > 0 then
    total := null;
  end if;
  -- Step 5: the answer; the extra result only says there is more.
  if found_count > page_size then
    found := found - page_size;
  end if;
  return jsonb_build_object('results', found, 'has_more', found_count > page_size, 'total', total);
end;
$$;

/**
 * account_deletion_rules: what deleting an account does to each table (S1-E13-03).
 * What changed (PRIVACY-FIX-1): the words of the three forum rows; every other row is as before.
 * Returns one row per table. Raises nothing. Where it fits: delete_account_data() and test 211.
 */
CREATE OR REPLACE FUNCTION "public"."account_deletion_rules"() RETURNS TABLE("table_name" "text", "action" "text", "step" integer, "why" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'earlier versions are deleted with the account, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'kept, shown as "Deleted account" (Robert, 16 Oct 2026, Q47); one the person or staff had already taken down loses its words, unless under an open case'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'kept, its starter shown as "Deleted account" (Q47); one already taken down, with nobody else''s posts, is deleted unless under an open case'),
    ('historical_document_acceptances', 'delete', 1, null),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('kept_sketches', 'delete', 1, null),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_goals', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$;

/* ---------- 2. The sign-up IP token leaves the login ---------- */

/**
 * record_sign_up_ips: keeps a sign-up's scrambled IP for 30 days and flags a possible returning
 * user (ADMIN-2 part f2).
 * What changed (PRIVACY-FIX-1): Step 3 takes the token out of the login's sign-up data (GDPR
 * art. 5(1)(e): kept no longer than needed).
 * Inputs: the new account and the token (or null). Returns nothing. Raises nothing.
 * Where it fits: create_profile_from_sign_up(), step 7.
 */
create or replace function public.record_sign_up_ips(new_user_id uuid, token text)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: the scrambled values of a genuine token.
  insert into public.sign_up_ips (user_id, ip_scrambled, ip_period)
  select new_user_id, verified.ip_scrambled, verified.ip_period
  from public.verified_signup_ips(token) as verified
  on conflict (user_id, ip_period) do nothing;
  -- Step 2: a moderator's case when they match an account banned lately.
  if found then
    perform public.flag_possible_returning_user(new_user_id);
  end if;
  -- Step 3: the token has done its job, genuine or not.
  update auth.users set raw_user_meta_data = users.raw_user_meta_data - 'signup_ip'
  where users.id = new_user_id and users.raw_user_meta_data ? 'signup_ip';
end;
$$;

/**
 * drop_sign_up_sketch: trigger before every update of auth.users that takes the home page sketch
 * (KEEPIT-1), the region token (REGION-1) and the scrambled IP token (PRIVACY-FIX-1) out of the
 * sign-up data.
 * Why: Supabase Auth writes the metadata back from its own copy right after the insert, and again
 * when the email is confirmed, which would put them back.
 * Inputs: the row being written. Returns it without the three keys. Errors: none.
 */
create or replace function public.drop_sign_up_sketch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.raw_user_meta_data ?| array['sketch', 'signup_region', 'signup_ip'] then
    new.raw_user_meta_data := new.raw_user_meta_data - array['sketch', 'signup_region', 'signup_ip'];
  end if;
  return new;
end;
$$;

comment on function public.drop_sign_up_sketch() is
  'Internal trigger on auth.users: takes the home page sketch, the region token and the scrambled IP token out of every later write of the sign-up data, because Supabase Auth writes its own copy back after the insert (KEEPIT-1, REGION-1, PRIVACY-FIX-1).';

/**
 * drop_old_sign_up_ip_tokens: takes the scrambled sign-up IP token out of the sign-up data of
 * accounts older than the 30 days we may keep it (Q48; Robert, 22 Dec 2026, "Delete them").
 * Why: accounts made before PRIVACY-FIX-1 still carry it; it can't be undone.
 * Inputs: none. Returns how many accounts it changed: none on a second run. Raises nothing.
 * Where it fits: blank_old_scrambled_ips() every night, and once below.
 */
create or replace function public.drop_old_sign_up_ip_tokens()
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  keep_days integer := public.keep_setting('scrambled_ip_keep_days', 30);
  changed_count integer;
begin
  update auth.users set raw_user_meta_data = users.raw_user_meta_data - 'signup_ip'
  where users.raw_user_meta_data ? 'signup_ip'
    and users.created_at < now() - make_interval(days => keep_days);
  get diagnostics changed_count = row_count;
  return changed_count;
end;
$$;

comment on function public.drop_old_sign_up_ip_tokens() is
  'Internal, nightly: takes the scrambled sign-up IP token out of accounts older than scrambled_ip_keep_days (Q48, PRIVACY-FIX-1).';
revoke all on function public.drop_old_sign_up_ip_tokens() from public, anon, authenticated;

/**
 * blank_old_scrambled_ips: removes scrambled IPs older than 30 days (Q48; ADMIN-2e2b, ADMIN-2f2).
 * What changed (PRIVACY-FIX-1): Step 3, the tokens left in old accounts' sign-up data.
 * Inputs: none. Returns how many rows it changed or deleted. Raises nothing.
 * Where it fits: run_retention_jobs(), every night.
 */
create or replace function public.blank_old_scrambled_ips()
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  keep_days integer := public.keep_setting('scrambled_ip_keep_days', 30);
  picture_count integer;
  sign_up_count integer;
begin
  -- Step 1: the uploader's scrambled IP on each picture.
  update public.picture_checks set uploader_ip_scrambled = null, uploader_ip_period = null
    where uploader_ip_scrambled is not null
      and created_at < now() - make_interval(days => keep_days);
  get diagnostics picture_count = row_count;
  -- Step 2: the scrambled IPs sign-ups came from.
  delete from public.sign_up_ips where sign_up_ips.created_at < now() - make_interval(days => keep_days);
  get diagnostics sign_up_count = row_count;
  -- Step 3: the tokens that carried them.
  return picture_count + sign_up_count + public.drop_old_sign_up_ip_tokens();
end;
$$;

-- The clean-up of the accounts that exist today; it prints nothing about them.
do $$
begin
  perform public.drop_old_sign_up_ip_tokens();
end;
$$;

/* ---------- 3. Accounts that are closing at the release ---------- */

/**
 * restore_closing_accounts_forum_posts: brings back the forum posts and threads that the old rule
 * hid when an account asked to be deleted (Q47; BUILD ORDER, 22 Dec 2026).
 * The old rule gave them the request's own time as deleted_at, so only those match: a post the
 * member deleted has another time and stays deleted. A post staff removed stays hidden through
 * moderated_items, exactly as for an account that starts closing today.
 * Inputs: none. Returns how many posts and threads came back: none on a second run. Raises nothing.
 * Where it fits: called once below; nothing else calls it.
 */
create or replace function public.restore_closing_accounts_forum_posts()
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  post_count integer;
  thread_count integer;
begin
  -- Step 1: the posts. One the nightly clean-up has already emptied has nothing left to show, and
  -- a live post may not be empty (forum_posts_body_is_written).
  update public.forum_posts set deleted_at = null
  from public.account_deletions
  where account_deletions.user_id = forum_posts.user_id
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
    and forum_posts.deleted_at = account_deletions.requested_at
    and forum_posts.body <> '';
  get diagnostics post_count = row_count;
  -- Step 2: the threads nobody had answered, while they have a post to show.
  update public.forum_threads set deleted_at = null
  from public.account_deletions
  where account_deletions.user_id = forum_threads.user_id
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
    and forum_threads.deleted_at = account_deletions.requested_at
    and exists (select 1 from public.forum_posts
                where forum_posts.thread_id = forum_threads.id and forum_posts.deleted_at is null);
  get diagnostics thread_count = row_count;
  return post_count + thread_count;
end;
$$;

comment on function public.restore_closing_accounts_forum_posts() is
  'Internal, run once by its migration: brings back the forum posts the old rule hid on accounts still closing (Q47, PRIVACY-FIX-1).';
revoke all on function public.restore_closing_accounts_forum_posts() from public, anon, authenticated;

do $$
begin
  perform public.restore_closing_accounts_forum_posts();
end;
$$;
