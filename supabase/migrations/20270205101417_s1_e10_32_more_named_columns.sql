-- Members and visitors read named columns of thirteen more tables (S1-E10-32, the second part of S1-E10-31).
--
-- A policy chooses which rows a person reads; a table grant opens every column of those rows. These tables
-- also hold which staff member did something, and the reason staff wrote when they refused a tag. No page
-- shows either, so the grant now names the other columns (GDPR art. 5(1)(f), 25 and 32). A column added
-- later stays closed until a migration opens it.
--
-- No page changes: the website reads five of these tables directly and names its columns, all of them open
-- here; every other read goes through a function that checks the caller. Database test 660 has the guard: a
-- new column named ..._by_user_id that a member or a visitor could read fails the build.


/* ---------- 1. Tables where a member reads their own rows, or every member the same ones ---------- */

revoke select on public.certificates from authenticated;
grant select (id, user_id, space_id, teacher_user_id, programme_name, result, class_name, school_name,
              teacher_name, code, signed_at, revoked_at, revoke_reason, created_at, updated_at,
              contest_id, look_colour, look_pattern, look_seal, look_crest_colours,
              crest_picture_id, award_slot)
  on public.certificates to authenticated;

revoke select on public.chapter_revisions from authenticated;
grant select (id, chapter_id, user_id, reason, title, body, layout_fields, created_at)
  on public.chapter_revisions to authenticated;

revoke select on public.class_point_gifts from authenticated;
grant select (id, user_id, space_id, chapter_id, receiver_user_id, week_start, points, note, removed_at,
              removed_reason, created_at, updated_at)
  on public.class_point_gifts to authenticated;

revoke select on public.contest_entries from authenticated;
grant select (id, user_id, contest_id, story_id, status, entered_at, withdrawn_at, created_at, updated_at,
              disqualified_at, statement_id, award, prize_sent_at, prize_parent_consent)
  on public.contest_entries to authenticated;

revoke select on public.customisation_change_requests from authenticated;
grant select (id, user_id, item, space_id, reason, due_at, resolved_at, outcome, created_at, updated_at)
  on public.customisation_change_requests to authenticated;

revoke select on public.forum_threads from authenticated;
grant select (id, user_id, forum_id, thread_number, title, last_post_number, last_post_at, created_at, updated_at,
              deleted_at, is_sticky, locked_at, lock_reason, bumped_at, answer_post_id,
              continues_in_thread_id, due_at)
  on public.forum_threads to authenticated;

revoke select on public.home_comment_picks from authenticated;
grant select (id, user_id, comment_id, agreed_at, declined_at, created_at, updated_at, deleted_at)
  on public.home_comment_picks to authenticated;

revoke select on public.report_detail_requests from authenticated;
grant select (id, user_id, report_id, case_id, question, answer, answered_at, created_at, updated_at)
  on public.report_detail_requests to authenticated;

revoke select on public.writer_spotlights from authenticated;
grant select (id, user_id, starts_on, reason_ro, reason_en, agreed_at, declined_at, created_at, updated_at,
              deleted_at, interview_url)
  on public.writer_spotlights to authenticated;

revoke select on public.learning_path_steps from authenticated;
grant select (id, day_number, title_ro, title_en, lesson_ro, lesson_en, task_ro, task_en, created_at, updated_at)
  on public.learning_path_steps to authenticated;


/* ---------- 2. Tables that everyone reads, also without an account ---------- */

revoke select on public.tags from anon, authenticated;
grant select (id, name, normalised_name, created_at, updated_at, status, is_recommended, decided_at, genre_slug,
              mood_slug)
  on public.tags to anon, authenticated;

revoke select on public.tag_names from anon, authenticated;
grant select (id, tag_id, language_code, name, normalised_name, created_at, updated_at)
  on public.tag_names to anon, authenticated;

revoke select on public.safety_contacts from anon, authenticated;
grant select (id, country_code, kind, position, label, phone_number, link, opening_hours, note, confidence,
              last_checked_on, checked_by, created_at, updated_at, opening_hours_ro)
  on public.safety_contacts to anon, authenticated;
