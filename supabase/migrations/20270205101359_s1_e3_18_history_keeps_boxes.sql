-- S1-E3-18: History brings back the boxes of a recipe or a how-to guide, not only its words.
--
-- Why: a recipe and a how-to guide are written in boxes (COOK-1, COOK-3), and the chapter's words
-- are written from those boxes at every save. History kept the words only (NEWLOOK-7b), so
-- "Restore this version" put the old words in the draft, left the new boxes in place, and the
-- next save wrote the words from the new boxes again. The restored version was gone.
--
-- What it adds:
-- 1. chapter_revisions.layout_fields: the boxes as they stood with those words. Empty for a
--    written chapter and for every version kept before this release.
-- 2. Inner helpers: the boxes that belong to a layout (boxes_of_layout), the rules boxes must pass (checked_layout_fields, moved out of
--    save_chapter_layout_fields() so a kept version passes the same ones), and a version without
--    the photos that are gone (body_without_lost_pictures, boxes_without_lost_pictures).
-- 3. Every function that keeps a version keeps the boxes too: a save, a publish, an update, a
--    restore and the version a writer doesn't pick (S1-E3-16).
-- 4. restore_chapter_version() brings the boxes back, and answers "no_boxes" and changes nothing
--    when a recipe's or a guide's version has none.
--
-- Photos: the boxes hold only a photo's ID and its alt text. No photo is kept longer than before.
-- No new table or policy: chapter_revisions_select_own (S1-E3-02a) lets only the writer read a
-- version, and versions go when they went before (docs/retention.md).
-- Who calls it: src/features/writing/api/chapterHistory.ts and api/layoutFields.ts.
-- Tests: supabase/tests/database/642-history-keeps-boxes.test.sql.

-- 1. A version's boxes -----------------------------------------------------------------------

alter table public.chapter_revisions
  add column layout_fields jsonb
  constraint chapter_revisions_layout_fields_are_objects
    check (layout_fields is null or jsonb_typeof(layout_fields) = 'object');

comment on column public.chapter_revisions.layout_fields is
  'A recipe''s or how-to''s boxes as they stood with these words; null for a written chapter and for versions kept before S1-E3-18.';

-- 2. Inner helpers ---------------------------------------------------------------------------

/**
 * boxes_of_layout(fields, chapter_layout): the boxes when they are a recipe's in a recipe or a
 * guide's in a guide; null for a written layout and for the other layout's boxes, which a chapter
 * that changed layout may still hold. clean_layout_fields() always writes "ingredients" for a
 * recipe and "materials" for a guide, so those two tell them apart.
 * Who calls it: every function that keeps a version of a chapter, and restore_chapter_version().
 */
create function public.boxes_of_layout(fields jsonb, chapter_layout text) returns jsonb
    language sql immutable
    set search_path to ''
    as $$
  select case
    when chapter_layout = 'recipe' and fields ? 'ingredients' then fields
    when chapter_layout = 'how_to' and fields ? 'materials' then fields
  end;
$$;
comment on function public.boxes_of_layout(jsonb, text) is
  'Internal: saved recipe or how-to boxes when they belong to this chapter layout, else null (S1-E3-18).';

/**
 * writer_has_picture(wanted_picture_id, writer_id): true while a chapter picture or a drawing is
 * the writer's own and not deleted, the rule of every save (S1-E3-09, S1-E3-14).
 * Who calls it: the three helpers below.
 */
create function public.writer_has_picture(wanted_picture_id uuid, writer_id uuid) returns boolean
    language sql stable security definer
    set search_path to ''
    as $$
  select exists (
    select 1 from public.picture_checks
    where picture_checks.id = wanted_picture_id and picture_checks.user_id = writer_id
      and picture_checks.kind in ('chapter_picture', 'drawing')
      and picture_checks.deleted_at is null
  );
$$;
comment on function public.writer_has_picture(uuid, uuid) is
  'Internal: true while a chapter picture or drawing is this writer''s own and not deleted (S1-E3-18).';

/**
 * checked_layout_fields(chapter_layout, fields, writer_id): a recipe's or a guide's boxes, tidied,
 * under the rules of a save: the right shape, and only the writer's own photos (S1-E3-14).
 * Returns the tidied boxes. Errors: check_violation, with the hints of clean_layout_fields() or
 * picture_unknown.
 * Who calls it: save_chapter_layout_fields() and keep_unpicked_chapter_version().
 */
create function public.checked_layout_fields(chapter_layout text, fields jsonb, writer_id uuid) returns jsonb
    language plpgsql stable security definer
    set search_path to ''
    as $$
declare
  clean_fields jsonb := public.clean_layout_fields(chapter_layout, fields);
begin
  if exists (
    select 1 from public.layout_picture_ids(clean_fields) as used(picture_id)
    where not public.writer_has_picture(used.picture_id, writer_id)
  ) then
    raise exception 'That picture isn''t one of yours (S1-E3-14).'
      using errcode = 'check_violation', hint = 'picture_unknown';
  end if;
  return clean_fields;
end;
$$;
comment on function public.checked_layout_fields(text, jsonb, uuid) is
  'Internal: a recipe''s or how-to''s boxes, tidied, under the rules of a save, with only the writer''s own photos (S1-E3-18).';

/**
 * body_without_lost_pictures(body, writer_id): a version's words without the pictures the writer
 * no longer has. A picture is a paragraph of its own (![alt](picture:<id>)), so the paragraph
 * goes. Nothing else in the words changes. Without this the next save would be refused, because
 * a save takes only pictures that exist.
 * Who calls it: restore_chapter_version().
 */
create function public.body_without_lost_pictures(body text, writer_id uuid) returns text
    language plpgsql stable security definer
    set search_path to ''
    as $$
declare
  kept_body text := body;
  lost_picture_id uuid;
begin
  for lost_picture_id in
    select distinct used.picture_id from public.chapter_picture_references(body) as used
    where not public.writer_has_picture(used.picture_id, writer_id)
  loop
    -- The blank line before the picture goes with it; at the start of the text, the one after it.
    kept_body := regexp_replace(kept_body,
      '(^|\n\n)!\[(?:[^]\\]|\\.)*\]\(picture:' || lost_picture_id || '\)', '', 'g');
  end loop;
  if kept_body is distinct from body then
    kept_body := ltrim(kept_body, E'\n');
  end if;
  return kept_body;
end;
$$;
comment on function public.body_without_lost_pictures(text, uuid) is
  'Internal: a version''s words without the pictures deleted since then (S1-E3-18).';

/**
 * boxes_without_lost_pictures(fields, writer_id): a version's boxes without the photos the writer
 * no longer has: the photo of the dish or the finished piece, and each step's. The step stays.
 * Who calls it: restore_chapter_version().
 */
create function public.boxes_without_lost_pictures(fields jsonb, writer_id uuid) returns jsonb
    language plpgsql stable security definer
    set search_path to ''
    as $$
declare
  kept_fields jsonb := fields;
begin
  -- Step 1: the photo of the dish or the finished piece.
  if fields ? 'picture' and not public.writer_has_picture((fields #>> '{picture,id}')::uuid, writer_id) then
    kept_fields := kept_fields - 'picture';
  end if;
  -- Step 2: each step's photo, the steps in their order.
  if jsonb_array_length(coalesce(fields -> 'steps', '[]'::jsonb)) > 0 then
    kept_fields := jsonb_set(kept_fields, '{steps}', (
      select jsonb_agg(
        case when step.value ? 'picture'
               and not public.writer_has_picture((step.value #>> '{picture,id}')::uuid, writer_id)
             then step.value - 'picture' else step.value end
        order by step.ordinality)
      from jsonb_array_elements(fields -> 'steps') with ordinality as step(value, ordinality)));
  end if;
  return kept_fields;
end;
$$;
comment on function public.boxes_without_lost_pictures(jsonb, uuid) is
  'Internal: a version''s recipe or how-to boxes without the photos deleted since then (S1-E3-18).';

revoke all on function public.boxes_of_layout(jsonb, text) from public, anon, authenticated;
revoke all on function public.writer_has_picture(uuid, uuid) from public, anon, authenticated;
revoke all on function public.checked_layout_fields(text, jsonb, uuid) from public, anon, authenticated;
revoke all on function public.body_without_lost_pictures(text, uuid) from public, anon, authenticated;
revoke all on function public.boxes_without_lost_pictures(jsonb, uuid) from public, anon, authenticated;

-- 3. Every version keeps the boxes -----------------------------------------------------------

-- The two functions of S1-E3-16 take the boxes as one more input, so they are made again.
drop function public.keep_chapter_words(uuid, uuid, text, text);
drop function public.keep_unpicked_chapter_version(text, text, text);

/**
 * keep_chapter_words(target_chapter_id, writer_id, kept_title, kept_body, kept_fields): keeps a
 * title, a text and its boxes as an automatic version, unless History already lists the same.
 * As in S1-E3-16, and the boxes count too: the same words with other boxes are another version.
 * Returns true when a new version was added, false when it was already there.
 * Who calls it: keep_chapter_autosave() and keep_unpicked_chapter_version(); nobody else may.
 */
create function public.keep_chapter_words(target_chapter_id uuid, writer_id uuid, kept_title text, kept_body text,
  kept_fields jsonb) returns boolean
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  same_words public.chapter_revisions;
begin
  -- Step 1: look for the same words and boxes among the versions History lists.
  select listed.* into same_words
  from (
    select * from public.chapter_revisions
    where chapter_revisions.chapter_id = target_chapter_id
      and chapter_revisions.created_at > now() - interval '90 days'
    order by chapter_revisions.created_at desc
    limit 50
  ) as listed
  where listed.title = kept_title and listed.body = kept_body
    and listed.layout_fields is not distinct from kept_fields
  order by listed.created_at desc
  limit 1;
  -- Step 2: new words become a new version.
  if same_words.id is null then
    insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields)
    values (target_chapter_id, writer_id, writer_id, 'autosave', kept_title, kept_body, kept_fields);
    return true;
  end if;
  -- Step 3: the same words again: an automatic version starts its 90 days anew.
  if same_words.reason = 'autosave' then
    update public.chapter_revisions set created_at = now() where chapter_revisions.id = same_words.id;
  end if;
  return false;
end;
$$;
comment on function public.keep_chapter_words(uuid, uuid, text, text, jsonb) is
  'Internal: puts a chapter''s words and boxes in History once; true when a new version was added (S1-E3-16, S1-E3-18).';
revoke all on function public.keep_chapter_words(uuid, uuid, text, text, jsonb) from public, anon, authenticated;

/**
 * keep_chapter_autosave(): as in S1-E3-16, now with the boxes the draft held with those words.
 */
create or replace function public.keep_chapter_autosave() returns trigger
    language plpgsql security definer
    set search_path to ''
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
  -- Step 5: keep the words and the boxes as they stood until now, once. The editor saves the
  -- words first and the boxes right after, so `old` still holds the boxes of the old words.
  perform public.keep_chapter_words(new.id, new.user_id, old.draft_title, old.draft_body,
    public.boxes_of_layout(old.draft_layout_fields, old.layout));
  return new;
end;
$$;

/**
 * keep_unpicked_chapter_version(chapter_code, unpicked_title, unpicked_body, unpicked_fields): as
 * in S1-E3-16, now with this device's boxes in a recipe or a guide. The boxes pass the rules of a
 * save. A caller that sends only the title and the words still works; that version has no boxes.
 * Returns {status: kept | already_kept | nothing_to_keep | not_active | not_found}.
 * Errors: insufficient_privilege for a visitor, check_violation for words or boxes a save would
 * refuse, 54000 over the hourly limit.
 * Who calls it: keepUnpickedVersion() in src/features/writing/api/chapterHistory.ts, and the apps.
 */
create function public.keep_unpicked_chapter_version(chapter_code text, unpicked_title text default null, unpicked_body text default null,
  unpicked_fields jsonb default null) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  keeps_saved_draft boolean := unpicked_title is null and unpicked_body is null
    and unpicked_fields is null;
  kept_title text;
  kept_body text;
  kept_fields jsonb;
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
    kept_fields := public.boxes_of_layout(chapter.draft_layout_fields, chapter.layout);
  else
    kept_title := public.normalise_romanian_letters(
      regexp_replace(btrim(coalesce(unpicked_title, '')), '\s+', ' ', 'g'));
    if char_length(kept_title) > 200 then
      raise exception 'A chapter title can have at most 200 characters (TITLES-1).' using errcode = 'check_violation';
    end if;
    kept_body := public.check_chapter_text(coalesce(unpicked_body, ''));
    perform public.check_chapter_pictures(kept_body, caller_id);
    perform public.check_chapter_embeds(kept_body, caller_id);
    -- The boxes only of a recipe or a guide: a written chapter has none (S1-E3-18).
    if unpicked_fields is not null and chapter.layout in ('recipe', 'how_to') then
      kept_fields := public.checked_layout_fields(chapter.layout, unpicked_fields, caller_id);
    end if;
  end if;
  -- Step 4: nothing to keep, or the draft already says the same.
  if btrim(coalesce(kept_title, '')) = '' and btrim(coalesce(kept_body, '')) = '' then
    return jsonb_build_object('status', 'nothing_to_keep');
  end if;
  if not keeps_saved_draft and kept_title = chapter.draft_title and kept_body = chapter.draft_body
    and kept_fields is not distinct from public.boxes_of_layout(chapter.draft_layout_fields, chapter.layout) then
    return jsonb_build_object('status', 'already_kept');
  end if;
  -- Step 5: the hourly limit, so nobody can fill History with it (S1-E10-12).
  perform public.take_rate_limit('chapter_pick');
  -- Step 6: into History, once.
  if public.keep_chapter_words(chapter.id, caller_id, kept_title, kept_body, kept_fields) then
    return jsonb_build_object('status', 'kept');
  end if;
  return jsonb_build_object('status', 'already_kept');
end;
$$;
comment on function public.keep_unpicked_chapter_version(text, text, text, jsonb) is
  'Before a writer''s pick between two versions is applied, puts the other one in History, boxes included: the saved draft, or this device''s text when it is sent: {status: kept | already_kept | nothing_to_keep | not_active | not_found} (S1-E3-16, S1-E3-18).';
revoke all on function public.keep_unpicked_chapter_version(text, text, text, jsonb) from public, anon;
grant execute on function public.keep_unpicked_chapter_version(text, text, text, jsonb) to authenticated;

/**
 * chapter_publish_now(chapter): as in CALM-6, and the published version keeps its boxes.
 */
create or replace function public.chapter_publish_now(chapter public.chapters) returns void
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  published_time timestamptz := now();
begin
  update public.chapters set
    status = 'published',
    published_title = chapter.draft_title,
    published_body = chapter.draft_body,
    published_word_count = chapter.word_count,
    first_published_at = coalesce(chapter.first_published_at, published_time),
    last_published_at = published_time,
    scheduled_for = null,
    unpublished_at = null
  where chapters.id = chapter.id;
  update public.stories set
    first_published_at = coalesce(stories.first_published_at, published_time),
    last_chapter_published_at = published_time
  where stories.id = chapter.story_id;
  -- CALM-6: the marked last chapter is out, so the story is Completed. The mark is read from the
  -- table, because publish_chapter() may have set it after reading `chapter`.
  if exists (select 1 from public.chapters where chapters.id = chapter.id and chapters.is_last) then
    update public.stories set completion_status = 'completed' where stories.id = chapter.story_id;
  end if;
  insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields)
  values (chapter.id, chapter.user_id, chapter.user_id, 'published', chapter.draft_title, chapter.draft_body,
    public.boxes_of_layout(chapter.draft_layout_fields, chapter.layout));
  -- Board D06: the job says whether followers are told.
  insert into public.jobs (kind, payload) values ('chapter_published',
    jsonb_build_object('chapter_id', chapter.id, 'story_id', chapter.story_id,
      'tell_followers', (select chapters.tell_followers from public.chapters where chapters.id = chapter.id)));
end;
$$;

/**
 * update_published_chapter(chapter_code): as in S1-E3-03, and the updated version keeps its boxes.
 */
create or replace function public.update_published_chapter(chapter_code text) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  chapter public.chapters := public.my_live_chapter(chapter_code);
  refusal text := public.chapter_gate_outcome(chapter);
begin
  if refusal is not null then
    return jsonb_build_object('outcome', refusal);
  end if;
  if chapter.status <> 'published' then
    return jsonb_build_object('outcome', 'wrong_state');
  end if;
  if btrim(chapter.draft_body) = '' then
    return jsonb_build_object('outcome', 'empty');
  end if;
  update public.chapters set
    published_title = chapter.draft_title,
    published_body = chapter.draft_body,
    published_word_count = chapter.word_count,
    edited_at = now()
  where chapters.id = chapter.id;
  insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields)
  values (chapter.id, chapter.user_id, chapter.user_id, 'edited', chapter.draft_title, chapter.draft_body,
    public.boxes_of_layout(chapter.draft_layout_fields, chapter.layout));
  return jsonb_build_object('outcome', 'ok', 'edited_at', now());
end;
$$;

/**
 * save_chapter_layout_fields(chapter_code, fields, expected_version): as in S1-E3-14. Its rules
 * moved to checked_layout_fields(), which a kept version uses too.
 */
create or replace function public.save_chapter_layout_fields(chapter_code text, fields jsonb, expected_version integer) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  clean_fields jsonb;
  saved_time timestamptz := now();
begin
  -- Step 1: a signed-in writer who may write.
  if caller_id is null then
    raise exception 'Sign in to save a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if not public.is_active_member() then
    return jsonb_build_object('status', 'not_active');
  end if;
  -- Step 2: their own live chapter, locked, in one of the two layouts.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null
  for update;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  if chapter.layout not in ('recipe', 'how_to') then
    return jsonb_build_object('status', 'wrong_layout');
  end if;
  -- Step 3: another device saved first: tell the editor, change nothing.
  if chapter.draft_version <> expected_version then
    return jsonb_build_object('status', 'conflict', 'version', chapter.draft_version, 'saved_at', chapter.draft_saved_at);
  end if;
  -- Step 4: the rules, then save and move the version on.
  clean_fields := public.checked_layout_fields(chapter.layout, fields, caller_id);
  update public.chapters set
    draft_layout_fields = clean_fields,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1, 'saved_at', saved_time,
    'missing', to_jsonb(public.layout_fields_missing(chapter.layout, clean_fields)));
end;
$$;

-- 4. The restore -----------------------------------------------------------------------------

/**
 * restore_chapter_version(version_id, expected_version): as in NEWLOOK-7b, and in a recipe or a
 * guide the boxes come back with the words.
 * Returns {status: saved, version, saved_at, word_count, body, layout_fields} | conflict |
 * not_active | not_found | no_boxes (a recipe's or a guide's version without boxes for its
 * layout: nothing changed).
 * Errors: insufficient_privilege for a visitor.
 * Who calls it: restoreChapterVersion() in src/features/writing/api/chapterHistory.ts.
 */
create or replace function public.restore_chapter_version(version_id uuid, expected_version integer) returns jsonb
    language plpgsql security definer
    set search_path to ''
    as $$
declare
  caller_id uuid := (select auth.uid());
  chosen public.chapter_revisions;
  chapter public.chapters;
  saved_time timestamptz := now();
  restored_body text;
  restored_fields jsonb;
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
  -- Step 4: a recipe or a guide is its boxes, and the next save writes its words from them. A
  -- version without boxes for this layout would be lost again at once, so nothing changes.
  if chapter.layout in ('recipe', 'how_to')
    and public.boxes_of_layout(chosen.layout_fields, chapter.layout) is null then
    return jsonb_build_object('status', 'no_boxes');
  end if;
  -- Step 5: a photo deleted since then leaves its place empty; everything else comes back.
  restored_body := public.body_without_lost_pictures(chosen.body, caller_id);
  restored_fields := case when chapter.layout in ('recipe', 'how_to')
    then public.boxes_without_lost_pictures(chosen.layout_fields, caller_id) else chapter.draft_layout_fields end;
  -- Step 6: "Now stays as a version, so nothing is lost" (board D20), boxes included.
  insert into public.chapter_revisions (chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields)
  values (chapter.id, chapter.user_id, caller_id, 'autosave', chapter.draft_title, chapter.draft_body,
    public.boxes_of_layout(chapter.draft_layout_fields, chapter.layout));
  -- Step 7: the draft takes the chosen words and boxes; the published text stays as it is.
  update public.chapters set
    draft_title = chosen.title,
    draft_body = restored_body,
    draft_layout_fields = restored_fields,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time,
    word_count = public.count_words(restored_body)
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1,
    'saved_at', saved_time, 'word_count', public.count_words(restored_body),
    -- What the screen shows now, which can differ from the version by a deleted photo.
    'body', restored_body,
    'layout_fields', case when chapter.layout in ('recipe', 'how_to') then restored_fields end);
end;
$$;
comment on function public.restore_chapter_version(uuid, integer) is
  'History (board D20): puts one of the caller''s own versions back in the draft, a recipe''s or guide''s boxes included, after keeping the draft as a version: {status: saved, version, saved_at, word_count, body, layout_fields} | conflict | not_active | not_found | no_boxes (NEWLOOK-7b, S1-E3-18).';
