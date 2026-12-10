-- NEWLOOK-7b (board D20, "History" in the chapter editor): the chapter's earlier versions.
--
-- What it adds:
-- 1. keep_chapter_autosave(), a trigger on chapters: when the writer's own save changes the
--    words and no snapshot was kept in the last 10 minutes, the words the save replaces are kept
--    as an "autosave" revision, stamped with the moment they were replaced. So History holds the
--    text as it was every 10 minutes or so of writing (the first save of a sitting keeps what the
--    chapter said before it), next to the published versions S1-E3-03 already keeps.
-- 2. my_chapter_versions(chapter_code): the list History shows on the left ("Today, 14:12 ·
--    Autosave", "Yesterday, 21:40 · Published"), the writer's own chapter only, the last 90 days.
--    The text of one version is read straight from chapter_revisions (its policy
--    chapter_revisions_select_own already lets the writer read their own).
-- 3. restore_chapter_version(version_id, expected_version): "Restore this version". The draft
--    as it is now is kept as a version first ("Now stays as a version, so nothing is lost"), then
--    the draft takes the old words. Readers see them only after Publish.
-- 4. purge_old_chapter_autosaves(), daily: autosave snapshots go after 90 days ("Kept for 90
--    days", board D20). Published, updated and restored versions stay with their chapter.
--
-- Who calls it: the editor's History (src/features/writing/api/chapterHistory.ts) and pg_cron.
-- Tests: supabase/tests/database/482-newlook-7b-chapter-history.test.sql.

-- 1. The autosave snapshot ------------------------------------------------------------------

/**
 * keep_chapter_autosave(): keeps the words a save replaces, at most once every 10 minutes.
 * Fires after an update of a chapter's draft title or text. Only the writer's own session counts
 * (auth.uid() is the chapter's owner): a classics load or a staff fix keeps its own revisions.
 * The snapshot is stamped when it is taken: "Today, 14:12 · Autosave" is the text as it stood
 * until 14:12.
 * Returns the new row unchanged; raises nothing.
 */
create or replace function public.keep_chapter_autosave()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: only the writer's own saves.
  if caller_id is null or caller_id <> new.user_id then
    return new;
  end if;
  -- Step 2: only when the words changed (a status change or a reorder keeps nothing).
  if new.draft_body is not distinct from old.draft_body
    and new.draft_title is not distinct from old.draft_title then
    return new;
  end if;
  -- Step 3: an empty draft is nothing to go back to.
  if btrim(coalesce(old.draft_body, '')) = '' and btrim(coalesce(old.draft_title, '')) = '' then
    return new;
  end if;
  -- Step 4: at most one snapshot in any 10 minutes of writing.
  if exists (
    select 1 from public.chapter_revisions as kept
    where kept.chapter_id = new.id
      and kept.reason = 'autosave'
      and kept.created_at > now() - interval '10 minutes'
  ) then
    return new;
  end if;
  -- Step 5: keep the words as they stood until now.
  insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body)
  values (new.id, new.user_id, caller_id, 'autosave', old.draft_title, old.draft_body);
  return new;
end;
$$;

comment on function public.keep_chapter_autosave() is
  'Trigger: keeps the words a writer''s own save replaces as an autosave revision, at most once every 10 minutes (NEWLOOK-7b, board D20).';

revoke execute on function public.keep_chapter_autosave() from public, anon, authenticated;

create trigger chapters_keep_autosave
  after update of draft_title, draft_body on public.chapters
  for each row
  execute function public.keep_chapter_autosave();

-- 2. The list of versions -------------------------------------------------------------------

/**
 * my_chapter_versions(chapter_code): the writer's own chapter's versions of the last 90 days,
 * newest first, at most 50: {outcome: ok, versions: [{id, created_at, reason, word_count}]}, or
 * {outcome: not_found} for a chapter that isn't the caller's (or doesn't exist).
 * Errors: raises insufficient_privilege when signed out.
 */
create or replace function public.my_chapter_versions(chapter_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_chapter_id uuid;
  listed jsonb;
begin
  if caller_id is null then
    raise exception 'Sign in to see a chapter''s history.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the caller's own live chapter.
  select chapters.id into target_chapter_id from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if target_chapter_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: its versions of the last 90 days ("Kept for 90 days", board D20).
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', recent.id,
      'created_at', recent.created_at,
      'reason', recent.reason,
      'word_count', public.count_words(recent.body)
    ) order by recent.created_at desc), '[]'::jsonb)
  into listed
  from (
    select kept.id, kept.created_at, kept.reason, kept.body
    from public.chapter_revisions as kept
    where kept.chapter_id = target_chapter_id
      and kept.user_id = caller_id
      and kept.created_at > now() - interval '90 days'
    order by kept.created_at desc
    limit 50
  ) as recent;
  return jsonb_build_object('outcome', 'ok', 'versions', listed);
end;
$$;

comment on function public.my_chapter_versions(text) is
  'History (board D20): the caller''s own chapter''s versions of the last 90 days, newest first, at most 50: {outcome: ok, versions: [{id, created_at, reason, word_count}]} | {outcome: not_found} (NEWLOOK-7b).';

revoke execute on function public.my_chapter_versions(text) from public, anon;
grant execute on function public.my_chapter_versions(text) to authenticated;

-- 3. Restore ------------------------------------------------------------------------------

/**
 * restore_chapter_version(version_id, expected_version): puts an earlier version's title and text
 * back into the draft. The draft as it is now is kept as a version first, so nothing is lost; the
 * published text doesn't change until the writer publishes. Answers like save_chapter_draft():
 * {status: saved, version, saved_at, word_count} | conflict (the draft moved on elsewhere) |
 * not_active | not_found (a version that isn't the caller's, or its chapter is gone).
 * Errors: raises insufficient_privilege when signed out.
 */
create or replace function public.restore_chapter_version(version_id uuid, expected_version integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chosen public.chapter_revisions;
  chapter public.chapters;
  saved_time timestamptz := now();
begin
  if caller_id is null then
    raise exception 'Sign in to restore a version.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the account gate, as for every save (is_active_member, S1-E1-02).
  if not public.is_active_member() then
    return jsonb_build_object('status', 'not_active');
  end if;
  -- Step 2: the caller's own version and its live chapter, locked against a save in between.
  select * into chosen from public.chapter_revisions
  where chapter_revisions.id = version_id and chapter_revisions.user_id = caller_id;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  select * into chapter from public.chapters
  where chapters.id = chosen.chapter_id and chapters.user_id = caller_id and chapters.deleted_at is null
  for update;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  -- Step 3: the same conflict rule as the autosave (S1-E3-02b).
  if chapter.draft_version <> expected_version then
    return jsonb_build_object('status', 'conflict', 'version', chapter.draft_version,
      'saved_at', chapter.draft_saved_at);
  end if;
  -- Step 4: "Now stays as a version, so nothing is lost" (board D20).
  insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body)
  values (chapter.id, chapter.user_id, caller_id, 'autosave', chapter.draft_title, chapter.draft_body);
  -- Step 5: the draft takes the chosen words; the published text stays as it is.
  update public.chapters set
    draft_title = chosen.title,
    draft_body = chosen.body,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time,
    word_count = public.count_words(chosen.body)
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1,
    'saved_at', saved_time, 'word_count', public.count_words(chosen.body));
end;
$$;

comment on function public.restore_chapter_version(uuid, integer) is
  'History''s Restore this version (board D20): keeps the draft as a version, then puts the chosen version''s words in the draft: {status: saved, version, saved_at, word_count} | conflict | not_active | not_found (NEWLOOK-7b).';

revoke execute on function public.restore_chapter_version(uuid, integer) from public, anon;
grant execute on function public.restore_chapter_version(uuid, integer) to authenticated;

-- 4. Kept for 90 days ---------------------------------------------------------------------

/**
 * purge_old_chapter_autosaves(): deletes autosave snapshots older than 90 days and returns how
 * many went. Published, updated and restored versions stay with their chapter (docs/retention.md).
 * Called daily by pg_cron.
 */
create or replace function public.purge_old_chapter_autosaves()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed integer;
begin
  delete from public.chapter_revisions
  where chapter_revisions.reason = 'autosave'
    and chapter_revisions.created_at < now() - interval '90 days';
  get diagnostics removed = row_count;
  return removed;
end;
$$;

comment on function public.purge_old_chapter_autosaves() is
  'Daily: deletes autosave snapshots older than 90 days ("Kept for 90 days", board D20); returns how many went (NEWLOOK-7b).';

revoke execute on function public.purge_old_chapter_autosaves() from public, anon, authenticated;

select cron.schedule('purge-old-chapter-autosaves', '43 3 * * *',
  'select public.purge_old_chapter_autosaves()');
