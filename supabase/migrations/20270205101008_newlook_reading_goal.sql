-- The reading goal: "3 of 5 stories this month" (boards A01, C01, C08; engagement idea 4).
--
-- Board A01 of the website new look draws, under the writing week in Home's "This week" card, a
-- 56 px ring with "3/5", "3 of 5 stories this month" and "Reading goal · only you see it". Board
-- C01 (Library) draws the same ring in "Only you see this" with "Change goal"; board C08 (a new
-- library) draws "No reading goal yet", "Optional. Pick what to read and how many." and "Set a
-- goal". Robert approved the engagement ideas on 4 Dec 2026 (docs/decisions.md): the reading
-- goal is opt-in and private. Robert, 5 Dec 2026, 17:03 UTC: every feature the boards show is
-- built and staff can arrange it, so a flag switches it from Staff › Hub.
--
-- "What to read" is one of the story forms (fiction, poetry, non-fiction, plays) or any story;
-- "how many" is 1 to 50 a month. A story counts once the reader finished it this month: it moved
-- to the Finished shelf (library_entries.shelf = 'finished'), which the reader does by reaching
-- the end of a completed story or by moving it there themselves.
--
-- What it adds:
--   reading_goals                     the reader's goal: how many a month and of which form
--   feature flag reading_goal         on by default, switched in Staff › Hub
--   my_reading_goal()                 members: the goal and how many are finished this month
--   save_reading_goal(...)            members: set, change or remove the goal
--   admin_set_writing_feature_shown() redefined: also switches reading_goal
--   data_export_tables() and account_deletion_rules() redefined with reading_goals
-- Who calls it: src/features/library/api/readingGoal.ts. Tests: 479-reading-goal.test.sql.

-- Step 1: the reader's goal. One row while a goal is set; removing the goal deletes it.
create table public.reading_goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  stories_per_month smallint not null,
  -- Null reads any story; otherwise one of the story forms (categories.slug).
  category_slug text references public.categories (slug) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Board C08: "Pick what to read and how many"; 50 keeps the ring readable.
  constraint reading_goals_stories_per_month_range check (stories_per_month between 1 and 50)
);

comment on table public.reading_goals is
  'kind: user_action
A reader''s private reading goal: how many stories a month and, if they chose, of which form. Personal data: the person''s own goal; nobody else reads it (NEWLOOK reading goal, boards A01, C01, C08).';

comment on column public.reading_goals.stories_per_month is 'How many stories to finish each month, 1 to 50.';
comment on column public.reading_goals.category_slug is 'The story form the goal counts (fiction, poetry, nonfiction_essays, plays), or null for any story.';

create index reading_goals_category_slug on public.reading_goals (category_slug);

-- The owner never changes (architecture 1.6: the user ID is permanent).
create trigger reading_goals_refuse_user_id_change before update on public.reading_goals
  for each row execute function public.refuse_user_id_change('user_id');

create trigger reading_goals_set_updated_at before update on public.reading_goals
  for each row execute function public.set_updated_at();

alter table public.reading_goals enable row level security;

-- reading_goals_select_own: the reader reads their own goal; nobody else, staff included.
create policy reading_goals_select_own on public.reading_goals
  for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy reading_goals_select_own on public.reading_goals is
  'The reader reads their own reading goal; nobody else (NEWLOOK reading goal). Changes go through save_reading_goal().';

grant select on public.reading_goals to authenticated;

-- Step 2: the staff switch, on from the start like the writing days.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('reading_goal', true, true,
   'While on, Home and the Library show the member''s private reading goal and the Library offers to set one (boards A01, C01, C08). Staff switch it in Staff › Hub.')
on conflict (key) do nothing;

-- Step 3: what the reader sees.
-- my_reading_goal: the caller's goal and how many stories they finished this month.
-- Inputs: none (the caller from the session).
-- Returns: jsonb { is_shown, goal: { stories_per_month, category_slug } or null,
--   finished_this_month, month_start }. Finished counts the stories that reached the Finished
--   shelf this month (Romania time), of the goal's form when it has one, still on the site.
-- Errors: insufficient_privilege when nobody is signed in.
-- Where it fits: This week on Home (board A01) and Only you see this in the Library (C01, C08).
create or replace function public.my_reading_goal()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  month_start date := date_trunc('month', public.romania_today())::date;
  goal public.reading_goals;
begin
  if caller_id is null then
    raise exception 'Log in to see the reading goal.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the goal, if the reader set one (it is opt-in).
  select * into goal from public.reading_goals where reading_goals.user_id = caller_id;
  -- Step 2: the stories finished since the month began, counted once each.
  return jsonb_build_object(
    'is_shown', public.is_feature_enabled('reading_goal'),
    'month_start', to_char(month_start, 'YYYY-MM-DD'),
    'goal', case when goal.id is null then null
                 else jsonb_build_object('stories_per_month', goal.stories_per_month,
                                         'category_slug', goal.category_slug) end,
    'finished_this_month', (
      select count(*)::integer
      from public.library_entries
      join public.stories on stories.id = library_entries.story_id and stories.deleted_at is null
      join public.categories on categories.id = stories.category_id
      where library_entries.user_id = caller_id
        and library_entries.shelf = 'finished'
        and (library_entries.updated_at at time zone 'Europe/Bucharest')::date >= month_start
        and (goal.category_slug is null or categories.slug = goal.category_slug)));
end;
$$;

comment on function public.my_reading_goal() is
  'The caller''s private reading goal and how many stories they finished this month, from their own library only (NEWLOOK reading goal; boards A01, C01, C08).';

revoke all on function public.my_reading_goal() from public;
grant execute on function public.my_reading_goal() to authenticated;

-- save_reading_goal: set, change or remove the reader's goal.
-- Inputs: how many a month (1 to 50, or null to remove the goal) and the story form (a category
-- slug, or null for any story). Returns: nothing.
-- Errors: insufficient_privilege when signed out or for a staff account; check_violation for a
-- number out of range or a form that doesn't exist.
-- Where it fits: Change goal and Set a goal in the Library (boards C01, C08).
create or replace function public.save_reading_goal(wanted_stories_per_month smallint, wanted_category_slug text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in member, and a staff account doesn't write (CLAUDE.md, staff view-only).
  if caller_id is null or public.is_staff_account(caller_id) then
    raise exception 'Log in to set a reading goal.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: no number removes the goal (it is opt-in, board C08).
  if wanted_stories_per_month is null then
    delete from public.reading_goals where reading_goals.user_id = caller_id;
    return;
  end if;
  -- Step 3: the choices the form offers.
  if wanted_stories_per_month not between 1 and 50 then
    raise exception 'Pick 1 to 50 stories a month.' using errcode = 'check_violation';
  end if;
  if wanted_category_slug is not null
     and not exists (select 1 from public.categories where categories.slug = wanted_category_slug) then
    raise exception 'Pick a story form from the list.' using errcode = 'check_violation';
  end if;
  -- Step 4: one row per reader.
  insert into public.reading_goals (user_id, stories_per_month, category_slug)
  values (caller_id, wanted_stories_per_month, wanted_category_slug)
  on conflict (user_id) do update
    set stories_per_month = excluded.stories_per_month,
        category_slug = excluded.category_slug;
end;
$$;

comment on function public.save_reading_goal(smallint, text) is
  'Sets, changes or (with no number) removes the caller''s private reading goal (NEWLOOK reading goal, boards C01, C08).';

revoke all on function public.save_reading_goal(smallint, text) from public;
grant execute on function public.save_reading_goal(smallint, text) to authenticated;

-- Step 4: staff switch the reading goal beside the writing days.
-- admin_set_writing_feature_shown: as in …_newlook_writing_days.sql, plus reading_goal.
-- Inputs: the flag's key and on or off. Returns: the new state.
-- Errors: insufficient_privilege without the contests area; check_violation for another key.
-- Where it fits: Staff › Hub › Writing days and milestones.
create or replace function public.admin_set_writing_feature_shown(feature_key text, turn_on boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  was_on boolean;
begin
  -- Step 1: the Writers' hub staff only, and only these three switches.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can switch writing days.' using errcode = 'insufficient_privilege';
  end if;
  if feature_key is null or feature_key not in ('writing_days', 'writing_milestones', 'reading_goal') then
    raise exception 'Only writing_days, writing_milestones and reading_goal switch here.' using errcode = 'check_violation';
  end if;
  -- Step 2: the flag as it was, locked, then the change and its log line together.
  select feature_flags.is_enabled into was_on from public.feature_flags
  where feature_flags.key = feature_key for update;
  update public.feature_flags set is_enabled = coalesce(turn_on, false), updated_at = now()
  where feature_flags.key = feature_key;
  perform public.log_staff_action('settings.flag', 'feature_flags', feature_key, null, null,
    jsonb_build_object('is_enabled', was_on), jsonb_build_object('is_enabled', coalesce(turn_on, false)));
  return coalesce(turn_on, false);
end;
$$;

comment on function public.admin_set_writing_feature_shown(text, boolean) is
  'Contest staff: switch the writing days week, the milestones or the reading goal on or off, logged like a Settings flag (NEWLOOK-3c, reading goal).';

revoke all on function public.admin_set_writing_feature_shown(text, boolean) from public;
grant execute on function public.admin_set_writing_feature_shown(text, boolean) to authenticated;


-- Step 5: Download my data and Delete my account cover the new table (database tests 210, 211).
/*
 * data_export_tables: as before, plus reading_goals (NEWLOOK-3a reading goal).
 */
CREATE OR REPLACE FUNCTION public.data_export_tables()
 RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_goals', true, null),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$
;

/*
 * account_deletion_rules: as before, plus reading_goals (NEWLOOK-3a reading goal).
 */
CREATE OR REPLACE FUNCTION public.account_deletion_rules()
 RETURNS TABLE(table_name text, action text, step integer, why text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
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
    ('forum_post_revisions', 'own_step', 0, 'deleted with the account''s posts, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'words erased unless under an open case; the post keeps its number as a "Post deleted" marker so the thread''s numbering stays'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'deleted when nobody else posted in it; otherwise kept for the other people''s replies, its starter shown as a deleted account'),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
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
$$
;
