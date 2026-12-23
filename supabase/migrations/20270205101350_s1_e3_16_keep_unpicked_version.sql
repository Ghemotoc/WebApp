-- S1-E3-16: when a writer picks between two versions of a chapter, the other one stays in History.
--
-- Why: after a chapter changed on two devices the editor asks which version to keep (S1-E3-02b).
-- Until now the other one could be lost: the server's text was kept only when no automatic
-- version was 10 minutes old or newer, and this device's text was never kept.
--
-- What it adds:
-- 1. keep_chapter_words(), an inner helper: puts words in History once, never twice.
-- 2. keep_chapter_autosave() (NEWLOOK-7b) uses the helper. Its 10 minutes stay as they are.
-- 3. keep_unpicked_chapter_version(chapter_code, unpicked_title, unpicked_body): the one way in
--    for the website and the apps, only for the chapter's writer, called before the pick is applied.
-- 4. The hourly limit "chapter_pick" in the rate_limits setting (S1-E10-12).
--
-- No new table or policy: chapter_revisions_select_own (S1-E3-02a) already lets only the writer
-- read the versions, restore_chapter_version() restores them, and purge_old_chapter_autosaves()
-- deletes them after 90 days (docs/retention.md).
-- Who calls it: src/features/writing/api/chapterHistory.ts.
-- Tests: supabase/tests/database/640-keep-unpicked-version.test.sql.

-- 1. Words go in History once ---------------------------------------------------------------

/**
 * keep_chapter_words(target_chapter_id, writer_id, kept_title, kept_body): keeps a title and a
 * text as an automatic version, unless History already lists the same words.
 * "Already lists" is what my_chapter_versions() shows: the 50 newest of the last 90 days. An
 * automatic version with the same words moves to now, so it stays for 90 days from this moment;
 * a published or restored one is left as it is.
 * Returns true when a new version was added, false when the words were already there.
 * Who calls it: keep_chapter_autosave() and keep_unpicked_chapter_version(); nobody else may.
 */
create function public.keep_chapter_words(
  target_chapter_id uuid,
  writer_id uuid,
  kept_title text,
  kept_body text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  same_words public.chapter_revisions;
begin
  -- Step 1: look for the same words among the versions History lists.
  select listed.* into same_words
  from (
    select * from public.chapter_revisions
    where chapter_revisions.chapter_id = target_chapter_id
      and chapter_revisions.created_at > now() - interval '90 days'
    order by chapter_revisions.created_at desc
    limit 50
  ) as listed
  where listed.title = kept_title and listed.body = kept_body
  order by listed.created_at desc
  limit 1;
  -- Step 2: new words become a new version.
  if same_words.id is null then
    insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body)
    values (target_chapter_id, writer_id, writer_id, 'autosave', kept_title, kept_body);
    return true;
  end if;
  -- Step 3: the same words again: an automatic version starts its 90 days anew.
  if same_words.reason = 'autosave' then
    update public.chapter_revisions set created_at = now() where chapter_revisions.id = same_words.id;
  end if;
  return false;
end;
$$;

comment on function public.keep_chapter_words(uuid, uuid, text, text) is
  'Puts a chapter''s words in History as an automatic version, never twice; true when a version was added. Called by keep_chapter_autosave() and keep_unpicked_chapter_version() (S1-E3-16).';

revoke execute on function public.keep_chapter_words(uuid, uuid, text, text) from public, anon, authenticated;

-- 2. The automatic versions use it too -------------------------------------------------------

/**
 * keep_chapter_autosave(): keeps the words a save replaces, at most once every 10 minutes
 * (NEWLOOK-7b). Since S1-E3-16 the words go through keep_chapter_words(), so a text that History
 * already lists isn't kept a second time.
 * Fires after an update of a chapter's draft title or text. Only the writer's own session counts
 * (auth.uid() is the chapter's owner): a classics load or a staff fix keeps its own revisions.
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
  -- Step 5: keep the words as they stood until now, once.
  perform public.keep_chapter_words(new.id, new.user_id, old.draft_title, old.draft_body);
  return new;
end;
$$;

-- 3. The version the writer didn't pick ------------------------------------------------------

/**
 * keep_unpicked_chapter_version(chapter_code, unpicked_title, unpicked_body): puts the version a
 * writer did not pick in History, before the pick is applied. The 10 minutes of the automatic
 * versions don't count here: a pick is always kept.
 * Inputs: the chapter's code, and the words that lose.
 * - The writer keeps this device's text: leave title and body out. The saved draft is kept.
 * - The writer keeps the saved draft: give this device's title and body. They follow the same
 *   rules as a save (length, no HTML, safe links, the writer's own pictures).
 * Returns {status: kept} | {status: already_kept} (History or the draft holds the same words) |
 *   {status: nothing_to_keep} (no title and no words) | {status: not_active} | {status: not_found}
 *   (not the caller's chapter, or deleted).
 * Errors: insufficient_privilege when signed out; check_violation when the words break a rule;
 *   program_limit_exceeded over the hourly limit. The caller then keeps both texts on screen.
 * It changes nothing in the chapter itself.
 */
create function public.keep_unpicked_chapter_version(
  chapter_code text,
  unpicked_title text default null,
  unpicked_body text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  keeps_saved_draft boolean := unpicked_title is null and unpicked_body is null;
  kept_title text;
  kept_body text;
begin
  -- Step 1: a signed-in writer who may write (is_active_member, S1-E1-02).
  if caller_id is null then
    raise exception 'Sign in to keep a version.' using errcode = 'insufficient_privilege';
  end if;
  if not public.is_active_member() then
    return jsonb_build_object('status', 'not_active');
  end if;
  -- Step 2: their own live chapter, locked so two calls at once can't keep the same words twice.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null
  for update;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  -- Step 3: the words that lose: the saved draft, or this device's text under a save's rules.
  if keeps_saved_draft then
    kept_title := chapter.draft_title;
    kept_body := chapter.draft_body;
  else
    kept_title := public.normalise_romanian_letters(
      regexp_replace(btrim(coalesce(unpicked_title, '')), '\s+', ' ', 'g'));
    if char_length(kept_title) > 200 then
      raise exception 'A chapter title can have at most 200 characters (TITLES-1).' using errcode = 'check_violation';
    end if;
    kept_body := public.check_chapter_text(coalesce(unpicked_body, ''));
    perform public.check_chapter_pictures(kept_body, caller_id);
    perform public.check_chapter_embeds(kept_body, caller_id);
  end if;
  -- Step 4: nothing to keep, or the draft already says the same.
  if btrim(coalesce(kept_title, '')) = '' and btrim(coalesce(kept_body, '')) = '' then
    return jsonb_build_object('status', 'nothing_to_keep');
  end if;
  if not keeps_saved_draft and kept_title = chapter.draft_title and kept_body = chapter.draft_body then
    return jsonb_build_object('status', 'already_kept');
  end if;
  -- Step 5: the hourly limit, so nobody can fill History with it (S1-E10-12).
  perform public.take_rate_limit('chapter_pick');
  -- Step 6: into History, once.
  if public.keep_chapter_words(chapter.id, caller_id, kept_title, kept_body) then
    return jsonb_build_object('status', 'kept');
  end if;
  return jsonb_build_object('status', 'already_kept');
end;
$$;

comment on function public.keep_unpicked_chapter_version(text, text, text) is
  'Keeps the version a writer didn''t pick in the chapter''s History, before the pick is applied: the saved draft when title and body are left out, else the given words: {status: kept | already_kept | nothing_to_keep | not_active | not_found} (S1-E3-16).';

revoke execute on function public.keep_unpicked_chapter_version(text, text, text) from public, anon;
grant execute on function public.keep_unpicked_chapter_version(text, text, text) to authenticated;

-- 4. The hourly limit ------------------------------------------------------------------------

-- 20 picks an hour for a new account and 40 for an older one: far above real use (a pick follows a
-- clash between two devices). Staff change it in Settings › Rate limits.
update public.settings
set value = value || '{"chapter_pick": {"new_account": 20, "older_account": 40}}'::jsonb
where key = 'rate_limits' and not (value ? 'chapter_pick');
