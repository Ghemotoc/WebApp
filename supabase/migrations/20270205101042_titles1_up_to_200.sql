/**
 * TITLES-1: story and chapter titles may be up to 200 characters, spaces included (Robert,
 * 11 Dec 2026, 11:15 UTC, through the DESIGN thread: the Kindle Direct Publishing limit, so a
 * writer who publishes a book later keeps the same title). It was 120 since S1-E3-01/S1-E3-02a.
 *
 * What it changes:
 * - stories_title_length: 1 to 200 characters (a story, a series book and every language edition
 *   are rows of public.stories, so one rule covers them all).
 * - chapters_draft_title_length: up to 200 (the published title is copied from the draft one, so it
 *   never holds more).
 * - check_story_basics(), rename_chapter() and save_chapter_draft() refuse a longer title with the
 *   new number. Their bodies are otherwise unchanged.
 * The screens stop the field at 200 and only then say "Titles can be up to 200 characters." (no
 * counter, Robert); src/schemas/story.ts and chapter.ts carry the same number for zod.
 *
 * Who calls it: the migration runner. Tests: supabase/tests/database/111, 114 and 503.
 */

/* ---------- 1. The table rules ---------- */

alter table public.stories drop constraint stories_title_length;
alter table public.stories add constraint stories_title_length
  check (char_length(btrim(title)) between 1 and 200);
comment on constraint stories_title_length on public.stories is
  'A title has 1 to 200 characters, spaces included: the Kindle Direct Publishing limit (TITLES-1; Robert, 11 Dec 2026).';

alter table public.chapters drop constraint chapters_draft_title_length;
alter table public.chapters add constraint chapters_draft_title_length
  check (char_length(draft_title) <= 200);
comment on constraint chapters_draft_title_length on public.chapters is
  'A chapter title has up to 200 characters, spaces included (TITLES-1; Robert, 11 Dec 2026).';

/* ---------- 2. The functions that refuse a long title ---------- */

/**
 * check_story_basics: the title, blurb, language and category rules for a new or changed story.
 * Inputs: the cleaned title and blurb, the language code and the category slug.
 * Returns: the category's ID. Errors: check_violation for a title outside 1 to 200 characters
 * (TITLES-1), a blurb over 500, an unknown language or category. Internal: create_story() and
 * the story settings and edition functions call it.
 */
create or replace function public.check_story_basics(clean_title text, clean_blurb text, language_code text, category_slug text)
returns uuid
language plpgsql
stable
set search_path = ''
as $$
declare
  chosen_category_id uuid;
begin
  -- Step 1: the title and the blurb fit their limits (S1-E3-01; titles up to 200, TITLES-1).
  if char_length(clean_title) not between 1 and 200 then
    raise exception 'A title needs 1 to 200 characters (TITLES-1).' using errcode = 'check_violation';
  end if;
  if char_length(clean_blurb) > 500 then
    raise exception 'A blurb can have at most 500 characters (S1-E3-01).' using errcode = 'check_violation';
  end if;
  -- Step 2: any language of the world (Robert, 26 Nov 2026), no longer only an open one.
  if not public.is_story_language_code(language_code) then
    raise exception 'A story''s language must be a language code such as "ro" (S1-E3-01).'
      using errcode = 'check_violation';
  end if;
  -- Step 3: a category the platform has.
  select categories.id into chosen_category_id from public.categories where categories.slug = category_slug;
  if chosen_category_id is null then
    raise exception 'Unknown category "%" (S1-E3-01).', coalesce(category_slug, 'none') using errcode = 'check_violation';
  end if;
  return chosen_category_id;
end;
$$;

/**
 * rename_chapter: renames the caller's own chapter; readers see a published chapter's new title.
 * Inputs: the chapter's code and the new title. Returns: { outcome: ok } or the gate's refusal.
 * Errors: check_violation for a title over 200 characters (TITLES-1). Called by the Chapters page.
 */
create or replace function public.rename_chapter(chapter_code text, title text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  chapter public.chapters := public.my_live_chapter(chapter_code);
  refusal text := public.chapter_gate_outcome(chapter);
  clean_title text := public.normalise_romanian_letters(regexp_replace(btrim(coalesce(title, '')), '\s+', ' ', 'g'));
begin
  if refusal is not null then
    return jsonb_build_object('outcome', refusal);
  end if;
  -- A title of up to 200 characters, spaces included (TITLES-1; Robert, 11 Dec 2026).
  if char_length(clean_title) > 200 then
    raise exception 'A chapter title can have at most 200 characters (TITLES-1).' using errcode = 'check_violation';
  end if;
  update public.chapters set
    draft_title = clean_title,
    draft_version = chapter.draft_version + 1,
    published_title = case when chapter.status = 'published' then clean_title else chapter.published_title end
  where chapters.id = chapter.id;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

/**
 * save_chapter_draft: the editor's autosave.
 * Inputs: the chapter's code, the title, the body and the version the editor last saw.
 * Returns: { status: saved, version, saved_at, word_count } | conflict | not_active | not_found.
 * Errors: check_violation for a title over 200 characters (TITLES-1) or a body that breaks the
 * text rules. Called by the chapter editor (S1-E3-02a).
 */
create or replace function public.save_chapter_draft(chapter_code text, title text, body text, expected_version integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  clean_title text := public.normalise_romanian_letters(regexp_replace(btrim(coalesce(title, '')), '\s+', ' ', 'g'));
  clean_body text;
  saved_time timestamptz := now();
begin
  -- Step 1: a signed-in writer who may write.
  if caller_id is null then
    raise exception 'Sign in to save a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if not public.is_active_member() then
    return jsonb_build_object('status', 'not_active');
  end if;
  -- Step 2: their own live chapter, locked for this save so two devices can't interleave.
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null
  for update;
  if not found then
    return jsonb_build_object('status', 'not_found');
  end if;
  -- Step 3: a stale version means another device saved first: tell the editor, change nothing.
  if chapter.draft_version <> expected_version then
    return jsonb_build_object('status', 'conflict', 'version', chapter.draft_version, 'saved_at', chapter.draft_saved_at);
  end if;
  -- Step 4: the rules (rule 8): length (titles up to 200, TITLES-1), no HTML, safe links, ş/ţ
  -- corrected; then pictures and cards.
  if char_length(clean_title) > 200 then
    raise exception 'A chapter title can have at most 200 characters (TITLES-1).' using errcode = 'check_violation';
  end if;
  clean_body := public.check_chapter_text(body);
  perform public.check_chapter_pictures(clean_body, caller_id);
  perform public.check_chapter_embeds(clean_body, caller_id);
  -- Step 5: save and move the version on.
  update public.chapters set
    draft_title = clean_title,
    draft_body = clean_body,
    draft_version = chapter.draft_version + 1,
    draft_saved_at = saved_time,
    word_count = public.count_words(clean_body)
  where chapters.id = chapter.id;
  return jsonb_build_object('status', 'saved', 'version', chapter.draft_version + 1,
    'saved_at', saved_time, 'word_count', public.count_words(clean_body));
end;
$$;
