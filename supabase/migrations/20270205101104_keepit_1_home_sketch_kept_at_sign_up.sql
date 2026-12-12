/**
 * Migration KEEPIT-1: the home page's small editor keeps what a visitor typed, through sign-up.
 *
 * Why: Robert, 12 Dec 2026, 06:03 UTC: someone who writes a chapter title and the start of a
 * chapter in the home page's editor (board A02, LandingWriteSketch), presses "Keep it: join free"
 * and signs up "should have it as a draft in their account". Decided on his card at 06:05 UTC:
 * the sketch is kept with the account from the sign-up itself, so it is there whichever device
 * confirms the email or logs in next; Write shows it as a draft, and it becomes chapter 1 once
 * the writer gives the story its category, rating and language (nothing preselected, product
 * rule). Before this, "Keep it" was a plain link and the text was lost.
 *
 * How it travels:
 *   1. The home page keeps the sketch in the browser (src/lib/keptSketch.ts) when "Keep it" is
 *      pressed; the sign-up form sends it as `sketch` ({title, body, layout}) in the sign-up data.
 *   2. Supabase Auth writes the sign-up data to auth.users.raw_user_meta_data; the sign-up trigger
 *      makes the profile (create_profile_from_sign_up()), and this migration's trigger on
 *      profiles copies the sketch into kept_sketches and takes it out of the sign-up data, so the
 *      text never rides in the member's session token. A sketch that breaks a rule (too long,
 *      HTML) is dropped quietly: the sketch never stops a sign-up.
 *   3. my_kept_sketch() tells Write there is one; start_chapter_from_kept_sketch() turns it into
 *      the first chapter of the story the writer has just made, then deletes it;
 *      discard_kept_sketch() deletes it.
 *
 * What it adds:
 *   kept_sketches                         one private sketch per member (user content)
 *   keep_sign_up_sketch()                 trigger on profiles: sign-up data -> kept_sketches
 *   drop_sign_up_sketch()                 trigger on auth.users: later writes lose the sketch
 *   my_kept_sketch()                      the member's own sketch: title, first lines, words, layout
 *   start_chapter_from_kept_sketch(slug)  the sketch becomes a new draft chapter of that story
 *   discard_kept_sketch()                 the member throws it away
 *   account_deletion_rules(), data_export_tables(): one row each (deleted with the account,
 *   included in the data download).
 * A Google, Apple or Microsoft sign-up (social_login, off today) doesn't carry the sketch yet:
 * a follow-up in the pull request.
 * Tests: supabase/tests/database/513-keepit-kept-sketch.test.sql, e2e/keep-sketch.spec.ts.
 */

/* ---------- 1. The table ---------- */

create table public.kept_sketches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  title text not null default '',
  body text not null default '',
  layout text not null default 'prose',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Chapter titles stop at 200 characters (TITLES-1); the home page's box holds a short start.
  constraint kept_sketches_title_length check (char_length(title) <= 200),
  constraint kept_sketches_body_length check (char_length(body) <= 10000),
  constraint kept_sketches_layout_known check (layout in ('prose', 'poem', 'play')),
  constraint kept_sketches_not_empty check (btrim(title) <> '' or btrim(body) <> '')
);

comment on table public.kept_sketches is 'kind: user_content; reportable: story
What a visitor typed in the home page''s small editor before joining, kept with the new account until it becomes a chapter or the member deletes it (KEEPIT-1; Robert, 12 Dec 2026). Only the member reads it; nobody else ever sees it.';
comment on column public.kept_sketches.body is 'The sketch as chapter text (the Markdown subset of rule 8), made by the home page''s editor (src/features/website/lib/sketchEditor.ts, src/lib/keptSketch.ts) and checked with check_chapter_text().';
comment on column public.kept_sketches.layout is 'The layout picked in the home page''s editor: prose, poem or play, as chapters.layout.';

alter table public.kept_sketches enable row level security;

-- Only the member reads their own sketch; writes go through the functions below.
create policy kept_sketches_select_own on public.kept_sketches
  for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy kept_sketches_select_own on public.kept_sketches is
  'The member reads only their own kept sketch (KEEPIT-1). Nobody else, staff included, reads it here; it is private writing like a draft chapter. Changes go through start_chapter_from_kept_sketch() and discard_kept_sketch().';

grant select on public.kept_sketches to authenticated;

/* ---------- 2. Sign-up data -> kept_sketches ---------- */

/**
 * keep_sign_up_sketch: the trigger on profiles that keeps a sketch sent with the sign-up.
 * Input: the new profile row; it reads `sketch` from that account's sign-up data
 * (auth.users.raw_user_meta_data). Returns the row unchanged.
 * Steps: read the sketch; tidy and check it like a chapter; keep it; take it out of the sign-up
 * data. Any problem drops the sketch and the sign-up goes on (the sketch never refuses an
 * account).
 * Where it fits: Supabase Auth sign-up -> handle_new_auth_user() -> create_profile_from_sign_up()
 * inserts the profile -> this trigger.
 */
create or replace function public.keep_sign_up_sketch()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  sent jsonb;
  clean_title text;
  clean_body text;
  clean_layout text;
begin
  -- Step 1: the sketch, if the sign-up sent one.
  select users.raw_user_meta_data -> 'sketch' into sent
  from auth.users where users.id = new.id;
  if sent is null or jsonb_typeof(sent) <> 'object' then
    return new;
  end if;
  begin
    -- Step 2: tidy it as the editor would: spaces in the title, ș and ț, the chapter text rules.
    clean_title := left(public.normalise_romanian_letters(
      regexp_replace(btrim(coalesce(sent ->> 'title', '')), '\s+', ' ', 'g')), 200);
    clean_body := public.check_chapter_text(btrim(coalesce(sent ->> 'body', '')));
    clean_layout := coalesce(nullif(sent ->> 'layout', ''), 'prose');
    -- Step 3: keep it (the table's checks refuse an empty or over-long one).
    if clean_title <> '' or clean_body <> '' then
      insert into public.kept_sketches (user_id, title, body, layout)
      values (new.id, clean_title, clean_body, clean_layout);
    end if;
  exception when others then
    -- A sketch that breaks a rule is dropped: the account matters more than the sketch.
    null;
  end;
  -- Step 4: the text leaves the sign-up data, so it never travels in the session token.
  update auth.users
  set raw_user_meta_data = auth.users.raw_user_meta_data - 'sketch'
  where auth.users.id = new.id;
  return new;
end;
$$;

comment on function public.keep_sign_up_sketch() is
  'Internal trigger: keeps the home page sketch sent with the sign-up in kept_sketches and takes it out of the sign-up data; a broken sketch is dropped, never the sign-up (KEEPIT-1).';

revoke all on function public.keep_sign_up_sketch() from public, anon, authenticated;

create trigger profiles_keep_sign_up_sketch
  after insert on public.profiles
  for each row execute function public.keep_sign_up_sketch();

/**
 * drop_sign_up_sketch: trigger before every update of auth.users that takes 'sketch' out of the
 * sign-up data.
 * Why: Supabase Auth writes the user's metadata back from its own copy right after the insert,
 * and again when the email is confirmed, which would put the sketch back after Step 4 above
 * (found by Mac job DN, 12 Dec 2026). The sketch is already in kept_sketches by then, so every
 * later write is cleaned and the text never travels in the session token.
 * Inputs: the row being written. Returns it without 'sketch'. Errors: none.
 */
create or replace function public.drop_sign_up_sketch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.raw_user_meta_data ? 'sketch' then
    new.raw_user_meta_data := new.raw_user_meta_data - 'sketch';
  end if;
  return new;
end;
$$;

comment on function public.drop_sign_up_sketch() is
  'Internal trigger on auth.users: takes the home page sketch out of every later write of the sign-up data, because Supabase Auth writes its own copy back after the insert (KEEPIT-1).';

revoke all on function public.drop_sign_up_sketch() from public, anon, authenticated;

create trigger auth_users_drop_sign_up_sketch
  before update on auth.users
  for each row execute function public.drop_sign_up_sketch();

/* ---------- 3. What the member does with it ---------- */

/**
 * my_kept_sketch: the signed-in member's kept sketch, for the card in Write.
 * Returns {title, opening, words, layout, keptAt}, or null when there is none.
 * Errors: none; a visitor gets null.
 * Where it fits: src/features/writing/hooks/useKeptSketch.ts.
 */
create or replace function public.my_kept_sketch()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'title', sketches.title,
    -- The first paragraph as plain words, so the card shows the writing itself (canvas V65):
    -- bold marks and backslash escapes of the Markdown subset come off, cut at 200 characters.
    'opening', left(btrim(regexp_replace(
      replace(split_part(sketches.body, chr(10) || chr(10), 1), '**', ''),
      '\\(.)', '\1', 'g')), 200),
    'words', public.count_words(sketches.body),
    'layout', sketches.layout,
    'keptAt', sketches.created_at)
  from public.kept_sketches as sketches
  where sketches.user_id = (select auth.uid());
$$;

comment on function public.my_kept_sketch() is
  'The caller''s kept home page sketch: {title, opening, words, layout, keptAt}, or null (KEEPIT-1).';

revoke all on function public.my_kept_sketch() from public, anon;
grant execute on function public.my_kept_sketch() to authenticated;

/**
 * start_chapter_from_kept_sketch: turns the caller's kept sketch into a new draft chapter of one
 * of their own stories, then deletes the sketch.
 * Input: story_slug, the story the writer has just made.
 * Returns {outcome: ok, code, position} | no_sketch | not_active | not_found | is_translation,
 * the same outcomes as create_chapter(), which it calls first.
 * Errors: 'Sign in to add a chapter.' (42501) for a visitor, from create_chapter().
 * Where it fits: the New story form's last step, when the writer came from the card in Write
 * (useNewStoryForm, ?from=sketch); the chapter editor then opens on the chapter.
 */
create or replace function public.start_chapter_from_kept_sketch(story_slug text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  sketch public.kept_sketches;
  made jsonb;
begin
  -- Step 1: the caller's sketch; without one, nothing to do.
  select * into sketch from public.kept_sketches where kept_sketches.user_id = caller_id;
  if sketch.id is null then
    return jsonb_build_object('outcome', 'no_sketch');
  end if;
  -- Step 2: an empty chapter through the usual door (the account gate, the writer's own story).
  made := public.create_chapter(story_slug);
  if made ->> 'outcome' <> 'ok' then
    return made;
  end if;
  -- Step 3: the sketch becomes the chapter's draft, its layout and its count.
  update public.chapters
  set draft_title = sketch.title,
      draft_body = sketch.body,
      layout = sketch.layout,
      is_poem = sketch.layout = 'poem',
      word_count = public.count_words(sketch.body),
      draft_saved_at = now()
  where chapters.code = made ->> 'code' and chapters.user_id = caller_id;
  -- Step 4: the sketch is used up.
  delete from public.kept_sketches where kept_sketches.id = sketch.id;
  return made;
end;
$$;

comment on function public.start_chapter_from_kept_sketch(text) is
  'Turns the caller''s kept home page sketch into a new draft chapter of their own story and deletes the sketch: {outcome: ok, code, position} | no_sketch | not_active | not_found | is_translation (KEEPIT-1).';

revoke all on function public.start_chapter_from_kept_sketch(text) from public, anon;
grant execute on function public.start_chapter_from_kept_sketch(text) to authenticated;

/**
 * discard_kept_sketch: deletes the caller's kept sketch.
 * Returns true when there was one. Errors: none; a visitor gets false.
 * Where it fits: "Delete" on the card in Write.
 */
create or replace function public.discard_kept_sketch()
returns boolean
language sql
security definer
set search_path = ''
as $$
  with gone as (
    delete from public.kept_sketches where kept_sketches.user_id = (select auth.uid()) returning 1
  )
  select exists (select 1 from gone);
$$;

comment on function public.discard_kept_sketch() is
  'Deletes the caller''s kept home page sketch; true when there was one (KEEPIT-1).';

revoke all on function public.discard_kept_sketch() from public, anon;
grant execute on function public.discard_kept_sketch() to authenticated;

/* ---------- 4. Deleting an account and downloading data ---------- */

-- The sketch is the member's own writing: deleted with the account and in the data download.
CREATE OR REPLACE FUNCTION public.account_deletion_rules() RETURNS TABLE("table_name" "text", "action" "text", "step" integer, "why" "text")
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


CREATE OR REPLACE FUNCTION public.data_export_tables() RETURNS TABLE("table_name" "text", "is_included" boolean, "why_left_out" "text")
    LANGUAGE "sql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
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
    ('kept_sketches', true, null),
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
$$;
