-- CHAPTER-KINDS: prologues, epilogues and the other parts of a book that aren't numbered chapters
-- (Robert, 30 Nov 2026, 20:31 UTC: "I do want prologue and epilogue as specific chapter names or
-- categories of chapters"; 20:33 UTC: acknowledgements and references too; 20:34 UTC: "Add them
-- all and let people choose on the side what they want this to be").
--
-- 1. chapter_kinds(): the kinds, an open list: adding one is a line here and two locale keys.
--    Only "chapter" is numbered; the others are named (Prologue, Epilogue, …).
-- 2. chapters.kind: every chapter's kind, "chapter" unless the writer or the classics loader says
--    otherwise. A translation reads its kind from the original's chapter.
-- 3. chapter_kind_number_through() and story_last_kind_number(): the numbers readers see, counted
--    among chapters only, so chapter one stays chapter one after a prologue.
-- 4. set_chapter_kind(): the writer picks the kind in the editor.
-- 5. get_chapter(), the story page's lists, the translation list, the editor's numbers, the next
--    scheduled chapter and the classics loader carry the kind and the number among chapters only.
--    Each keeps "number", the place among everything readers can open, for the arrows and for
--    the screens that haven't switched to the kind yet.
-- Who calls them: the reader, the story page, the editor and staff classics (src/features/).

/**
 * chapter_kinds: every kind a chapter can be, "chapter" first (the only numbered one).
 * Inputs: none. Returns: the kinds as a text array. Errors: none.
 * Where it fits: the chapters_kind_known check, set_chapter_kind() and admin_set_classic_chapters();
 * mirrors src/lib/chapter-kinds.ts (chapter-kinds.test.ts fails when they differ).
 */
create or replace function public.chapter_kinds()
returns text[]
language sql
immutable
set search_path = ''
as $$
  -- chapter-kinds:start
  select array[
    'chapter', 'prologue', 'epilogue', 'foreword', 'preface', 'introduction', 'afterword',
    'authors_note', 'appendix', 'notes', 'glossary', 'acknowledgements', 'references',
    'part', 'interlude'
  ]::text[];
  -- chapter-kinds:end
$$;

comment on function public.chapter_kinds() is
  'Internal: every kind a chapter can be; only chapter is numbered (CHAPTER-KINDS).';
revoke all on function public.chapter_kinds() from public, anon, authenticated;

-- Every existing chapter is a chapter, so nothing readers see changes until a kind is picked.
alter table public.chapters
  add column kind text not null default 'chapter'
  constraint chapters_kind_known check (kind = any (public.chapter_kinds()));

comment on column public.chapters.kind is
  'chapter (numbered) or a named part such as prologue or epilogue (CHAPTER-KINDS). A translation reads the original''s.';

/**
 * chapter_kind_number_through: the number readers see for a chapter at a place: how many chapters
 * of the kind "chapter" up to that place are out or scheduled (as chapter_number_through(), which
 * counts every kind).
 * Inputs: the story and the place. Returns: the count. Errors: none.
 * Where it fits: my_chapter_last_state(), next_chapter_json(), story_last_kind_number().
 */
create or replace function public.chapter_kind_number_through(target_story_id uuid, through_position integer)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
  from public.chapters
  where chapters.story_id = target_story_id
    and chapters.deleted_at is null
    and chapters.kind = 'chapter'
    and chapters.position <= through_position
    and (chapters.status = 'scheduled' or public.chapter_is_readable(chapters.id));
$$;

comment on function public.chapter_kind_number_through(uuid, integer) is
  'Internal: how many chapters of the kind chapter up to a place are out or scheduled, the number readers see (CHAPTER-KINDS).';
revoke all on function public.chapter_kind_number_through(uuid, integer) from public, anon, authenticated;

/**
 * story_last_kind_number: the "of N" of "Chapter 3 of 12": the chapters of the kind "chapter" up
 * to the one marked as the last (an epilogue may be the last, and still N counts chapters only).
 * Inputs: the story. Returns: the number, or null while no last chapter is marked. Errors: none.
 * Where it fits: get_chapter(); story_last_chapter_number() counts every kind.
 */
create or replace function public.story_last_kind_number(target_story_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select public.chapter_kind_number_through(marked.story_id, marked.position)
  from public.chapters as marked
  where marked.story_id = target_story_id
    and marked.is_last and marked.deleted_at is null
    and marked.status in ('published', 'scheduled');
$$;

comment on function public.story_last_kind_number(uuid) is
  'Internal: the number of chapters (kind chapter) up to the marked last one, for "of N" (CHAPTER-KINDS).';
revoke all on function public.story_last_kind_number(uuid) from public, anon, authenticated;

/**
 * set_chapter_kind: the writer picks what one of their own chapters is (Chapter, Prologue, …).
 * Inputs: the chapter's code and the kind. Returns: 'ok', 'unknown_kind' or 'not_found'.
 * Errors: insufficient_privilege when signed out.
 * Where it fits: the editor's Kind choice (src/features/writing/api/chapters.ts, setChapterKind).
 * A translation's kind is the original's, so a translation's own row is never changed here.
 */
create or replace function public.set_chapter_kind(chapter_code text, chapter_kind text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in writer, and one of the kinds.
  if caller_id is null then
    raise exception 'Sign in to change a chapter.' using errcode = 'insufficient_privilege';
  end if;
  if chapter_kind is null or not (chapter_kind = any (public.chapter_kinds())) then
    return 'unknown_kind';
  end if;
  -- Step 2: only their own live chapter of an original (a translation follows its original).
  update public.chapters set kind = chapter_kind, updated_at = now()
  where chapters.code = chapter_code
    and chapters.user_id = caller_id
    and chapters.deleted_at is null
    and chapters.translation_of_chapter_id is null;
  if not found then
    return 'not_found';
  end if;
  return 'ok';
end;
$$;

comment on function public.set_chapter_kind(text, text) is
  'Changes the caller''s own chapter''s kind: chapter, prologue, epilogue and the rest of chapter_kinds() (CHAPTER-KINDS).';
revoke all on function public.set_chapter_kind(text, text) from public, anon;
grant execute on function public.set_chapter_kind(text, text) to authenticated;

/**
 * get_chapter: a chapter as readers see it (S1-E4-01a and later bundles); CHAPTER-KINDS adds its kind,
 * its number among chapters only and the story's last chapter counted the same way.
 * Inputs: the story's slug and the chapter's code. Returns: the chapter as jsonb, or null.
 * Errors: none. Where it fits: the reader (src/features/reading/api/chapter.ts).
 */
create or replace function public.get_chapter(story_slug text, chapter_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  story public.stories;
  first_edition public.stories;
  chapter public.chapters;
  source_chapter public.chapters;
  source_ids uuid[];
  place integer;
  earlier_place integer;
  kind_number integer;
  story_json jsonb;
  editions_json jsonb;
  text_to_send text;
  teaser_words integer;
  app_only boolean;
  open_to_visitors boolean;
  awaits_adult_answer boolean;
begin
  -- Step 1: the story, if this caller may read it (age, blocks, deleted, moderated).
  select * into story from public.reader_visible_story(story_slug);
  if not found then
    return null;
  end if;
  select * into first_edition from public.stories
  where stories.id = coalesce(story.edition_of_story_id, story.id);

  -- Step 2: the chapter, published and not moderated away. `source_chapter` is the first
  -- edition's chapter it stands for (itself, in a story with one language).
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.story_id = story.id;
  if found and public.chapter_is_readable(chapter.id) then
    select * into source_chapter from public.chapters
    where chapters.id = coalesce(chapter.translation_of_chapter_id, chapter.id);
  elsif story.edition_of_story_id is not null then
    -- A chapter of the first edition asked for under this edition's address: the reader switched
    -- language or followed "next" onto a chapter that may not be translated yet.
    select * into source_chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = first_edition.id;
    if not found or not public.chapter_is_readable(source_chapter.id) then
      return null;
    end if;
    select * into chapter from public.chapters
    where chapters.story_id = story.id and chapters.translation_of_chapter_id = source_chapter.id
      and public.chapter_is_readable(chapters.id);
    if not found then
      chapter := null;
    end if;
  else
    return null;
  end if;

  -- Step 3: its place among the story's chapters readers can open, for "Chapter n of N" and the
  -- arrows. Every edition counts in the first edition's chapters, so the number stays the same
  -- when the reader changes language.
  select array_agg(others.id order by others.position) into source_ids
  from public.chapters as others
  where others.story_id = first_edition.id and public.chapter_is_readable(others.id);
  place := array_position(source_ids, source_chapter.id);
  -- CHAPTER-KINDS: the number readers see counts only the chapters of the kind "chapter", so a
  -- prologue before chapter one leaves chapter one as chapter one. The kind is the first edition's.
  kind_number := case when source_chapter.kind = 'chapter' then (
    select count(*)::integer
    from unnest(source_ids[1:place]) as earlier (source_id)
    join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
    where earlier_chapters.kind = 'chapter') end;

  story_json := jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'language_code', story.language_code,
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle,
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id));

  editions_json := public.story_editions_json(story, source_chapter.id);

  -- Step 4: this edition doesn't have the chapter yet (handoff, "A chapter that isn't translated").
  -- The answer names the original to read instead and the nearest earlier chapter this edition has.
  if chapter.id is null then
    select max(earlier.spot) into earlier_place
    from unnest(source_ids) with ordinality as earlier (source_id, spot)
    where earlier.spot < place and exists (
      select 1 from public.chapters as translations
      where translations.story_id = story.id and translations.translation_of_chapter_id = earlier.source_id
        and public.chapter_is_readable(translations.id));
    return jsonb_build_object(
      'missing_translation', true,
      'story', story_json,
      'number', place,
      -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
      -- "number" stays the place among everything readers can open, for the arrows.
      'kind', source_chapter.kind,
      'kind_number', kind_number,
      'last_kind_number', public.story_last_kind_number(first_edition.id),
      'total', array_length(source_ids, 1),
      'original', jsonb_build_object(
        'slug', first_edition.slug,
        'language_code', first_edition.language_code,
        'code', source_chapter.code,
        'title', source_chapter.published_title),
      -- "Ana Vlad has translated chapters 1 to 4": the unbroken run from chapter one, and the
      -- translator of a classic (a member's story is translated by its writer).
      'translated_through', coalesce((
        select min(gaps.spot) - 1
        from unnest(source_ids) with ordinality as gaps (source_id, spot)
        where not exists (
          select 1 from public.chapters as translations
          where translations.story_id = story.id and translations.translation_of_chapter_id = gaps.source_id
            and public.chapter_is_readable(translations.id))), 0),
      -- CALM-6: "of N" only while a last chapter is marked, counted in the first edition.
      'last_chapter_number', public.story_last_chapter_number(first_edition.id),
      'translator_name', (select works.translator_name from public.classic_works as works
        where works.story_id = story.id),
      'previous_number', earlier_place,
      'previous_code', case when earlier_place is not null then
        public.edition_chapter_code(story.id, first_edition.id, source_ids[earlier_place]) end,
      'editions', editions_json);
  end if;

  -- Step 5: the text. GAPS-15: none on the web while "In the app only" applies, except for the
  -- writer; otherwise all of it for a signed-in reader and the teaser for a signed-out visitor.
  app_only := public.story_app_only_applies(story.is_app_only)
    and story.user_id is distinct from caller_id;
  -- CALM-9m (Robert, 23 Nov 2026, 09:04 UTC): a visitor opens an 18+ story's page, but its text
  -- only once they have said in this browser that they are 18 or over.
  awaits_adult_answer := caller_id is null and story.rating = '18_plus'
    and not public.visitor_said_adult();
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  open_to_visitors := story.classic_author_id is not null;
  if app_only or awaits_adult_answer then
    text_to_send := '';
  elsif caller_id is not null or open_to_visitors then
    text_to_send := chapter.published_body;
  else
    select coalesce((settings.value #>> '{}')::integer, 600) into teaser_words
    from public.settings where settings.key = 'teaser_length';
    text_to_send := public.teaser_of(chapter.published_body, coalesce(teaser_words, 600));
  end if;

  -- Step 6: the answer, with the pictures and cards in the text that is sent.
  return jsonb_build_object(
    'story', story_json,
    'id', chapter.id,
    'code', chapter.code,
    'title', chapter.published_title,
    'number', place,
    -- CHAPTER-KINDS: the kind (prologue, epilogue, …) and the number among chapters only;
    -- "number" stays the place among everything readers can open, for the arrows.
    'kind', source_chapter.kind,
    'kind_number', kind_number,
    'last_kind_number', public.story_last_kind_number(first_edition.id),
    'total', array_length(source_ids, 1),
    -- CALM-6: "of N" only while a last chapter is marked (null otherwise), and the next
    -- scheduled chapter for "Next chapter Thursday". Numbers count in the first edition.
    'last_chapter_number', public.story_last_chapter_number(first_edition.id),
    'next_chapter', public.next_chapter_json(first_edition.id),
    'previous_code', case when place > 1 then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place - 1]) end,
    -- CHAPTER-KINDS: what the next one is, for "Next: Chapter 2" or "Next: Epilogue".
    'next_kind', (select next_chapters.kind from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1]),
    'next_kind_number', (select (
        select count(*)::integer
        from unnest(source_ids[1:place]) as earlier (source_id)
        join public.chapters as earlier_chapters on earlier_chapters.id = earlier.source_id
        where earlier_chapters.kind = 'chapter') + 1
      from public.chapters as next_chapters
      where next_chapters.id = source_ids[place + 1] and next_chapters.kind = 'chapter'),
    'next_code', case when place < array_length(source_ids, 1) then
      public.edition_chapter_code(story.id, first_edition.id, source_ids[place + 1]) end,
    'published_at', chapter.first_published_at,
    'edited_at', chapter.edited_at,
    'minutes_to_read', greatest(1, ceil(coalesce(chapter.published_word_count, 0) / 200.0))::integer,
    'is_owner', story.user_id = caller_id,
    'needs_sign_in', caller_id is null and not app_only and not open_to_visitors,
    'is_teaser', caller_id is null and not app_only and not awaits_adult_answer
      and not open_to_visitors,
    'app_only', app_only,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', awaits_adult_answer,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    'text_continues', not app_only and not awaits_adult_answer
      and public.word_total(text_to_send) < public.word_total(chapter.published_body),
    'body', text_to_send,
    'pictures', public.chapter_picture_states(text_to_send, story.user_id),
    'embeds', public.chapter_embed_states(text_to_send, story.user_id),
    -- TRANSLATE-1a: the "Read in" switch, each language with its address for this same chapter;
    -- empty for a story in one language (Robert, 16 Nov 2026, 12:23 UTC).
    'editions', editions_json,
    -- The language the story was written in and a classic's translator, for the credit under
    -- the title; only for a story in several languages.
    'edition', case when jsonb_array_length(editions_json) > 0 then public.story_edition_json(story) end);
end;
$$;

/**
 * story_page_chapters: the story page's chapter list (S1-E3-03); CHAPTER-KINDS adds each
 * chapter's kind and its number among chapters only.
 * Inputs: the story and whether the caller owns it. Returns: a jsonb array. Errors: none.
 * Where it fits: get_story_page().
 */
create or replace function public.story_page_chapters(target_story_id uuid, is_owner boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'code', listed.code,
      'number', listed.number,
      'kind', listed.kind,
      'kind_number', listed.kind_number,
      'title', listed.title,
      'status', listed.status,
      'published_at', listed.first_published_at,
      'edited_at', listed.edited_at,
      'word_count', listed.word_count
    ) order by listed.number), '[]'::jsonb)
  from (
    select chapters.code,
      row_number() over (order by chapters.position) as number,
      chapters.kind,
      case when chapters.kind = 'chapter' then
        count(*) filter (where chapters.kind = 'chapter') over (order by chapters.position) end as kind_number,
      case when is_owner then chapters.draft_title else chapters.published_title end as title,
      chapters.status,
      chapters.first_published_at,
      chapters.edited_at,
      case when is_owner then chapters.word_count else chapters.published_word_count end as word_count
    from public.chapters
    where chapters.story_id = target_story_id
      and chapters.deleted_at is null
      and (is_owner or public.chapter_is_readable(chapters.id))
  ) as listed;
$$;

/**
 * edition_page_chapters: a language edition's chapter list (TRANSLATE-1); CHAPTER-KINDS adds
 * the first edition's kind and number among chapters only.
 * Inputs: the edition and the first edition. Returns: a jsonb array. Errors: none.
 * Where it fits: get_story_page() for an edition.
 */
create or replace function public.edition_page_chapters(edition_id uuid, first_edition_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'code', coalesce(listed.translation_code, listed.source_code),
      'number', listed.number,
      'kind', listed.kind,
      'kind_number', listed.kind_number,
      'title', coalesce(listed.translation_title, listed.source_title),
      'status', 'published',
      'published_at', coalesce(listed.translation_published_at, listed.source_published_at),
      'edited_at', listed.edited_at,
      'word_count', coalesce(listed.translation_word_count, listed.source_word_count),
      'is_translated', listed.translation_code is not null
    ) order by listed.number), '[]'::jsonb)
  from (
    select sources.code as source_code,
      row_number() over (order by sources.position) as number,
      sources.kind,
      case when sources.kind = 'chapter' then
        count(*) filter (where sources.kind = 'chapter') over (order by sources.position) end as kind_number,
      sources.published_title as source_title,
      sources.first_published_at as source_published_at,
      sources.published_word_count as source_word_count,
      translations.code as translation_code,
      translations.published_title as translation_title,
      translations.first_published_at as translation_published_at,
      translations.published_word_count as translation_word_count,
      translations.edited_at
    from public.chapters as sources
    left join public.chapters as translations
      on translations.story_id = edition_id
      and translations.translation_of_chapter_id = sources.id
      and public.chapter_is_readable(translations.id)
    where sources.story_id = first_edition_id
      and public.chapter_is_readable(sources.id)
  ) as listed;
$$;

/**
 * story_translation_chapters: the original's chapters beside their translations, for the
 * writer translating (TRANSLATE-1c); CHAPTER-KINDS adds the kind and number among chapters only.
 * Inputs: the edition's slug. Returns: a jsonb array. Errors: none.
 * Where it fits: src/features/story-languages/.
 */
create or replace function public.story_translation_chapters(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
      select jsonb_agg(jsonb_build_object(
          'number', listed.number,
          'kind', listed.kind,
          'kind_number', listed.kind_number,
          'original_code', listed.original_code,
          'original_title', listed.original_title,
          'original_status', listed.original_status,
          'code', listed.code,
          'title', listed.title,
          'status', listed.status,
          'word_count', listed.word_count,
          'draft_saved_at', listed.draft_saved_at) order by listed.number)
      from (
        select row_number() over (order by sources.position) as number,
          sources.kind,
          case when sources.kind = 'chapter' then
            count(*) filter (where sources.kind = 'chapter') over (order by sources.position) end as kind_number,
          sources.code as original_code,
          coalesce(nullif(sources.draft_title, ''), sources.published_title) as original_title,
          sources.status as original_status,
          translations.code, translations.draft_title as title, translations.status,
          translations.word_count, translations.draft_saved_at
        from public.chapters as sources
        left join public.chapters as translations
          on translations.story_id = editions.id
          and translations.translation_of_chapter_id = sources.id
          and translations.deleted_at is null
        where sources.story_id = editions.edition_of_story_id and sources.deleted_at is null
      ) as listed), '[]'::jsonb)
  from public.stories as editions
  where editions.id = public.my_live_story_id(story_slug) and editions.edition_of_story_id is not null;
$$;

/**
 * my_chapter_last_state: the editor's numbers and last-chapter mark (CALM-6); CHAPTER-KINDS adds
 * the chapter's kind and its numbers among chapters only.
 * Inputs: the chapter's code. Returns: jsonb, or null for a chapter that isn't the caller's.
 * Errors: insufficient_privilege when signed out. Where it fits: src/features/writing/api/lastChapter.ts.
 */
create or replace function public.my_chapter_last_state(chapter_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  chapter public.chapters;
  marked public.chapters;
begin
  -- Step 1: the caller's own live chapter.
  if caller_id is null then
    raise exception 'Sign in to see a chapter.' using errcode = 'insufficient_privilege';
  end if;
  select * into chapter from public.chapters
  where chapters.code = chapter_code and chapters.user_id = caller_id and chapters.deleted_at is null;
  if not found then
    return null;
  end if;
  -- Step 2: the story's live mark, if any.
  select * into marked from public.chapters
  where chapters.story_id = chapter.story_id and chapters.is_last and chapters.deleted_at is null;
  -- Step 3: the answer.
  return jsonb_build_object(
    'number', public.chapter_number_through(chapter.story_id, chapter.position)
      + case when chapter.status = 'draft' then 1 else 0 end,
    -- CHAPTER-KINDS: the kind, and the number among chapters only (null for a prologue and the
    -- other unnumbered kinds).
    'kind', chapter.kind,
    'kind_number', case when chapter.kind = 'chapter' then
      public.chapter_kind_number_through(chapter.story_id, chapter.position)
        + case when chapter.status = 'draft' then 1 else 0 end end,
    'marked_kind_number', case when marked.id is not null and marked.position < chapter.position
      then public.chapter_kind_number_through(marked.story_id, marked.position) end,
    'is_last', chapter.is_last,
    'can_mark', not public.has_chapter_out_after(chapter.story_id, chapter.position),
    'marked_number', case when marked.id is not null and marked.position < chapter.position
      then public.chapter_number_through(marked.story_id, marked.position) end,
    'original_is_last', coalesce((select originals.is_last from public.chapters as originals
      where originals.id = chapter.translation_of_chapter_id and originals.deleted_at is null), false));
end;
$$;

/**
 * next_chapter_json: the next scheduled chapter for "Next chapter Thursday" (CALM-6);
 * CHAPTER-KINDS adds its kind and number among chapters only.
 * Inputs: the story. Returns: jsonb or null. Errors: none. Where it fits: get_chapter(), the story page.
 */
create or replace function public.next_chapter_json(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'number', public.chapter_number_through(scheduled.story_id, scheduled.position),
    -- CHAPTER-KINDS: "Next: Epilogue, Thursday" rather than a number.
    'kind', scheduled.kind,
    'kind_number', case when scheduled.kind = 'chapter' then
      public.chapter_kind_number_through(scheduled.story_id, scheduled.position) end,
    'scheduled_for', scheduled.scheduled_for,
    'is_last', scheduled.is_last)
  from public.chapters as scheduled
  where scheduled.story_id = target_story_id
    and scheduled.status = 'scheduled' and scheduled.deleted_at is null
  order by scheduled.position
  limit 1;
$$;

/**
 * admin_set_classic_chapters: replaces a classic's draft chapters (S1-E11-16, TRANSLATE-1);
 * CHAPTER-KINDS reads each chapter's "kind" (chapter when missing).
 * Inputs: the classic and its chapters as a jsonb array of {title, body, kind}. Returns: the work.
 * Errors: check_violation (already published, no chapters, unknown kind, edition too long).
 * Where it fits: the staff classics screens.
 */
create or replace function public.admin_set_classic_chapters(target_story_id uuid, chapter_list jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  owner_id uuid;
  first_edition_id uuid;
  original_chapter_id uuid;
  chapter jsonb;
  chapter_number integer := 0;
  clean_body text;
  wanted_kind text;
begin
  perform public.require_classics_staff();
  -- Step 1: a classic that isn't live yet, and at least one chapter.
  select stories.user_id, stories.edition_of_story_id into owner_id, first_edition_id
  from public.stories
  join public.classic_works on classic_works.story_id = stories.id
  where stories.id = target_story_id and stories.deleted_at is null;
  if owner_id is null then
    raise exception 'That isn''t a classic.' using errcode = 'no_data_found', hint = 'not_a_classic';
  end if;
  if exists (select 1 from public.chapters where chapters.story_id = target_story_id
             and chapters.deleted_at is null and chapters.first_published_at is not null) then
    raise exception 'This work has been published; its text can''t be replaced.'
      using errcode = 'check_violation', hint = 'already_published';
  end if;
  if jsonb_typeof(chapter_list) <> 'array' or jsonb_array_length(chapter_list) = 0 then
    raise exception 'Add the text first.' using errcode = 'check_violation', hint = 'no_chapters';
  end if;
  -- Step 2: the old drafts go (they were never public), the new ones come in order.
  update public.chapters set deleted_at = now()
  where chapters.story_id = target_story_id and chapters.deleted_at is null;
  for chapter in select * from jsonb_array_elements(chapter_list) loop
    chapter_number := chapter_number + 1;
    clean_body := public.check_chapter_text(coalesce(chapter ->> 'body', ''));
    -- CHAPTER-KINDS: a prologue, an epilogue and the other kinds keep their kind; none means chapter.
    wanted_kind := coalesce(nullif(chapter ->> 'kind', ''), 'chapter');
    if not (wanted_kind = any(public.chapter_kinds())) then
      raise exception 'Unknown kind of chapter.' using errcode = 'check_violation', hint = 'unknown_kind';
    end if;
    -- An edition's chapter translates the original's chapter with the same number.
    original_chapter_id := null;
    if first_edition_id is not null then
      select numbered.id into original_chapter_id
      from (select chapters.id, row_number() over (order by chapters.position) as number
            from public.chapters
            where chapters.story_id = first_edition_id and chapters.deleted_at is null) as numbered
      where numbered.number = chapter_number;
      if original_chapter_id is null then
        raise exception 'An edition can''t have more chapters than its original.'
          using errcode = 'check_violation', hint = 'edition_too_many_chapters';
      end if;
    end if;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      draft_saved_at, word_count, translation_of_chapter_id, kind)
    values (target_story_id, owner_id, public.chapter_code(), chapter_number,
      left(public.normalise_romanian_letters(btrim(coalesce(chapter ->> 'title', ''))), 120),
      clean_body, now(), public.count_words(clean_body), original_chapter_id, wanted_kind);
  end loop;
  -- Step 3: the audit log keeps how many chapters and words, not the text itself.
  perform public.log_staff_action('classics.text_set', 'stories', target_story_id::text, owner_id, null,
    null, jsonb_build_object('chapters', chapter_number));
  return public.classic_work_json(target_story_id);
end;
$$;
