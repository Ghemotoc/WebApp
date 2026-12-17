/*
 * INDEX-16: story front pages of every rating in search; the writer chooses from 16, never under 16.
 *
 * Decisions:
 * - Robert, 16 Dec 2026, 18:10 UTC (project chat): Young Adult (16+) and Adult (18+) stories,
 *   mature content included, get indexable front pages. Ads will very likely never pay, so the
 *   old reason to keep them quiet is gone.
 * - Robert, 18:12 to 18:13 UTC: only the story's front page. A writer's chapter pages are never
 *   indexed (GROWTH-4, unchanged); a classic's chapters stay indexed. The 18+ question still
 *   comes before an Adult chapter's text for visitors who aren't logged in (CALM-9m).
 * - Robert, 3 Dec 2026 (master plan, "Search indexing, final"), built here for the first time:
 *   works by members under 16 are never indexed.
 * - Robert, 16 Dec 2026, 18:27 UTC (this thread): 16 and 17-year-olds "can choose if they want it
 *   to be indexed. By default, they are not indexed." Adults stay listed by default (3 Dec) and
 *   get the same switch.
 *
 * What changes:
 * 1. profiles.shows_stories_in_search, set_shows_stories_in_search() and
 *    story_writer_allows_search(): new. "Show my stories in search engines" in Settings › Privacy,
 *    offered from 16: off until chosen from 16 to 17, on until chosen from 18. A classic is
 *    always listed.
 * 2. visitor_may_open_rating(): a visitor who isn't logged in now opens a 16+ story's page as well
 *    as an 18+ one, so search engines and visitors find the front page they list. Signed-in
 *    members are unchanged: their own age decides (rule 18), so a 13 to 15 account still never
 *    opens a 16+ story.
 * 3. get_chapter(): a 16+ chapter, like an 18+ one, sends a visitor no text until they answer the
 *    "18 or over" question (AdultQuestionNotice). Visitors count as under 16 (Q6), so the text
 *    of a 16+ story never reaches one by default.
 * 4. story_is_searchable(), sitemap_entries() step 4 and get_link_preview()'s is_listed follow
 *    story_writer_allows_search(), so a story by a writer under 16, or by one whose switch is off,
 *    carries noindex, no story statement and no structured data, and the sitemap skips it.
 * 5. my_privacy_settings() adds shows_stories_in_search and can_show_stories_in_search.
 * Lists, shelves and site search keep their mature filter for visitors (rating_allows()).
 * Who calls them: server/link-preview.ts (/s/ pages), functions/sitemap.xml.ts, the story page
 * (get_story_page) and the reader (get_chapter).
 */

/* ---------- 1. The writer's search switch ---------- */

alter table public.profiles
  add column shows_stories_in_search boolean;
comment on column public.profiles.shows_stories_in_search is
  'Show my stories in search engines (INDEX-16): null until chosen, which counts as off for 16 and 17-year-olds and on for adults; never under 16. Private to the member.';

/**
 * story_writer_allows_search: whether search engines may list a story's front page, as far as its
 * writer goes.
 * Inputs: the story's classic author (null for a member's story) and the writer's ID.
 * Returns: true for a classic; for a member, their own switch (profiles.shows_stories_in_search),
 *   or until they choose, off from 16 to 17 and on from 18; always false under 16 or of unknown
 *   age. Raises nothing.
 * Rule: Robert, 3 Dec 2026 ("works by members under 16 are never indexed"); Robert, 16 Dec 2026,
 *   18:27 UTC: 16 and 17-year-olds "can choose if they want it to be indexed. By default, they are
 *   not indexed."
 * Where it fits: story_is_searchable(), sitemap_entries() and get_link_preview().
 */
create or replace function public.story_writer_allows_search(
  story_classic_author_id uuid, writer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select story_classic_author_id is not null
    or coalesce((
      select case public.age_band_of(profiles.id)
        when '18_plus' then coalesce(profiles.shows_stories_in_search, true)
        when '16_to_17' then coalesce(profiles.shows_stories_in_search, false)
        else false
      end
      from public.profiles where profiles.id = writer_id), false);
$$;

comment on function public.story_writer_allows_search(uuid, uuid) is
  'Internal: a classic, or a member aged 16 or over whose search switch is on (off by default from 16 to 17, on from 18), whose story front page search engines may list (INDEX-16).';
revoke all on function public.story_writer_allows_search(uuid, uuid) from public, anon, authenticated;

/**
 * set_shows_stories_in_search: the signed-in member turns "Show my stories in search engines" on
 * or off.
 * Input: should_show (null counts as off). Returns nothing.
 * Errors: insufficient_privilege when signed out (require_live_profile()) or under 16, where the
 *   switch isn't offered (works by members under 16 are never indexed).
 * Where it fits: Settings › Privacy → this → profiles.shows_stories_in_search. The story pages,
 *   sitemap and link previews follow it the next time they are read.
 */
create function public.set_shows_stories_in_search(should_show boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  member_id uuid := public.require_live_profile();
begin
  -- Under 16 the switch isn't offered: their works are never indexed (Robert, 3 Dec 2026).
  if public.age_band_of(member_id) not in ('16_to_17', '18_plus') then
    raise exception 'Search engines never list stories by members under 16'
      using errcode = 'insufficient_privilege';
  end if;
  update public.profiles set shows_stories_in_search = coalesce(should_show, false), updated_at = now()
  where profiles.id = member_id;
end;
$$;
comment on function public.set_shows_stories_in_search(boolean) is
  'The signed-in member aged 16 or over turns Show my stories in search engines on or off (INDEX-16).';
revoke execute on function public.set_shows_stories_in_search(boolean) from public, anon;
grant execute on function public.set_shows_stories_in_search(boolean) to authenticated;

-- 2. visitor_may_open_rating(): 16+ story pages open for visitors too (INDEX-16).
CREATE OR REPLACE FUNCTION "public"."visitor_may_open_rating"("story_rating" "public"."story_rating") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select public.rating_allows(story_rating)
    or (story_rating in ('16_plus', '18_plus') and (select auth.uid()) is null);
$$;

-- 3. get_chapter(): a 16+ chapter waits for a visitor's answer, as an 18+ one does (INDEX-16).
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
  -- NEWLOOK-7b (board D15): a poem rated above its book counts with its own rating.
  awaits_adult_answer := caller_id is null
    and greatest(story.rating, coalesce(chapter.own_rating, story.rating)) in ('16_plus', '18_plus')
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
    -- NEWLOOK-7b (board D15): readers see a poem's line numbers only when its writer turned them on.
    'show_line_numbers', chapter.show_line_numbers,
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

-- 4. Search follows the writer's switch; writers under 16 stay out (INDEX-16).
CREATE OR REPLACE FUNCTION "public"."story_is_searchable"("target_story_id" "uuid") RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select coalesce((
    select stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- INDEX-16: never a story by a writer under 16 (Robert, 3 Dec 2026); from 16 the writer's
      -- switch decides, off by default until 18 (Robert, 16 Dec 2026, 18:27 UTC).
      and public.story_writer_allows_search(stories.classic_author_id, stories.user_id)
    from public.stories where stories.id = target_story_id), false);
$$;

CREATE OR REPLACE FUNCTION "public"."sitemap_entries"() RETURNS TABLE("path" "text", "changed_on" "date")
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  with places as (
    -- Each open market in each of its open languages: "/ro/ro", "/ro/en".
    select listed.country_code, spoken.language_code,
      '/' || lower(listed.country_code) || '/' || spoken.language_code as prefix
    from public.website_places() as listed
    cross join unnest(listed.listed_languages) as spoken (language_code)
  )
  (
    -- Step 1: the home page and the help centre at each place, and Discover. The home page and
    -- Discover change every day.
    select places.prefix, public.romania_today() from places
    union all
    select '/discover', public.romania_today()
    union all
    select places.prefix || '/help', null::date from places
    union all
    -- Step 2: each help page a visitor there can read (in that language or in English), unless
    -- staff hid it (S1-E11-37).
    select places.prefix || '/help/' || live.entry_key, max(live.show_from)
    from places
    join public.cms_live_versions('help_page') as live
      on (live.market_code is null or live.market_code = places.country_code)
      and live.language_code in (places.language_code, 'en')
    where (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    group by places.prefix, live.entry_key
    union all
    -- Step 3: each landing page with a live version, unless staff hid it (S1-E11-38).
    select places.prefix || '/c/' || pages.slug, live.show_from
    from places
    cross join public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.archived_at is null and live.id is not null
      and (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    union all
    -- Step 4: public stories: published once, public, for everyone (not a class's), readable on
    -- the web, not deleted and not hidden by a moderator. Every rating alike (S1-E11-36).
    select '/s/' || stories.slug, coalesce(stories.last_chapter_published_at, stories.first_published_at)::date
    from public.stories
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- INDEX-16: every rating, Young Adult and Adult included (Robert, 16 Dec 2026, 18:10 UTC),
      -- and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
      and public.story_writer_allows_search(stories.classic_author_id, stories.user_id)
      -- COUNTRY-2: a story hidden in some countries keeps its book page here; readers there see
      -- "Sorry, this book isn't available in your country" (Robert, 27 Nov 2026, 22:17 UTC).
    union all
    -- Step 5 (GROWTH-2, narrowed by GROWTH-4): each readable chapter of a public-domain classic
    -- listed in step 4. A writer's chapters stay out of search (Robert, 26 Nov 2026, 19:45 UTC:
    -- "the chapters of user generated content should not be crawlable, just the book page").
    -- 16+ and 18+ chapters show visitors no text, so they stay out too.
    select '/s/' || stories.slug || '/' || chapters.code,
      coalesce(chapters.edited_at, chapters.first_published_at)::date
    from public.stories
    join public.chapters on chapters.story_id = stories.id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and stories.rating not in ('16_plus', '18_plus')
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- COUNTRY-2: no chapter of a story hidden anywhere is listed, a classic's included.
      and cardinality(stories.hidden_in_countries) = 0
      and stories.classic_author_id is not null
      and public.chapter_is_readable(chapters.id)
    union all
    -- Step 6 (GROWTH-3): the profile of each adult who shows it to everyone and has a story in
    -- step 4 or a public reading list in step 7. Under-18s never appear here (Robert, 26 Nov
    -- 2026, 15:13 UTC: "Profile for adults").
    select '/u/' || profiles.handle, profiles.updated_at::date
    from public.profiles
    where public.profile_is_searchable(profiles.id)
      and (exists (select 1 from public.stories
                   where stories.user_id = profiles.id and public.story_is_searchable(stories.id))
           or exists (select 1 from public.reading_lists
                      where reading_lists.user_id = profiles.id
                        and public.reading_list_is_searchable(reading_lists.id)))
    union all
    -- Step 7 (GROWTH-3): each public reading list of such an adult with a listed story in it.
    select '/library/lists/' || reading_lists.id, reading_lists.updated_at::date
    from public.reading_lists
    where public.reading_list_is_searchable(reading_lists.id)
    union all
    -- Step 8 (GROWTH-3): each category's See all page, once a listed story is in it.
    select '/discover/c/' || categories.slug, public.romania_today()
    from public.categories
    where exists (select 1 from public.stories
                  where stories.category_id = categories.id and public.story_is_searchable(stories.id))
    union all
    -- Step 9 (GROWTH-4): each live thread in a staff forum or in a fully public space (Robert,
    -- 26 Nov 2026, 19:47 and 19:48 UTC: "public forum threads"; "fully public spaces can be
    -- crawlable and indexable"). Private spaces and classes never appear.
    select '/forums/' || forums.slug || '/' || forum_threads.thread_number,
      forum_threads.last_post_at::date
    from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id and forums.deleted_at is null
    where forum_threads.deleted_at is null
      and not public.is_moderated_away('forum_thread', forum_threads.id)
      and (forums.space_id is null or public.space_is_searchable(forums.space_id))
    union all
    -- Step 10 (GROWTH-4): each fully public space's own page.
    select '/spaces/' || spaces.slug, spaces.updated_at::date
    from public.spaces
    where public.space_is_searchable(spaces.id)
    union all
    -- Step 11 (GUIDES-3): the writing guides, with the Guides home, their areas and their authors.
    select listed.path, listed.changed_on from public.sitemap_guide_entries() as listed
    union all
    -- Step 12 (SEO-FIX-5): each tag page with at least tag_page_story_minimum() listed stories,
    -- under the tag as first written, so a new tag joins by itself once enough stories use it.
    select '/discover/t/' || public.url_path_segment(tags.name), public.romania_today()
    from public.tags
    where tags.status = 'approved'
      and (select count(*) from public.story_tags
           where story_tags.tag_id = tags.id and public.story_is_searchable(story_tags.story_id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 13 (SEO-FIX-5): each legal document with a live version (terms, privacy notice,
    -- community guidelines and the rest), at /legal/<document>, dated by its newest version.
    select '/legal/' || documents.slug, max(versions.published_at)::date
    from public.legal_documents as documents
    join public.legal_document_versions as versions
      on versions.document_id = documents.id and versions.published_at <= now()
    group by documents.slug
    union all
    -- Step 14 (SEO-FIX-6): each genre page for every age with at least tag_page_story_minimum()
    -- listed stories, so a genre staff add later joins by itself once enough stories use it.
    select '/discover/g/' || genres.slug, public.romania_today()
    from public.genres
    where genres.minimum_rating = 'all_ages'
      and (select count(*) from public.stories
           where stories.genre_slugs @> array[genres.slug] and public.story_is_searchable(stories.id))
          >= public.tag_page_story_minimum()
  );
$$;

CREATE OR REPLACE FUNCTION "public"."get_link_preview"("story_slug" "text", "chapter_code" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
    'rating', story.rating,
    'language_code', story.language_code,
    'hides_text', story.rating in ('16_plus', '18_plus'),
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
        'handle', case when story.classic_author_id is null then profiles.handle end)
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

comment on function public.visitor_may_open_rating(public.story_rating) is
  'Internal: rating_allows(), plus 16+ and 18+ story pages for visitors who aren''t logged in (CALM-9m, INDEX-16).';
comment on function public.story_is_searchable(uuid) is
  'Internal: a story whose book page search engines may list: published, public, web, not moderated, by a classic or a writer aged 16 or over whose search switch is on; a country block keeps only its chapters out (GROWTH-3, COUNTRY-2, INDEX-16).';

-- 5. my_privacy_settings(): as in HERO-2, plus the search switch (INDEX-16).
CREATE OR REPLACE FUNCTION "public"."my_privacy_settings"() RETURNS "jsonb"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select jsonb_build_object(
    'profile_audience', public.profile_audience_of(profiles),
    'library_audience', profiles.library_visible_to,
    'shows_online_status', profiles.shows_online_status,
    'message_audience', public.message_audience_of(profiles),
    'is_under_18', public.message_age_group(profiles) <> 'adult',
    'suggest_me', coalesce(public.suggests_me(profiles.id), false),
    'parent_spotlight', case
      when public.age_band_of(profiles.id) <> '13_to_15' then 'not_needed'
      when public.has_spotlight_consent(profiles.id) then 'agreed'
      when exists (select 1 from public.parental_consents
                   where parental_consents.user_id = profiles.id and parental_consents.status = 'agreed'
                     and parental_consents.spotlight_requested_at is not null
                     and parental_consents.spotlight_requested_at
                         > coalesce(parental_consents.spotlight_withdrawn_at, '-infinity')) then 'asked'
      else 'none'
    end,
    'can_ask_parent', public.age_band_of(profiles.id) = '13_to_15' and public.has_parental_consent(profiles.id),
    'shows_reader_level', profiles.shows_reader_level,
    -- MUST-1b: whether the browser asks "Post anyway?" before sending what looks like contact details.
    'checks_personal_details', public.checks_personal_details_of(profiles),
    -- S1-E15-06: "Suggestions from my reading".
    'suggests_from_reading', coalesce(public.suggests_from_reading_of(profiles.id), false),
    -- HERO-2: "Show me in Writing right now" (false under 18, where it isn't offered).
    'shows_in_writing_now', coalesce(public.shows_in_writing_now_of(profiles.id), false),
    -- INDEX-16: "Show my stories in search engines", offered from 16 (off until chosen to 17).
    'can_show_stories_in_search', public.age_band_of(profiles.id) in ('16_to_17', '18_plus'),
    'shows_stories_in_search', public.story_writer_allows_search(null, profiles.id))
  from public.profiles where profiles.id = public.require_live_profile();
$$;

comment on function public.my_privacy_settings() is
  'The signed-in member''s privacy settings, with Suggest me, the parent''s separate yes, the reading level switch, the personal details heads-up, Suggestions from my reading, Show me in Writing right now and Show my stories in search engines (S1-E13-01, S1-E5-11, S1-E2-03b, G7a, MUST-1b, S1-E15-06, HERO-2, INDEX-16).';
