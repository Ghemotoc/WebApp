-- S1-E3-31: import a manuscript. One function saves one imported chapter as a draft.
--
-- What it does:
-- 1. import_chapter() adds a chapter to the writer's own story with its title and text already in
--    it. The browser makes the chapter's ID, so sending the same chapter twice (after a lost
--    answer) never makes a second one.
-- 2. count_writing_day() no longer counts the words an import brings in: they were written before
--    today, so they must not fill the writing month or the streak. Later edits count as usual.
-- Who calls it: the import page (src/features/manuscript-import/api/importChapter.ts), once for each
-- chapter the writer keeps. No new table and no new policy.
-- Tests: supabase/tests/database/730-import-chapter.test.sql.

-- The trigger behind the writing month, with one more step (2) for imported chapters.
create or replace function public.count_writing_day()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  words_before integer := 0;
  difference integer;
  today date := public.romania_today();
begin
  -- Step 1: only the writer's own saves count, never a staff change or a background job.
  if (select auth.uid()) is distinct from new.user_id then
    return new;
  end if;
  -- Step 2: an imported chapter was written before today, so its first words don't count
  -- (S1-E3-31). Only import_chapter() names a chapter here, and only for its own insert.
  if tg_op = 'INSERT' and coalesce(current_setting('app.imported_chapter', true), '') = new.id::text then
    return new;
  end if;
  -- Step 3: how many words this save added or took away.
  if tg_op = 'UPDATE' then
    words_before := coalesce(old.word_count, 0);
  end if;
  difference := coalesce(new.word_count, 0) - words_before;
  if difference = 0 then
    return new;
  end if;
  -- Step 4: words taken away come off today's total, never below zero and never as a new row.
  if difference < 0 then
    update public.writing_days set words = greatest(0, words + difference)
    where user_id = new.user_id and day = today;
    return new;
  end if;
  -- Step 5: new words go on today's row, made on the day's first save.
  insert into public.writing_days (user_id, day, words) values (new.user_id, today, difference)
  on conflict on constraint writing_days_one_per_day
  -- Capped far above anything a person writes, so a huge paste can never make the save fail.
  do update set words = least(2000000000::bigint, public.writing_days.words::bigint + excluded.words)::integer;
  -- Step 6: drop the writer's days older than 400 (docs/retention.md); the unique index finds them.
  delete from public.writing_days
  where user_id = new.user_id and day < today - 400;
  return new;
end;
$$;

-- Saves one imported chapter as a draft, after the story's last chapter.
-- Inputs: the story's address, the chapter's ID made in the browser, its title and its Markdown.
-- Returns {outcome: ok, code} | not_active | not_found | is_translation | refused.
--   refused = the ID belongs to another chapter; nothing more is said about that chapter.
-- Raises: insufficient_privilege for a visitor; check_violation for a title or text that breaks a
--   rule (the same checks as the editor's save).
-- Security definer because writers have no insert right on chapters; the writer always comes from
-- auth.uid(), never from an input.
create function public.import_chapter(story_slug text, new_chapter_id uuid, title text, body text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
  existing public.chapters;
  clean_title text := public.normalise_romanian_letters(regexp_replace(btrim(coalesce(title, '')), '\s+', ' ', 'g'));
  clean_body text;
  new_code text;
  new_position integer;
begin
  -- Step 1: a signed-in writer who may write, and their own live story (the account gate).
  if caller_id is null then
    raise exception 'Sign in to import a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if new_chapter_id is null then
    raise exception 'An imported chapter needs an ID.' using errcode = 'check_violation';
  end if;
  if not public.is_active_member() then
    return jsonb_build_object('outcome', 'not_active');
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: lock the story, so two calls at once can't take the same place in the list. A
  -- translation's chapters follow its first edition, so nothing is imported there.
  perform 1 from public.stories where stories.id = target_story_id for update;
  if exists (select 1 from public.stories
      where stories.id = target_story_id and stories.edition_of_story_id is not null) then
    return jsonb_build_object('outcome', 'is_translation');
  end if;
  -- Step 3: a second try of the same chapter gets the first one's address back; any other
  -- chapter with this ID is refused with the same plain word.
  select * into existing from public.chapters where chapters.id = new_chapter_id;
  if found then
    if existing.user_id = caller_id and existing.story_id = target_story_id then
      return jsonb_build_object('outcome', 'ok', 'code', existing.code);
    end if;
    return jsonb_build_object('outcome', 'refused');
  end if;
  -- Step 4: the same rules as save_chapter_draft(): length, no HTML, safe links, pictures, cards.
  if char_length(clean_title) > 200 then
    raise exception 'A chapter title can have at most 200 characters (TITLES-1).' using errcode = 'check_violation';
  end if;
  clean_body := public.check_chapter_text(coalesce(body, ''));
  perform public.check_chapter_pictures(clean_body, caller_id);
  perform public.check_chapter_embeds(clean_body, caller_id);
  -- Step 5: one insert, text included, as a draft after the last live chapter. The setting tells
  -- count_writing_day() which insert is an import, and is emptied straight after.
  select coalesce(max(chapters.position), 0) + 1 into new_position
  from public.chapters where chapters.story_id = target_story_id and chapters.deleted_at is null;
  new_code := public.chapter_code();
  perform set_config('app.imported_chapter', new_chapter_id::text, true);
  insert into public.chapters
    (id, story_id, user_id, code, position, draft_title, draft_body, draft_saved_at, word_count)
  values
    (new_chapter_id, target_story_id, caller_id, new_code, new_position, clean_title, clean_body,
     now(), public.count_words(clean_body));
  perform set_config('app.imported_chapter', '', true);
  return jsonb_build_object('outcome', 'ok', 'code', new_code);
end;
$$;

comment on function public.import_chapter(text, uuid, text, text) is
  'Saves one imported chapter as a draft in the caller''s own story; the same ID twice makes one chapter: {outcome: ok, code} | not_active | not_found | is_translation | refused (S1-E3-31).';

-- Signed-in members only; the function itself checks who may write.
revoke all on function public.import_chapter(text, uuid, text, text) from public, anon;
grant execute on function public.import_chapter(text, uuid, text, text) to authenticated;
