/**
 * ADULT-18 parts B and C (S1-E10-15): what a visitor without an account gets of Adult (18+) work.
 *
 * Why: Robert, 22 Dec 2026, 23:46 UTC, about a visitor who says "I'm 18 or over": "No, they can only
 * read an Adult classic, and because they are a classic, we cannot enforce them to confirm their
 * account or make an account because it's a public domain work. So the only thing we can do is have
 * them press yes or no if they are over 18." And 23:47 UTC: "In some countries, they need to do didit."
 * It replaces, for a member's Adult work, the answer that opened the start of a chapter (CALM-9m).
 *
 * What it does:
 * - visitor_adult_gate(): the one place that says what a visitor is asked before a chapter's text:
 *     a member's Adult work: log in or join, no question;
 *     an Adult classic: the yes or no question, and in the countries of age_check_countries (GB, AU
 *     and BR) log in first, because the age check belongs to an account;
 *     a 16+ work: the question, as before (INDEX-16);
 * - get_chapter() sends no text while it asks something, and says what in "adult_gate";
 * - comments, likes, shared passages, shared pictures and pictures in the text follow the same rule;
 * - a chapter counts with the highest rating of its story, its own and the chapter it translates, so
 *   an Adult chapter inside a book for everyone is closed too, in every language.
 * What stays: the front page of an Adult story, open and in search engines (INDEX-16), and signed-in
 *   members, whose own age decides (rating_allows()). chapter_is_readable() is left alone, because the
 *   front page needs a readable chapter.
 *
 * An unknown country gets the question: the site sends a signed country, but a browser can leave it
 * out, so this is not a hard lock. get_chapter() writes one line without any data to the database log
 * when an Adult classic opens that way ("adult_classic_opened_country_unknown"), to count them.
 *
 * Who calls it: the reader (get_chapter()), the comments under it, the link previews.
 * Undo: put back the functions below from schema.sql of the release before. No data was changed.
 */

/* ---------- 1. The rule ---------- */

/**
 * chapter_rating_shown: the rating a chapter counts with: the highest of its story's, its own and
 *   that of the chapter it translates.
 * Input: story and chapter, the rows (a chapter without an ID counts as the story alone).
 * Returns: the rating. Internal: visitor_adult_gate() and the sharing functions below.
 */
create function public.chapter_rating_shown(story public.stories, chapter public.chapters)
returns public.story_rating
language sql
stable
security definer
set search_path = ''
as $$
  -- greatest() leaves out a null, so a chapter without a rating of its own has its story's.
  select greatest(story.rating, public.chapter_own_rating_shown(chapter));
$$;

comment on function public.chapter_rating_shown(public.stories, public.chapters) is
  'Internal: the highest rating of a story, one of its chapters and the chapter that one translates (S1-E10-15).';
revoke execute on function public.chapter_rating_shown(public.stories, public.chapters) from public, anon, authenticated;

/**
 * adult_check_needed_here: whether the caller is in a country where the law asks for an age check
 *   before Adult work (the age_check_countries setting; Robert, 12 and 22 Dec 2026).
 * Returns: true there; false elsewhere and when the country is unknown.
 * Internal: visitor_adult_gate() and mature_check_needed_here().
 */
create function public.adult_check_needed_here()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.setting_value('age_check_countries'), '[]'::jsonb)
    ? upper(coalesce(public.viewer_country(), ''));
$$;

comment on function public.adult_check_needed_here() is
  'Internal: true in the age_check_countries (GB, AU, BR); false when the country is unknown (S1-E10-15).';
revoke execute on function public.adult_check_needed_here() from public, anon, authenticated;

/**
 * visitor_adult_gate: what a visitor without an account is asked before a chapter's text opens.
 * Input: story and chapter, the rows.
 * Returns: null (nothing: the text opens, or its first part does), or
 *   'answer': the question "18 or over?" (an Adult classic, and any 16+ work);
 *   'log_in': a member's Adult work, only for signed-in members;
 *   'check_log_in': an Adult classic where the law asks for an age check, which needs an account.
 * A signed-in member always gets null: their own age decided already (rating_allows()).
 * Internal: get_chapter(), readable_chapter() and chapter_shows_picture().
 */
create function public.visitor_adult_gate(story public.stories, chapter public.chapters)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  shown_rating public.story_rating;
begin
  -- Step 1: only a visitor, and only 16+ and 18+.
  if (select auth.uid()) is not null then
    return null;
  end if;
  shown_rating := public.chapter_rating_shown(story, chapter);
  if shown_rating not in ('16_plus', '18_plus') then
    return null;
  end if;
  -- Step 2: 18+. A member's work needs an account; so does a classic where an age check is due.
  if shown_rating = '18_plus' then
    if story.classic_author_id is null then
      return 'log_in';
    end if;
    if public.adult_check_needed_here() then
      return 'check_log_in';
    end if;
  end if;
  -- Step 3: an Adult classic elsewhere, and any 16+ work: one question, asked until it is a yes.
  return case when public.visitor_said_adult() then null else 'answer' end;
end;
$$;

comment on function public.visitor_adult_gate(public.stories, public.chapters) is
  'Internal: null, answer, log_in or check_log_in: what a visitor is asked before a 16+ or 18+ chapter (Robert, 22 Dec 2026, S1-E10-15).';
revoke execute on function public.visitor_adult_gate(public.stories, public.chapters) from public, anon, authenticated;

/**
 * mature_check_needed_here: whether the mature gate asks for the age check here (MATURE-1). New in
 *   S1-E10-15: the age_check_countries count too, so the two lists can't differ; staff can still add
 *   a country in mature_check_countries.
 */

create or replace function public.mature_check_needed_here()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.adult_check_needed_here()
    or coalesce(public.setting_value('mature_check_countries'), '[]'::jsonb)
    ? upper(coalesce(public.viewer_country(), ''));
$$;


/* ---------- 2. The chapter ---------- */

/**
 * get_chapter: one chapter for the reader (S1-E4-01, ADR 0004). New in S1-E10-15: "adult_gate" says
 *   what a visitor is asked (visitor_adult_gate()), and no text is sent while it asks something.
 *   "needs_adult_answer" stays for the apps and pages that know only the question.
 */

create or replace function public.get_chapter(story_slug text, chapter_code text)
returns jsonb
language plpgsql stable security definer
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
  adult_gate text;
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
  -- S1-E10-15 (Robert, 22 Dec 2026, 23:46 UTC): a visitor gets no text of a member's Adult work, and
  -- an Adult classic only after the question, or after logging in where the law asks for a check.
  adult_gate := public.visitor_adult_gate(story, chapter);
  -- GROWTH-2 (Robert, 26 Nov 2026, 15:11 UTC): a public-domain classic is read whole by
  -- visitors too, so search engines can list its chapters; a writer's own story keeps the teaser.
  -- MATURE-1 (boards B23, B23b; Robert, 16 Dec 2026, 18:15 UTC): an Adult work staff flagged
  -- as mature content sends no text until the reader answers the mature question (once a
  -- signed-in account, each visit a visitor), or passes the age check where the law asks for it.
  -- One ask at a time: the mature question can't open what needs an account.
  mature_gate := case when adult_gate in ('log_in', 'check_log_in') then null
    else public.mature_gate_for(story) end;
  open_to_visitors := story.classic_author_id is not null;
  if app_only or adult_gate is not null or mature_gate is not null then
    text_to_send := '';
  elsif caller_id is not null or open_to_visitors then
    text_to_send := chapter.published_body;
  else
    select coalesce((settings.value #>> '{}')::integer, 600) into teaser_words
    from public.settings where settings.key = 'teaser_length';
    text_to_send := public.teaser_of(chapter.published_body, coalesce(teaser_words, 600));
  end if;

  -- An Adult classic that opens for a visitor whose country we don't know: counted in the log, with
  -- no address and no name of the work (S1-E10-15; CLAUDE.md rule 12).
  if caller_id is null and open_to_visitors and text_to_send <> '' and story.rating = '18_plus'
     and public.viewer_country() is null then
    raise log 'adult_classic_opened_country_unknown';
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
    'needs_sign_in', caller_id is null and not app_only
      and (not open_to_visitors or adult_gate is not distinct from 'check_log_in'),
    'is_teaser', caller_id is null and not app_only and adult_gate is null
      and mature_gate is null and not open_to_visitors,
    'app_only', app_only,
    -- S1-E10-15: null, or what a visitor is asked before the text: answer, log_in or check_log_in.
    'adult_gate', adult_gate,
    -- CALM-9m: true while a visitor hasn't yet said they are 18 or over (no text is sent).
    'needs_adult_answer', adult_gate is not distinct from 'answer',
    -- MATURE-1: null, or what the mature gate asks first: answer, age_check or log_in.
    'mature_gate', mature_gate,
    -- MUST-2: a poem's lines and stanzas are drawn as written.
    'is_poem', chapter.is_poem,
    -- LAYOUTS-3: how the chapter is drawn (prose, play or poem), and for a play the story's list
    -- of characters, shown at the start of the chapter and behind the Characters button.
    'layout', chapter.layout,
    'play_cast', case when chapter.layout = 'play' and adult_gate is null then story.play_cast else '[]'::jsonb end,
    -- LAYOUTS-4: a poem's alignment, left or centre (board D15's "This poem" panel).
    'poem_alignment', chapter.poem_alignment,
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
    -- COOK-1: a recipe's or how-to's fields (serves, times, ingredients, steps…), only with the
    -- whole text: a visitor's teaser and a gated chapter carry none.
    'layout_fields', case when chapter.layout in ('recipe', 'how_to') and text_to_send = chapter.published_body
                          and text_to_send <> '' then chapter.published_layout_fields end,
    'text_continues', not app_only and adult_gate is null and mature_gate is null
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


/* ---------- 3. What stands around the text ---------- */

/**
 * readable_chapter: the chapter behind an address when the caller may read it (S1-E6-03). It feeds
 *   the comments, the comments beside a paragraph and the likes. New in S1-E10-15: nothing for a
 *   visitor who doesn't get the text (visitor_adult_gate()).
 */

create or replace function public.readable_chapter(story_slug text, chapter_code text)
returns SETOF public.chapters
language sql stable security definer
set search_path = ''
as $$
  select chapters.* from public.chapters
  join public.reader_visible_story(story_slug) as story on story.id = chapters.story_id
  where chapters.code = chapter_code
    and public.chapter_is_readable(chapters.id)
    and public.visitor_adult_gate(story, chapters) is null;
$$;


/**
 * chapter_shows_picture: whether the caller can read this chapter and it shows this picture
 *   (S1-E1-07). New in S1-E10-15: not for a visitor who doesn't get the chapter's text.
 */

create or replace function public.chapter_shows_picture(target_chapter_id uuid, target_picture_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = target_chapter_id
      and chapters.status = 'published'
      -- The text names a picture as "picture:<ID>" (chapter_picture_references()).
      and position('picture:' || target_picture_id::text in chapters.published_body) > 0
      and public.chapter_is_readable(chapters.id)
      and public.rating_allows(stories.rating)
      and public.visitor_adult_gate(stories, chapters) is null
      and not public.is_blocked_with(stories.user_id));
$$;


/**
 * get_link_preview: a story's or chapter's public preview (S1-E4-04). New in S1-E10-15: a chapter
 *   counts with its own rating when that is higher (chapter_rating_shown()), so the preview of an
 *   Adult chapter in a book for everyone says so and carries none of its text.
 */

create or replace function public.get_link_preview(story_slug text, chapter_code text default NULL::text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', public.chapter_rating_shown(story, chapter),
    'language_code', story.language_code,
    'hides_text', public.chapter_rating_shown(story, chapter) in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    -- INDEX-16: and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
    'is_listed', story.visibility = 'public'
      and public.story_writer_allows_search(story.classic_author_id, story.user_id),
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end,
        -- FOOTER-SEO-1: a translated classic's translator, for the full credit in the page's title
        -- and the footer's statement; null for every other story.
        'translator_name', (select works.translator_name from public.classic_works as works
          where works.story_id = story.id))
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- 13b-2: a chapter's link shows its own card (board P02, sky); a classic's chapter, or a
    -- chapter whose card isn't drawn yet, the story's.
    'card', case
      when chapter.id is not null then coalesce(public.link_card_of('chapter', chapter.id),
                                                public.link_card_of('story', story.id))
      else public.link_card_of('story', story.id) end);
end;
$$;


/**
 * get_shared_passage: the paragraphs a shared passage's link shows to anyone (S1-E4-11). New in
 *   S1-E10-15: none from a chapter that is 16+ or 18+ by itself. get_shared_picture() asks it first.
 */

create or replace function public.get_shared_passage(story_slug text, chapter_code text, first_block integer, last_block integer)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  shared_blocks jsonb;
begin
  -- Step 1: a chapter a visitor may see a preview of, from a story that shares content.
  if first_block < 1 or last_block < first_block or last_block - first_block > 4
     or public.get_link_preview(story_slug, chapter_code) is null then
    return null;
  end if;
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  select * into chapter from public.chapters where chapters.story_id = story.id and chapters.code = chapter_code;
  if not public.story_shares_content(public.chapter_rating_shown(story, chapter)) then
    return null;
  end if;
  -- GAPS-15 (S1-E3-08): no chapter text in a link preview while "In the app only" applies.
  if public.story_app_only_applies(story.is_app_only) then
    return null;
  end if;
  -- Step 2: each block in the range: a lone picture as its alt text, anything else as text.
  select jsonb_agg(block.shared order by block.block_number) into shared_blocks
  from (
    select blocks.block_number, public.shared_block(blocks.block_text, story, chapter.id) as shared
    from public.chapter_blocks(chapter.published_body) as blocks
    where blocks.block_number between first_block and last_block
  ) as block
  where block.shared is not null;
  if shared_blocks is null then
    return null;
  end if;
  return jsonb_build_object('blocks', shared_blocks);
end;
$$;


/**
 * shareable_chapter: the chapter a reader may share, and whether quote cards are on (S1-E4-07). New
 *   in S1-E10-15: no quote card from a chapter that is 16+ or 18+ by itself.
 */

create or replace function public.shareable_chapter(story_slug text, chapter_code text)
returns TABLE(chapter_id uuid, writer_id uuid, quote_cards_enabled boolean)
language sql stable security definer
set search_path = ''
as $$
  select chapters.id, story.user_id,
    story.quote_cards_enabled and public.story_shares_content(public.chapter_rating_shown(story, chapters))
  from public.reader_visible_story(story_slug) as story
  join public.chapters on chapters.story_id = story.id and chapters.code = chapter_code
  where public.chapter_is_readable(chapters.id);
$$;


/**
 * share_options: what the Share menu offers on a chapter (S1-E4-11). New in S1-E10-15: no pictures
 *   from a chapter that is 16+ or 18+ by itself.
 */

create or replace function public.share_options(story_slug text, chapter_code text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  shared record;
  story public.stories;
  chapter public.chapters;
  cover_kind public.cover_kind;
begin
  -- Step 1: a signed-in reader and a chapter they may read, or nothing at all.
  select * into shared from public.shareable_chapter(story_slug, chapter_code);
  if (select auth.uid()) is null or not found then
    return jsonb_build_object('passages', false, 'pictures', false, 'card_colour', null, 'cover', null);
  end if;
  -- Step 2: the story, for the writer's switches, their card colour and the cover.
  select chapters.* into chapter from public.chapters where chapters.id = shared.chapter_id;
  select stories.* into story from public.stories where stories.id = chapter.story_id;
  -- Step 3: a cover staff hid shows as the automatic one (S1-E11-08).
  cover_kind := case when story.cover_hidden_at is null then story.cover_kind else 'automatic' end;
  return jsonb_build_object(
    'passages', shared.quote_cards_enabled,
    -- The writer's picture switch, never for 16+ or 18+ (S1-E4-11, criterion 4).
    'pictures', coalesce(story.picture_sharing_enabled and public.story_shares_content(public.chapter_rating_shown(story, chapter)), false),
    'card_colour', story.card_colour,
    'cover', jsonb_build_object(
      'kind', cover_kind,
      -- The story's ID (never the writer's) draws the automatic cover (S1-E3-13).
      'story_id', story.id,
      'design', case when cover_kind = 'drawn' then story.cover_design end,
      'background', case when cover_kind = 'drawn' then story.cover_background end,
      'accent', case when cover_kind = 'drawn' then story.cover_accent end,
      -- CALM-4: how the cover is drawn and the title's font (a hidden cover draws as a Label).
      'style', case when cover_kind = story.cover_kind then story.cover_style else 'label' end,
      'title_font', story.cover_title_font));
end;
$$;


/**
 * home_comment_can_show: whether a reader's comment may stand on the home page (GAPS-13). New in
 *   S1-E10-15: not one on a chapter that is 16+ or 18+ by itself.
 */

create or replace function public.home_comment_can_show(target_comment uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.comments
    join public.chapters on chapters.id = comments.chapter_id
    join public.stories on stories.id = chapters.story_id
    where comments.id = target_comment
      -- The comment itself.
      and comments.deleted_at is null
      and not comments.is_spoiler
      and char_length(btrim(comments.body)) between 1 and 200
      -- A comment of its own, not a reply (a reply reads oddly without what it answers), and
      -- without a web address: the home page carries no member's link.
      and comments.parent_comment_id is null
      and comments.body !~* '(https?://|www\.|mailto:)'
      and not public.is_moderated_away('comment', comments.id)
      -- Its writer: an adult who may be put on show (LOOK-4c; minors never on the home page).
      and public.age_band_of(comments.user_id) = '18_plus'
      and public.may_spotlight_writer(comments.user_id)
      -- Its chapter and story: what any visitor may open, rated like the wall's covers (LOOK-2).
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and not public.is_moderated_away('chapter', chapters.id)
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
      and public.chapter_rating_shown(stories, chapters) in ('all_ages', '13_plus')
      and stories.title_hidden_at is null
      -- The card names the story, so its writer must be one who may be put on show too.
      and public.may_spotlight_writer(stories.user_id)
      and not public.is_moderated_away('story', stories.id)
  );
$$;


/**
 * link_card_story_details: what a story's link card draws (13b-2). New in S1-E10-15: an Adult
 *   classic's card quotes no opening line, since the card shows before anyone is asked their age.
 */

create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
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
    -- HISTDOC-1 (board B25): a historical document's card quotes nothing; nor does an Adult classic's.
    'opening', case when story.classic_author_id is not null and story.context_note is null
                         and story.rating <> '18_plus' then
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
