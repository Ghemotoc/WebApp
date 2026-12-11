-- SEARCH-2-QA: the epic check's fixes for two of the doc's eight safety rules (doc "Search: smart
-- search with typo fixes and meaning", Summary, "Safety and privacy rules"; approved by Robert on
-- 10 Dec 2026, 10:16 UTC).
--
-- What the epic check found:
-- - Rule 3 ("the suggestion word list holds only published stories that staff have not hidden or
--   removed"): story_search_words took the words of every story, drafts and hidden ones included.
--   A suggestion still only showed when it found a story the reader may see, but the list itself
--   broke the rule.
-- - Rule 5 ("only published text is sent to the embedding model; a deleted or removed story loses
--   its stored meaning vector at once"): the meaning worker claimed drafts' titles and blurbs too,
--   and a removed story kept its vector until the next worker run.
--
-- The fix: one test, story_feeds_search(), says whether a story's words may feed search (not
-- deleted, public, not shared with a class only, not hidden or removed by staff, and a chapter
-- readers may open). refresh_story_search_words() keeps the word list and the meaning vector in
-- step with it, and triggers on chapters, stories and moderated_items call it whenever the answer
-- can change. The meaning worker claims only stories that pass it.
--
-- Who calls it: the triggers below and refresh_story_search_document(). What it calls next:
-- story_search_words (whose triggers keep search_words' counts) and story_search_documents.

/* ---------- 1. Which stories feed search ---------- */

/**
 * story_feeds_search: whether a story's words may feed "Did you mean" and its text may go to the
 * meaning model.
 * Inputs: target_story_id. Returns: true for a story that is not deleted, is public, is not shared
 *   with one class only, is not hidden or removed by staff and has a chapter readers may open.
 * Errors: none. Where it fits: refresh_story_search_words() and meaning_worker_claim().
 * Why not listed_stories(): that answers for one reader (age, blocks, country); the word list and
 * the vectors are shared by every reader, so they take only what any reader could find. Ratings,
 * blocks and countries are still checked for each reader by listed_stories() (rule 1).
 */
create or replace function public.story_feeds_search(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.stories
    where stories.id = target_story_id
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
      and not public.is_moderated_away('story', stories.id)
      and public.story_has_readable_chapter(stories.id));
$$;

comment on function public.story_feeds_search(uuid) is
  'Internal: true while a story is published, public and not hidden or removed by staff, so its words may feed search (SEARCH-2-QA, safety rules 3 and 5).';
revoke all on function public.story_feeds_search(uuid) from public;

/* ---------- 2. Words and vector in step with it ---------- */

/**
 * refresh_story_search_words: puts one story's words in the "Did you mean" list, or takes them out,
 * and drops its meaning vector when it stops feeding search.
 * Inputs: target_story_id. Returns: nothing. Errors: none.
 * Where it fits: refresh_story_search_document() and the triggers below.
 */
create or replace function public.refresh_story_search_words(target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_words text[];
begin
  -- Step 1: a story that doesn't feed search has no words in the list and no vector (rules 3
  --   and 5). Stale, so a vector is made again if it comes back.
  if not public.story_feeds_search(target_story_id) then
    delete from public.story_search_words where story_search_words.story_id = target_story_id;
    update public.story_search_documents
    set meaning = null, meaning_stale = true
    where story_search_documents.story_id = target_story_id
      and (story_search_documents.meaning is not null or not story_search_documents.meaning_stale);
    return;
  end if;
  -- Step 2: its words from the search text already kept: old ones out, new ones in (the triggers
  --   on story_search_words keep the counts).
  new_words := public.search_words_of(
    (select documents.search_text from public.story_search_documents as documents
     where documents.story_id = target_story_id));
  delete from public.story_search_words
  where story_search_words.story_id = target_story_id
    and not (story_search_words.word = any (coalesce(new_words, '{}')));
  insert into public.story_search_words (story_id, word)
  select target_story_id, wanted.word
  from unnest(coalesce(new_words, '{}')) as wanted(word)
  on conflict (story_id, word) do nothing;
  -- Step 3: a story that feeds search again (published, restored) gets a vector made.
  update public.story_search_documents
  set meaning_stale = true
  where story_search_documents.story_id = target_story_id
    and story_search_documents.meaning is null and not story_search_documents.meaning_stale;
end;
$$;

comment on function public.refresh_story_search_words(uuid) is
  'Internal: keeps one story''s "Did you mean" words and meaning vector in step with story_feeds_search() (SEARCH-2-QA).';
revoke all on function public.refresh_story_search_words(uuid) from public;

/**
 * refresh_story_search_document: rebuilds one story's search row (QA-2a) with its language's word
 *   forms (SEARCH-2b); its words now go through refresh_story_search_words() (SEARCH-2-QA).
 * Inputs: target_story_id. Returns: nothing. Errors: none.
 * Where it fits: every trigger that changes what a story is found by.
 */
create or replace function public.refresh_story_search_document(target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  folded text;
begin
  -- Step 1: the same text search has always used (story_search_text(), S1-E5-04).
  folded := coalesce(public.story_search_text(target_story_id), '');
  -- Step 2: keep it with its word index: Romanian, English, plain and its own language.
  insert into public.story_search_documents (story_id, search_text, document)
  select stories.id, folded, public.story_search_vector(folded, stories.language_code)
  from public.stories where stories.id = target_story_id
  on conflict (story_id) do update
    set search_text = excluded.search_text, document = excluded.document, updated_at = now();
  -- Step 3 (SEARCH-2a, SEARCH-2-QA): its words for "Did you mean", only while it feeds search.
  perform public.refresh_story_search_words(target_story_id);
end;
$$;

comment on function public.refresh_story_search_document(uuid) is
  'Rebuilds one story''s search row from story_search_text() (QA-2a), with its words (SEARCH-2a, only while story_feeds_search(), SEARCH-2-QA) and its language''s word forms (SEARCH-2b).';

/* ---------- 3. When the answer can change ---------- */

/**
 * story_search_words_from_chapter: a chapter published, unpublished, deleted or moved changes
 *   whether its story feeds search.
 * Inputs: the chapter row (trigger). Returns: the row. Errors: none.
 */
create or replace function public.story_search_words_from_chapter()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op in ('INSERT', 'UPDATE') then
    perform public.refresh_story_search_words(new.story_id);
  end if;
  if tg_op = 'DELETE' or (tg_op = 'UPDATE' and old.story_id is distinct from new.story_id) then
    perform public.refresh_story_search_words(old.story_id);
  end if;
  return null;
end;
$$;

comment on function public.story_search_words_from_chapter() is
  'Internal: refreshes a story''s search words when a chapter''s state changes (SEARCH-2-QA).';
revoke all on function public.story_search_words_from_chapter() from public;

create trigger story_search_words_on_chapter_change
  after insert or delete or update of status, deleted_at, story_id, translation_of_chapter_id
  on public.chapters
  for each row execute function public.story_search_words_from_chapter();

/**
 * story_search_words_from_story_state: a story deleted, made private or shared with a class only
 *   stops feeding search; undoing it feeds search again.
 * Inputs: the story row (trigger). Returns: the row. Errors: none.
 */
create or replace function public.story_search_words_from_story_state()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refresh_story_search_words(new.id);
  return null;
end;
$$;

comment on function public.story_search_words_from_story_state() is
  'Internal: refreshes a story''s search words when it is deleted, made private or shared with a class only (SEARCH-2-QA).';
revoke all on function public.story_search_words_from_story_state() from public;

create trigger story_search_words_on_story_state_change
  after update of deleted_at, visibility, class_only on public.stories
  for each row
  when (old.deleted_at is distinct from new.deleted_at
        or old.visibility is distinct from new.visibility
        or old.class_only is distinct from new.class_only)
  execute function public.story_search_words_from_story_state();

/**
 * story_search_words_from_moderation: staff hiding, removing or restoring a story or a chapter
 *   changes whether the story feeds search, at once (rules 3 and 5).
 * Inputs: the moderated_items row (trigger). Returns: the row. Errors: none.
 */
create or replace function public.story_search_words_from_moderation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed public.moderated_items;
  affected_story_id uuid;
begin
  -- Step 1: the row that changed (the old one when it was deleted).
  if tg_op = 'DELETE' then
    changed := old;
  else
    changed := new;
  end if;
  -- Step 2: the story it belongs to; other kinds of item don't touch search.
  if changed.item_type = 'story' then
    affected_story_id := changed.item_id;
  elsif changed.item_type = 'chapter' then
    select chapters.story_id into affected_story_id
    from public.chapters where chapters.id = changed.item_id;
  end if;
  if affected_story_id is not null then
    perform public.refresh_story_search_words(affected_story_id);
  end if;
  return null;
end;
$$;

comment on function public.story_search_words_from_moderation() is
  'Internal: refreshes a story''s search words when staff hide, remove or restore it or one of its chapters (SEARCH-2-QA).';
revoke all on function public.story_search_words_from_moderation() from public;

create trigger story_search_words_on_moderation
  after insert or delete or update of restored_at, state on public.moderated_items
  for each row execute function public.story_search_words_from_moderation();

/* ---------- 4. The meaning worker claims only stories that feed search ---------- */

/**
 * meaning_worker_claim: the stories whose meaning vectors are due, with the words to turn into
 * vectors. First it drops the vectors of stories that no longer feed search, so they are never
 * found by meaning again; then it claims only stories that do (rule 5: only published text goes to
 * the model; SEARCH-2-QA).
 * Inputs: worker_key (the Vault secret meaning_worker_key); batch_size (1 to 50, default 20).
 * Returns: [{ "story_id", "text", "version" }, …], oldest change first; version is a fingerprint
 * of the text, so a vector made from words that changed meanwhile isn't saved.
 * Errors: insufficient_privilege for a wrong key. Where it fits: the /api/embed-stories Pages
 * Function, every 10 minutes while semantic_search is on.
 */
create or replace function public.meaning_worker_claim(worker_key text, batch_size integer default 20)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  due jsonb;
begin
  -- Step 1: only the worker, with the shared key.
  if not public.meaning_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a story gone, unpublished or removed by moderators has no vector (the triggers drop
  --   it at once; this catches anything older).
  update public.story_search_documents as documents
  set meaning = null, meaning_stale = true
  where documents.meaning is not null
    and not public.story_feeds_search(documents.story_id);
  -- Step 3: the stale rows of stories that feed search, oldest change first, with their words.
  select coalesce(jsonb_agg(jsonb_build_object(
           'story_id', due_rows.story_id, 'text', due_rows.words, 'version', md5(due_rows.words))
           order by due_rows.updated_at), '[]'::jsonb)
    into due
  from (
    select documents.story_id, documents.updated_at,
           public.story_meaning_text(documents.story_id) as words
    from public.story_search_documents as documents
    where documents.meaning_stale
      and public.story_feeds_search(documents.story_id)
      and coalesce(btrim(public.story_meaning_text(documents.story_id)), '') <> ''
    order by documents.updated_at
    limit least(greatest(coalesce(batch_size, 20), 1), 50)
  ) as due_rows;
  return due;
end;
$$;

comment on function public.meaning_worker_claim(text, integer) is
  'The stories whose meaning vectors are due, with their words, for the meaning worker only; only stories that feed search (SEARCH-2d, SEARCH-2-QA).';
revoke all on function public.meaning_worker_claim(text, integer) from public;
grant execute on function public.meaning_worker_claim(text, integer) to anon, authenticated;

/* ---------- 5. Every story now ---------- */

-- Takes the words and vectors of stories that don't feed search out of the list today.
select public.refresh_story_search_words(documents.story_id)
from public.story_search_documents as documents;
