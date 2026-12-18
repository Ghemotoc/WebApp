/*
 * HISTDOC-1: classics published as historical documents (board B25, canvas V1797577822-bf6e;
 * Robert, 18 Dec 2026, 07:02 to 07:07 UTC in the classics thread, wording checked by LEGAL at
 * 07:09 UTC; built under the ship-fast rule).
 *
 * The rule: a classic that argues for extremist views (any side; Mein Kampf included) loads as a
 * historical document. It is always rated Adult, so under-18 accounts never see it (rule 18). Its
 * pages open behind the same frosted gate as mature works (B23), with its own words: what the
 * work is, the staff-written line on what it argues for, why we publish it, and an acceptance
 * that the reader reads it on their own responsibility ("I understand and accept, open it"). The
 * chapters' text is never sent until the reader goes on. Chapter 1 opens with a context note and
 * every chapter keeps a short side note in the left rail (front end).
 *
 * The acceptance record (LEGAL, GDPR art. 9: which works a person opens can reveal political
 * opinions): ONE acceptance per account per text version, covering every historical document,
 * with NO work named. A signed-in adult is asked once per account per text version; a visitor is
 * asked on each visit and nothing is stored (the X-Visitor-Historical header, sessionStorage).
 *
 * What changes:
 * 1. stories.context_note ('extremist_historical' or null) and stories.context_note_views (the
 *    staff-written line per interface language, {"en": "...", "ro": "..."}); a historical
 *    document must be rated Adult (check constraint), so a lowered rating can't expose it.
 * 2. historical_document_acceptances (kind user_action, private to the member): the text version,
 *    the interface language and the exact acceptance words shown, with the time. In Download my
 *    data; deleted with the account.
 * 3. setting historical_document_text_version: staff raise it when the acceptance wording changes
 *    (Staff › Website › Interface text, keys reading:historicalGate.*), so everyone is asked again.
 * 4. visitor_said_historical(), historical_document_json(), confirm_historical_document(): new.
 *    mature_gate_for() also asks for historical documents.
 * 5. get_story_page() and get_chapter() add historical_document; link_card_story_details() draws
 *    the plain cover, no quote and the "Historical document · Adult" kicker.
 * 6. account_deletion_rules() and data_export_tables() list the new table.
 * Who calls them: the story page and the reader (src/features/reading), the gate's button
 * (confirm_historical_document), the link-cards function and the classics loader
 * (scripts/classics/load-classic.sql reads the pack's context_note and context_note_views).
 */

/* ---------- 1. The flag and the per-work line ---------- */

/**
 * context_note_views_ok: whether a per-work line object has the right shape.
 * Input: the jsonb object, one key per interface language ("en", "ro", ...).
 * Returns: true for an object whose keys are two or three lower-case letters and whose values are
 *   texts of 1 to 300 characters; an empty object is fine (no line yet).
 * Where it fits: the stories_context_note_views_shape check and the classics loader.
 */
create function public.context_note_views_ok(views jsonb)
returns boolean
language sql immutable set search_path = ''
as $$
  select jsonb_typeof(views) = 'object'
    and not exists (
      select 1 from jsonb_each(views) as lines (language_code, line)
      where lines.language_code !~ '^[a-z]{2,3}$'
         or jsonb_typeof(lines.line) <> 'string'
         or char_length(btrim(lines.line #>> '{}')) not between 1 and 300);
$$;
comment on function public.context_note_views_ok(jsonb) is
  'Internal: a historical document''s per-work line object has the right shape (HISTDOC-1).';

alter table public.stories
  add column context_note text,
  add column context_note_views jsonb not null default '{}'::jsonb,
  -- Only one kind for now; a new kind of context note is a new value here and new copy.
  add constraint stories_context_note_known
    check (context_note is null or context_note = 'extremist_historical'),
  -- B25: every historical document is Adult, so the rating alone keeps it from under-18s.
  add constraint stories_context_note_is_adult
    check (context_note is null or rating = '18_plus'),
  -- One short line per interface language ({"en": "...", "ro": "..."}), each at most 300 characters.
  add constraint stories_context_note_views_shape
    check (public.context_note_views_ok(context_note_views));

comment on column public.stories.context_note is
  'A context note the work opens with (HISTDOC-1, board B25): extremist_historical for a classic published as a historical document; set by the classics loader or staff. The gate, the note above chapter 1 and the side note follow it.';
comment on column public.stories.context_note_views is
  'Staff-written line on what a historical document argues for, per interface language ({"en": "...", "ro": "..."}; HISTDOC-1). Never the blurb.';

/* ---------- 2. The acceptance record ---------- */

create table public.historical_document_acceptances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- The wording's version (setting historical_document_text_version) when the member accepted.
  text_version text not null,
  -- The interface language the words were shown in (BCP 47).
  locale text not null,
  -- The exact acceptance words shown, with no work named (GDPR art. 9; LEGAL, 18 Dec 2026).
  shown_text text not null,
  accepted_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint historical_document_acceptances_one_per_version unique (user_id, text_version),
  constraint historical_document_acceptances_version_length
    check (char_length(text_version) between 1 and 40),
  constraint historical_document_acceptances_locale_shape
    check (locale ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'),
  constraint historical_document_acceptances_text_length
    check (char_length(btrim(shown_text)) between 1 and 2000)
);
comment on table public.historical_document_acceptances is 'kind: user_action
A member accepted the historical-document wording (HISTDOC-1, board B25): one row per account per text version, covering every historical document, with no work named (GDPR art. 9). Private to the member.';

alter table public.historical_document_acceptances enable row level security;

-- Only through confirm_historical_document(); the member reads their own rows (and Download my
-- data holds them). No one updates or deletes a row: it is the record of what was accepted.
create policy historical_document_acceptances_select_own on public.historical_document_acceptances
  for select to authenticated
  using (user_id = (select auth.uid()));
comment on policy historical_document_acceptances_select_own on public.historical_document_acceptances is
  'A member reads only their own acceptances: the record is theirs and says nothing to anyone else (HISTDOC-1).';

grant select on public.historical_document_acceptances to authenticated;

/* ---------- 3. The text version ---------- */

insert into public.settings (key, value, is_public, description) values
  ('historical_document_text_version', '"2026-12-18"'::jsonb, false,
   'The version of the historical-document acceptance wording (HISTDOC-1, board B25). Raise it whenever the wording of reading:historicalGate changes, so every member is asked again.')
on conflict (key) do nothing;

/* ---------- 4. The gate ---------- */

/**
 * visitor_said_historical: whether a visitor who isn't logged in accepted the historical-document
 * wording during this visit (the X-Visitor-Historical header, which src/lib/visitorHistorical.ts
 * sends from sessionStorage, so a new visit asks again). Nothing about it is stored.
 * Returns: true only for a signed-out caller whose request carries X-Visitor-Historical: yes.
 * Where it fits: mature_gate_for().
 */
create function public.visitor_said_historical()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select auth.uid()) is null
    and coalesce(
      nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-visitor-historical', '') = 'yes';
$$;
comment on function public.visitor_said_historical() is
  'Internal: a visitor accepted the historical-document wording during this visit (X-Visitor-Historical header; HISTDOC-1).';
revoke all on function public.visitor_said_historical() from public, anon, authenticated;

/**
 * historical_document_text_version: the current version of the acceptance wording.
 * Returns: the setting's text, or '1' when the setting is missing.
 * Where it fits: mature_gate_for(), historical_document_json() and confirm_historical_document().
 */
create function public.historical_document_text_version()
returns text
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.setting_value('historical_document_text_version') #>> '{}', '1');
$$;
comment on function public.historical_document_text_version() is
  'Internal: the current version of the historical-document acceptance wording (HISTDOC-1).';
revoke all on function public.historical_document_text_version() from public, anon, authenticated;

/**
 * historical_document_json: what the story page and the reader need for a historical document.
 * Input: the story row.
 * Returns: null for any other story; else {kind, year, views, text_version}: the kind of context
 *   note, the first published year (shown after the title), the per-work line per interface
 *   language and the version of the acceptance wording the gate shows.
 * Where it fits: get_story_page() and get_chapter().
 */
create function public.historical_document_json(story public.stories)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select case when story.context_note is not null then jsonb_build_object(
    'kind', story.context_note,
    'year', story.first_published_year,
    'views', story.context_note_views,
    'text_version', public.historical_document_text_version()) end;
$$;
comment on function public.historical_document_json(public.stories) is
  'Internal: a historical document''s kind, year, per-work line and the acceptance wording''s version, or null (HISTDOC-1).';
revoke all on function public.historical_document_json(public.stories) from public, anon, authenticated;

/**
 * mature_gate_for: what the frosted gate asks this caller first, for one story. MATURE-1's rules,
 * now for historical documents too (HISTDOC-1, board B25).
 * Input: the story row.
 * Returns: null when nothing is asked (not a mature or historical Adult work, the writer, or
 *   already answered); 'answer' for the question (B23, or B25's acceptance); 'age_check' for a
 *   member who must pass the Didit check first (B23b); 'log_in' for a visitor where the check is
 *   needed. A historical document asks its own acceptance: a member's for the current text
 *   version, a visitor's for this visit; the mature answer never stands in for it.
 * Where it fits: get_story_page() and get_chapter(). Under-18 accounts never reach it, because an
 * Adult story doesn't open for them.
 */
create or replace function public.mature_gate_for(story public.stories)
returns text
language plpgsql stable security definer set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  is_historical boolean := story.context_note is not null;
  needs_check boolean;
  member public.profiles;
begin
  -- Step 1: only a mature or historical work rated Adult asks, and never its own writer.
  if not (story.mature_content or is_historical) or story.rating is distinct from '18_plus' then
    return null;
  end if;
  if caller_id is not null and caller_id = story.user_id then
    return null;
  end if;
  needs_check := public.mature_check_needed_here();
  -- Step 2: a visitor answers on each visit; where the check is needed, they log in first.
  if caller_id is null then
    if needs_check then
      return 'log_in';
    end if;
    if is_historical then
      return case when public.visitor_said_historical() then null else 'answer' end;
    end if;
    return case when public.visitor_said_mature() then null else 'answer' end;
  end if;
  -- Step 3: a member passes the age check where it is needed, then answers once for the account
  -- (a historical document: once per version of its wording).
  select * into member from public.profiles where profiles.id = caller_id;
  if needs_check and member.age_check_result is distinct from '18_or_over' then
    return 'age_check';
  end if;
  if is_historical then
    return case when exists (
      select 1 from public.historical_document_acceptances as accepted
      where accepted.user_id = caller_id
        and accepted.text_version = public.historical_document_text_version()) then null else 'answer' end;
  end if;
  return case when member.mature_content_ok_at is null then 'answer' end;
end;
$$;

/**
 * confirm_historical_document: the signed-in adult accepts the historical-document wording
 * ("I understand and accept, open it"), once per account per text version. The row names no work.
 * Inputs: text_version (the version the gate showed, from historical_document_json()), locale
 *   (the interface language) and shown_text (the acceptance words exactly as shown, no title).
 * Returns: nothing. A second acceptance of the same version changes nothing.
 * Errors: insufficient_privilege when signed out (hint signed_out), under 18 (hint under_18) or
 *   where the age check comes first and hasn't passed (hint age_check_needed);
 *   invalid_parameter_value when the version is out of date (hint text_changed: the page reloads
 *   the new wording) or the language or words are empty or too long.
 * Where it fits: HistoricalGate's main button → this → the page asks get_story_page() and
 * get_chapter() again.
 */
create function public.confirm_historical_document(text_version text, locale text, shown_text text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in adult only (rule 18: an Adult work never opens under 18).
  if caller_id is null then
    raise exception 'Log in to answer for this account.'
      using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  if public.age_band() is distinct from '18_plus' then
    raise exception 'Historical documents are for adults only.'
      using errcode = 'insufficient_privilege', hint = 'under_18';
  end if;
  -- Step 2: where the law asks for the age check first, the click alone isn't enough (B23b).
  if public.mature_check_needed_here() and exists (select 1 from public.profiles
       where profiles.id = caller_id and profiles.age_check_result is distinct from '18_or_over') then
    raise exception 'Check your age first.'
      using errcode = 'insufficient_privilege', hint = 'age_check_needed';
  end if;
  -- Step 3: the member accepts the wording in force now, never an older one.
  if text_version is distinct from public.historical_document_text_version() then
    raise exception 'The wording has changed. Read it again.'
      using errcode = 'invalid_parameter_value', hint = 'text_changed';
  end if;
  if coalesce(locale, '') !~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'
     or char_length(btrim(coalesce(shown_text, ''))) not between 1 and 2000 then
    raise exception 'The language or the words shown are missing or too long.'
      using errcode = 'invalid_parameter_value';
  end if;
  -- Step 4: one row per account per version; a second click keeps the first.
  insert into public.historical_document_acceptances (user_id, text_version, locale, shown_text)
  values (caller_id, text_version, locale, btrim(shown_text))
  on conflict on constraint historical_document_acceptances_one_per_version do nothing;
end;
$$;
comment on function public.confirm_historical_document(text, text, text) is
  'The signed-in adult accepts the historical-document wording once per account per text version, with no work named (HISTDOC-1, board B25).';
revoke all on function public.confirm_historical_document(text, text, text) from public, anon;
grant execute on function public.confirm_historical_document(text, text, text) to authenticated;

/* ---------- 5. The story page, the reader and the link card ---------- */

-- 5a. get_story_page(): historical_document (HISTDOC-1).
CREATE OR REPLACE FUNCTION "public"."get_story_page"("story_slug" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  story public.stories;
  caller_id uuid := (select auth.uid());
  is_owner boolean;
begin
  -- Step 1: the story, if it exists and isn't deleted.
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return null;
  end if;
  is_owner := caller_id is not null and caller_id = story.user_id;
  -- S1-E11-08: a hidden title or cover is masked for readers.
  story := public.story_as_shown(story);

  -- Step 2: readers see it only while a chapter is readable, if their age allows the rating
  -- (rule 18), no moderator hid it and neither side blocks the other (S1-E5-05).
  if not is_owner then
    if not public.story_has_readable_chapter(story.id) then
      return null;
    end if;
    -- CALM-9m: a visitor who isn't logged in also opens an 18+ story's page.
    if not public.visitor_may_open_rating(story.rating) then
      return null;
    end if;
    if public.is_moderated_away('story', story.id) then
      return null;
    end if;
    if public.is_blocked_with(story.user_id) then
      return null;
    end if;
    -- COUNTRY-3: a story hidden in the reader's country (COUNTRY-1) still answers here, so the
    -- book page opens and search engines read it; 'unavailable_here' below tells the page to
    -- refuse the chapters, which get_chapter() refuses anyway.
  end if;

  -- Step 3: the page, with the real author of a classic, else the writer's pen name or
  -- username, and never the user ID.
  return jsonb_build_object(
    'id', story.id,
    'slug', story.slug,
    'title', story.title,
    'blurb', story.blurb,
    'language_code', story.language_code,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'tags', coalesce((
      select jsonb_agg(tags.name order by story_tags.created_at)
      from public.story_tags join public.tags on tags.id = story_tags.tag_id
      -- CMS-1e: readers see only approved tags; a waiting one shows only in the writer's settings.
      where story_tags.story_id = story.id and tags.status = 'approved'), '[]'::jsonb),
    'completion_status', story.completion_status,
    -- CALM-6: "of N" only while a last chapter is marked, and the next scheduled chapter.
    'last_chapter_number', public.story_last_chapter_number(story.id),
    'next_chapter', public.next_chapter_json(story.id),
    'comments_enabled', story.comments_enabled,
    -- CALM-8: the end of a running pause of new comments; null when none runs or it has passed.
    'comments_paused_until', public.running_comment_pause(story),
    'cover', jsonb_build_object('kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'labels', jsonb_build_object('rating', story.rating, 'is_fan_fiction', story.is_fan_fiction,
      'is_parody', story.is_parody, 'deals_with_abuse_or_coercion', story.deals_with_abuse_or_coercion,
      'content_note', story.content_note, 'ai_disclosure', story.ai_disclosure,
      'ai_undisclosed_labelled', story.ai_undisclosed_labelled_at is not null,
      -- MATURE-1: an Adult work staff flagged as mature content (boards B23, B23b).
      'mature_content', story.mature_content and story.rating = '18_plus'),
    -- MATURE-1: null, or what the frosted mature gate asks first: answer, age_check or log_in.
    -- Never for the owner; the chapters' text waits in get_chapter() as well.
    'mature_gate', public.mature_gate_for(story),
    -- HISTDOC-1 (board B25): null, or the historical document's year, per-work line and the
    -- acceptance text version, for the gate, the context note and the side note.
    'historical_document', public.historical_document_json(story),
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', profiles.handle, 'bio', public.bio_for_caller(profiles),
        'classic_author', public.story_classic_author(story.id))
      from public.profiles where profiles.id = story.user_id),
    'first_published_at', story.first_published_at,
    'last_chapter_published_at', story.last_chapter_published_at,
    'is_public', public.story_has_readable_chapter(story.id),
    -- TRANSLATE-1a: a reader of a later edition sees every chapter of the story, in order.
    'chapters', case when story.edition_of_story_id is not null and not is_owner
      then public.edition_page_chapters(story.id, story.edition_of_story_id)
      else public.story_page_chapters(story.id, is_owner) end,
    'editions', public.story_editions_json(story),
    'edition', public.story_edition_json(story),
    'is_owner', is_owner,
    -- COUNTRY-3: true when the story is hidden in the reader's country; never for the owner.
    'unavailable_here', not is_owner
      and public.story_hidden_here(story.hidden_in_countries, story.user_id),
    -- GAPS-15: the "In the app only" notice (S1-E3-08), only once the apps exist.
    'app_only', public.story_app_only_applies(story.is_app_only),
    'stats', jsonb_build_object(
      -- BOOKS-B2 (board B01, Robert's "As drawn on the canvas", 24 Nov 2026): the reads total is
      -- public, and the likes are the story's own Likes (story_likes), not its chapters'.
      'reads', public.story_read_total(story.id),
      'likes', public.story_like_total(story.id),
      'comments', public.story_comment_total(story.id))
  );
end;
$$;

-- 5b. get_chapter(): historical_document in the story part (HISTDOC-1).
CREATE OR REPLACE FUNCTION "public"."get_chapter"("story_slug" "text", "chapter_code" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
  mature_gate text;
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
    -- HISTDOC-1 (board B25): the context note above chapter 1 and the side note on every chapter.
    'historical_document', public.historical_document_json(story),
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
  -- NEWLOOK-7b (board D15): a poem rated above its book counts with its own rating.
  awaits_adult_answer := caller_id is null
    and greatest(story.rating, coalesce(chapter.own_rating, story.rating)) in ('16_plus', '18_plus')
    and not public.visitor_said_adult();
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  -- MATURE-1 (boards B23, B23b; Robert, 16 Dec 2026, 18:15 UTC): an Adult work staff flagged
  -- as mature content sends no text until the reader answers the mature question (once a
  -- signed-in account, each visit a visitor), or passes the age check where the law asks for it.
  mature_gate := public.mature_gate_for(story);
  open_to_visitors := story.classic_author_id is not null;
  if app_only or awaits_adult_answer or mature_gate is not null then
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
      and mature_gate is null and not open_to_visitors,
    'app_only', app_only,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', awaits_adult_answer,
    -- MATURE-1: null, or what the mature gate asks first: answer, age_check or log_in.
    'mature_gate', mature_gate,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
    'text_continues', not app_only and not awaits_adult_answer and mature_gate is null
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

-- 5c. link_card_story_details(): plain cover, no quote, historical_document (HISTDOC-1).
CREATE OR REPLACE FUNCTION "public"."link_card_story_details"("story_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  story public.stories;
  card_language text;
begin
  -- Step 1: a live story with a public preview, as get_link_preview() decides.
  select * into story from public.stories
  where stories.id = story_id and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  story := public.story_as_shown(story);
  card_language := public.link_card_language(story.language_code);
  -- Step 2: the details. Every story's cover is drawn in its colour, except an Adult story with
  -- sexual content or nudity, or an Erotica (18+) genre: that one gets the plain cover ('plain';
  -- Robert, 11 Dec 2026, replacing P07's plain cover for every Young Adult and Adult story). An
  -- automatic or uploaded cover sends the automatic design's colour, the one the site draws for
  -- it (automatic_cover_background()).
  return jsonb_build_object(
    'kind', case when story.classic_author_id is null then 'story' else 'classic' end,
    'language', card_language,
    'title', story.title,
    -- LINKCARDS-FIT (canvas Version 94): a classic names its author; anyone else is named by
    -- pen name, else "@username", as every card writes a member's name.
    'writer', (select coalesce(
                 (select classic_authors.name from public.classic_authors
                  where classic_authors.id = story.classic_author_id),
                 public.link_card_writer_name(profiles.handle, profiles.pen_name))
               from public.profiles where profiles.id = story.user_id),
    'blurb', nullif(btrim(story.blurb), ''),
    'rating', story.rating,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, card_language),
    'completion', story.completion_status,
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = story.id and chapters.status = 'published'
                        and chapters.deleted_at is null),
    'year', case when story.classic_author_id is not null then story.first_published_year end,
    -- HISTDOC-1 (board B25): the card says "Historical text" and "Adult", never its genre.
    'historical_document', story.context_note is not null,
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    -- HISTDOC-1 (board B25): a historical document's card quotes nothing.
    'opening', case when story.classic_author_id is not null and story.context_note is null then
      (select left(chapters.published_body, 1200) from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, board P02 follows the cover): an official
      -- national anthem's card draws its cover in the flag's colour, as the site does; the card's
      -- details change, so its stored picture is redrawn on its own.
      'anthem_flag', (select works.flag_country from public.classic_works as works
                      where works.story_id = story.id and works.anthem_kind = 'national_official'),
      -- HISTDOC-1 (board B25): a historical document always draws the plain cover.
      'plain', story.context_note is not null or story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;

/* ---------- 6. Download my data and Delete my account ---------- */

CREATE OR REPLACE FUNCTION "public"."account_deletion_rules"() RETURNS TABLE("table_name" "text", "action" "text", "step" integer, "why" "text")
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
    ('historical_document_acceptances', 'delete', 1, null),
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

CREATE OR REPLACE FUNCTION "public"."data_export_tables"() RETURNS TABLE("table_name" "text", "is_included" boolean, "why_left_out" "text")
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
    ('historical_document_acceptances', true, null),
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

comment on function public.mature_gate_for(public.stories) is
  'Internal: null, answer, age_check or log_in: what the frosted gate asks this caller first, for mature works and historical documents (MATURE-1, boards B23 and B23b; HISTDOC-1, board B25).';
