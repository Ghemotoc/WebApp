-- Tips for new members: the Home box and the one-time hints (board A16; NEWLOOK feature PR).
--
-- Board A16 of the website new look draws, on member Home for the first two weeks, one Isabelline
-- box "New here? Three things worth knowing" with Hide these tips, and small plum hints in place
-- with one Got it. The copy and the rules are in the doc "Content: tips for new members"
-- (approved by Robert on 5 Dec 2026, with no analytics events): the Home box shows from day 1 to
-- day 14 after the account was made, and seven hints (H1 to H7) each show once beside the thing
-- they explain. A hint shown and never answered shows again on the next visit, at most three
-- visits, then stops for good. Robert, 5 Dec 2026, 17:03 UTC: every community feature the boards
-- show is staff-arrangeable, so a flag switches the tips from Staff › Hub.
--
-- The brief asks for the seen and closed state per member in the database, so it follows the
-- member across browsers and later into the apps: a hint's key and dates only, nothing about what
-- the member read. A "visit" is a day (Romania time): a hint counts once a day however often the
-- page opens (builder's reading of "next visit").
--
-- What it adds:
--   member_hints                       one row per member and tip or hint: times shown, last day
--                                      shown, when it was closed
--   feature flag member_tips           on by default, switched in Staff › Hub
--   my_member_hints()                  members: the switch, the day the account was made and the
--                                      state of each tip and hint
--   note_member_hint_shown(key)        members: a hint showed today (counts once a day)
--   close_member_hint(key)             members: Got it, Hide these tips or the thing it explains
--                                      was used, so it never shows again
--   admin_set_writing_feature_shown()  redefined: also switches member_tips
--   data_export_tables() and account_deletion_rules() redefined with member_hints
-- Who calls it: src/features/tips/api/memberHints.ts. Tests: 490-member-hints.test.sql.

-- Step 1: the state of each tip and hint, one row per member and key.
create table public.member_hints (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  hint_key text not null,
  times_shown smallint not null default 0,
  last_shown_on date,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint member_hints_one_per_key unique (user_id, hint_key),
  -- The Home box and the seven hints of the brief (doc "Content: tips for new members").
  constraint member_hints_known_key check (hint_key in (
    'home_tips', 'read_genres', 'story_comments', 'story_stats', 'editor_drafts',
    'comment_box', 'profile_safety', 'write_guides')),
  constraint member_hints_times_shown_range check (times_shown between 0 and 3)
);

comment on table public.member_hints is
  'kind: user_action
Which tips for new members a member has seen and closed: a key, how many days it showed (at most 3) and when it was closed. Personal data: the member''s own; nobody else reads it (board A16).';

comment on column public.member_hints.hint_key is 'home_tips (the Home box) or one of the seven hints in place (H1 to H7 of the brief).';
comment on column public.member_hints.times_shown is 'How many days the hint showed without an answer; at 3 it stops for good.';
comment on column public.member_hints.last_shown_on is 'The last day (Romania time) it showed, so one day counts once.';
comment on column public.member_hints.closed_at is 'When Got it, Hide these tips or the thing it explains closed it for good; null while open.';

-- The owner never changes (architecture 1.6: the user ID is permanent).
create trigger member_hints_refuse_user_id_change before update on public.member_hints
  for each row execute function public.refuse_user_id_change('user_id');

create trigger member_hints_set_updated_at before update on public.member_hints
  for each row execute function public.set_updated_at();

alter table public.member_hints enable row level security;

-- member_hints_select_own: the member reads their own tips' state; nobody else, staff included.
create policy member_hints_select_own on public.member_hints
  for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy member_hints_select_own on public.member_hints is
  'The member reads their own tips'' state; nobody else (board A16). Changes go through note_member_hint_shown() and close_member_hint().';

grant select on public.member_hints to authenticated;

-- Step 2: the staff switch, on from the start like the reading goal.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('member_tips', true, true,
   'While on, new members see the Home box of three tips for two weeks and the one-time hints in place (board A16). Staff switch it in Staff › Hub.')
on conflict (key) do nothing;

-- Step 3: what the member's pages read and write.
-- member_hint_key_is_known: whether a key is one of the tips (shared by the two writers below).
-- Inputs: the key. Returns: true for a known key.
create or replace function public.member_hint_key_is_known(wanted_key text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select wanted_key in ('home_tips', 'read_genres', 'story_comments', 'story_stats', 'editor_drafts',
                        'comment_box', 'profile_safety', 'write_guides');
$$;

comment on function public.member_hint_key_is_known(text) is
  'True for the Home box and the seven hints of board A16; the table''s check says the same.';

revoke all on function public.member_hint_key_is_known(text) from public;
grant execute on function public.member_hint_key_is_known(text) to authenticated;

-- my_member_hints: the caller's tips and hints, and what decides whether they show.
-- Inputs: none (the caller from the session).
-- Returns: jsonb { is_shown, is_staff, joined_on, today, hints: [{ key, times_shown,
--   last_shown_on, is_closed }] }. joined_on and today are Romania days, so the Home box knows
--   its two weeks. A staff account gets is_staff true and no tips (staff are view-only).
-- Errors: insufficient_privilege when nobody is signed in.
-- Where it fits: the Home box and every hint in place (src/features/tips).
create or replace function public.my_member_hints()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null then
    raise exception 'Log in to see tips.' using errcode = 'insufficient_privilege';
  end if;
  return jsonb_build_object(
    'is_shown', public.is_feature_enabled('member_tips'),
    'is_staff', public.is_staff_account(caller_id),
    'joined_on', (select to_char((profiles.created_at at time zone 'Europe/Bucharest')::date, 'YYYY-MM-DD')
                  from public.profiles where profiles.id = caller_id),
    'today', to_char(public.romania_today(), 'YYYY-MM-DD'),
    'hints', coalesce((
      select jsonb_agg(jsonb_build_object(
               'key', member_hints.hint_key,
               'times_shown', member_hints.times_shown,
               'last_shown_on', to_char(member_hints.last_shown_on, 'YYYY-MM-DD'),
               'is_closed', member_hints.closed_at is not null)
             order by member_hints.hint_key)
      from public.member_hints where member_hints.user_id = caller_id), '[]'::jsonb));
end;
$$;

comment on function public.my_member_hints() is
  'The caller''s tips for new members: the staff switch, the day the account was made, today and each tip''s state (board A16).';

revoke all on function public.my_member_hints() from public;
grant execute on function public.my_member_hints() to authenticated;

-- note_member_hint_shown: a tip or hint showed today; the day counts once.
-- Inputs: the key. Returns: nothing.
-- Errors: insufficient_privilege when signed out or for a staff account; check_violation for an
-- unknown key.
-- Where it fits: a hint in place calls it when it first draws on a day (brief rule 3).
create or replace function public.note_member_hint_shown(wanted_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  today date := public.romania_today();
begin
  -- Step 1: a signed-in member; staff never see tips (CLAUDE.md, staff view-only).
  if caller_id is null or public.is_staff_account(caller_id) then
    raise exception 'Log in to see tips.' using errcode = 'insufficient_privilege';
  end if;
  if not coalesce(public.member_hint_key_is_known(wanted_key), false) then
    raise exception 'No tip has this name.' using errcode = 'check_violation';
  end if;
  -- Step 2: the first day makes the row; a later day adds one, up to three; the same day,
  -- a closed hint or a hint already shown three times changes nothing.
  insert into public.member_hints (user_id, hint_key, times_shown, last_shown_on)
  values (caller_id, wanted_key, 1, today)
  on conflict (user_id, hint_key) do update
    set times_shown = member_hints.times_shown + 1,
        last_shown_on = today
    where member_hints.closed_at is null
      and member_hints.times_shown < 3
      and member_hints.last_shown_on is distinct from today;
end;
$$;

comment on function public.note_member_hint_shown(text) is
  'Counts a day on which a tip for new members showed to the caller, once a day and at most three days (board A16).';

revoke all on function public.note_member_hint_shown(text) from public;
grant execute on function public.note_member_hint_shown(text) to authenticated;

-- close_member_hint: Got it, Hide these tips, or the member used the thing the hint explains.
-- Inputs: the key. Returns: nothing. Closing twice keeps the first time.
-- Errors: insufficient_privilege when signed out or for a staff account; check_violation for an
-- unknown key.
-- Where it fits: the Home box's Hide these tips, each hint's Got it and the stop rules of the brief.
create or replace function public.close_member_hint(wanted_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null or public.is_staff_account(caller_id) then
    raise exception 'Log in to close tips.' using errcode = 'insufficient_privilege';
  end if;
  if not coalesce(public.member_hint_key_is_known(wanted_key), false) then
    raise exception 'No tip has this name.' using errcode = 'check_violation';
  end if;
  insert into public.member_hints (user_id, hint_key, closed_at)
  values (caller_id, wanted_key, now())
  on conflict (user_id, hint_key) do update
    set closed_at = coalesce(member_hints.closed_at, now());
end;
$$;

comment on function public.close_member_hint(text) is
  'Closes a tip for new members for good for the caller (board A16).';

revoke all on function public.close_member_hint(text) from public;
grant execute on function public.close_member_hint(text) to authenticated;

-- Step 4: staff switch the tips beside the writing days and the reading goal.
-- admin_set_writing_feature_shown: as in …_newlook_reading_goal.sql, plus member_tips.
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
  -- Step 1: the Writers' hub staff only, and only these four switches.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can switch writing days.' using errcode = 'insufficient_privilege';
  end if;
  if feature_key is null
     or feature_key not in ('writing_days', 'writing_milestones', 'reading_goal', 'member_tips') then
    raise exception 'Only writing_days, writing_milestones, reading_goal and member_tips switch here.' using errcode = 'check_violation';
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
  'Contest staff: switch the writing days week, the milestones, the reading goal or the tips for new members on or off, logged like a Settings flag (NEWLOOK-3c, reading goal, A16).';

revoke all on function public.admin_set_writing_feature_shown(text, boolean) from public;
grant execute on function public.admin_set_writing_feature_shown(text, boolean) to authenticated;


-- Step 5: Download my data and Delete my account cover the new table (database tests 210, 211).
/*
 * data_export_tables: as before, plus member_hints (A16 tips for new members).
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
    ('member_hints', true, null),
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
 * account_deletion_rules: as before, plus member_hints (A16 tips for new members).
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
$$
;
