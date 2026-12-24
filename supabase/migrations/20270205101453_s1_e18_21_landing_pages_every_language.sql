/**
 * Landing pages, such as About us, can hold every language of the site (story S1-E18-21; Robert,
 * 24 Dec 2026, 01:44 UTC: "I actually want the languages to go out as soon as possible").
 *
 * Until now a landing page had two languages, Romanian and English, so a reader in any other language
 * got the page's English words under a menu in their own language.
 * What changes:
 *   1. A page may also hold words in any other language the site knows (interface_language_codes()),
 *      beside "ro" and "en" in each block and in the search fields. Any other code is refused.
 *   2. Each version knows in which languages it is complete (landing_page_versions.languages). A page
 *      with one text missing is not complete, and its readers get the whole English page (LOCALISE-2).
 *   3. landing_page() hands a reader their own language when it is complete and open, and never sends
 *      the others, so the page doesn't grow with each language.
 *   4. The sitemap lists a page only in the languages it is complete in.
 * Romanian and English are still both needed to publish, and their checks are exactly the ones they
 * were. The other languages reuse those checks: their words are put in the Romanian place and
 * checked against the English ones, so a new kind of block needs no second set of rules.
 * Opening one more language needs no migration for these pages: only its words.
 * Personal data: none. Policies: none change; the new column is read under the table's own policy.
 */

-- 1. The languages a page's words are in ----------------------------------------------------------

/**
 * landing_words_places: everything in a page that holds words by language: each block, and the
 * search fields.
 *
 * @param content - a version's content
 * @returns the place's path ("blocks.0", "search") and the object; a block that isn't an object is
 *   left out
 * Errors: none. Who calls it: the functions below.
 */
create function public.landing_words_places(content jsonb)
returns table (path text, holder jsonb)
language sql
immutable
set search_path = ''
as $$
  select 'blocks.' || (blocks.place - 1), blocks.block
  from jsonb_array_elements(public.landing_json_list(content -> 'blocks'))
    with ordinality as blocks (block, place)
  where jsonb_typeof(blocks.block) = 'object'
  union all
  select 'search', content -> 'search' where jsonb_typeof(content -> 'search') = 'object';
$$;
comment on function public.landing_words_places(jsonb) is
  'Internal: the places of a landing page that hold words by language: its blocks and its search fields (S1-E18-21).';
revoke all on function public.landing_words_places(jsonb) from public;

/**
 * landing_unknown_languages: what a page holds under a language the site doesn't know, or not as a
 * group of words.
 *
 * @param content - a version's content
 * @returns the paths, such as "blocks.2.xx"; empty when every language is known
 * Errors: none. Who calls it: the trigger set_landing_page_languages().
 */
create function public.landing_unknown_languages(content jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(places.path || '.' || held.key order by places.path, held.key), '{}')
  from public.landing_words_places(content) as places
  cross join lateral jsonb_each(places.holder) as held (key, value)
  where held.key not in ('ro', 'en')
    and case when held.key = any (public.interface_language_codes())
          -- A known language must hold a group of words.
          then jsonb_typeof(held.value) <> 'object'
          -- Anything else that looks like a language code and holds a group of words.
          else jsonb_typeof(held.value) = 'object' and held.key ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'
        end;
$$;
comment on function public.landing_unknown_languages(jsonb) is
  'Internal: the places of a landing page that hold a language the site doesn''t know (S1-E18-21).';
revoke all on function public.landing_unknown_languages(jsonb) from public;

/**
 * landing_missing_words: the texts the English page has and another language doesn't.
 *
 * The search fields don't count: an empty one uses the page's own title and introduction, in every
 * language (S1-E11-38).
 *
 * @param content - a version's content
 * @param wanted_language - the language to look at ("sv")
 * @returns the paths of the missing texts, such as "blocks.0.sv.title" or "blocks.4.sv.items.2";
 *   empty when every text is there
 * Errors: none. Who calls it: landing_language_problems() and landing_complete_languages().
 */
create function public.landing_missing_words(content jsonb, wanted_language text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  with english as (
    select places.path, places.holder, field.key, field.value
    from public.landing_words_places(content) as places
    cross join lateral jsonb_each(
      case when jsonb_typeof(places.holder -> 'en') = 'object' then places.holder -> 'en' else '{}' end
    ) as field (key, value)
    where places.path <> 'search'
  )
  select coalesce(array_agg(missing.path order by missing.path), '{}')
  from (
    -- Step 1: the single texts: a title, a paragraph, a button.
    select english.path || '.' || wanted_language || '.' || english.key as path
    from english
    where jsonb_typeof(english.value) = 'string'
      and btrim(english.value #>> '{}') <> ''
      and btrim(coalesce(english.holder #>> array[wanted_language, english.key], '')) = ''
    union
    -- Step 2: the lists: questions with their answers, cards and steps.
    select english.path || '.' || wanted_language || '.' || english.key || '.' || (items.place - 1)
    from english
    cross join lateral jsonb_array_elements(public.landing_json_list(english.value))
      with ordinality as items (item, place)
    cross join lateral jsonb_each_text(
      case when jsonb_typeof(items.item) = 'object' then items.item else '{}' end
    ) as part (key, words)
    where btrim(coalesce(part.words, '')) <> ''
      and btrim(coalesce(english.holder
            #>> array[wanted_language, english.key, (items.place - 1)::text, part.key], '')) = ''
  ) as missing;
$$;
comment on function public.landing_missing_words(jsonb, text) is
  'Internal: the texts a landing page has in English and not in one other language (S1-E18-21; LOCALISE-2).';
revoke all on function public.landing_missing_words(jsonb, text) from public;

/**
 * landing_content_beside_english: a page with one language's words in the Romanian place, so the
 * checks written for Romanian and English check that language against English.
 *
 * @param content - a version's content
 * @param wanted_language - the language to put there
 * @returns the content with only "en" and "ro" in each block and in the search fields
 * Errors: none. Who calls it: landing_language_problems().
 */
create function public.landing_content_beside_english(content jsonb, wanted_language text)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select content
    || jsonb_build_object('blocks', coalesce((
      select jsonb_agg(
        case when jsonb_typeof(blocks.block) = 'object'
          then (blocks.block - public.interface_language_codes()) || jsonb_build_object(
            'en', blocks.block -> 'en', 'ro', coalesce(blocks.block -> wanted_language, '{}'))
          else blocks.block end
        order by blocks.place)
      from jsonb_array_elements(public.landing_json_list(content -> 'blocks'))
        with ordinality as blocks (block, place)
    ), '[]'))
    || case when jsonb_typeof(content -> 'search') = 'object'
      then jsonb_build_object('search', ((content -> 'search') - public.interface_language_codes())
        || jsonb_build_object('en', content -> 'search' -> 'en',
             'ro', coalesce(content -> 'search' -> wanted_language, '{}')))
      else '{}' end;
$$;
comment on function public.landing_content_beside_english(jsonb, text) is
  'Internal: a landing page with one language''s words where Romanian''s are, for the shared checks (S1-E18-21).';
revoke all on function public.landing_content_beside_english(jsonb, text) from public;

-- 2. What stops a page from being published -------------------------------------------------------

-- The checks for Romanian and English keep their code and get a name that says so.
alter function public.landing_page_problems(text, jsonb) rename to landing_two_language_problems;
comment on function public.landing_two_language_problems(text, jsonb) is
  'Internal: what stops a landing page from being published in Romanian and English (S1-E11-14 criterion 9; search fields S1-E11-38; renamed by S1-E18-21).';
revoke all on function public.landing_two_language_problems(text, jsonb) from public, authenticated;

/**
 * landing_language_problems: what is wrong with a page's words in one language besides Romanian and
 * English.
 *
 * @param content - a version's content
 * @param wanted_language - the language ("sv")
 * @returns "path:problem" for each, with the language in the path ("blocks.0.sv.title:too_long",
 *   "blocks.3.sv.entries:wrong_number"). While texts are missing the language isn't shown to anyone,
 *   so only a text that is too long or not a text counts; once all are there, every check does.
 * Errors: none. Who calls it: landing_page_problems() and landing_complete_languages().
 */
create function public.landing_language_problems(content jsonb, wanted_language text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  with checked as (
    select unnest(public.landing_two_language_problems('information',
      public.landing_content_beside_english(content, wanted_language))) as problem
  ),
  named as (
    -- Step 1: name the language, in a text's path ("blocks.0.ro.title") and in a list's
    -- ("blocks.3.entries"). A problem the page has without this language isn't this language's.
    select case
        when checked.problem ~ '^(blocks\.\d+|search)\.ro\.'
          then regexp_replace(checked.problem, '^(blocks\.\d+|search)\.ro\.', '\1.' || wanted_language || '.')
        else regexp_replace(checked.problem, '^(blocks\.\d+)', '\1.' || wanted_language)
      end as problem
    from checked
    where checked.problem ~ '^(blocks\.\d+|search)\.ro\.'
      or (checked.problem ~ '^blocks\.\d+' and checked.problem !~ '^blocks\.\d+\.en\.'
          and not checked.problem = any (public.landing_two_language_problems('information',
            public.landing_content_beside_english(content, 'ro'))))
  )
  -- Step 2: a language that isn't finished yet may wait with its missing texts.
  select coalesce(array_agg(named.problem), '{}')
  from named
  where cardinality(public.landing_missing_words(content, wanted_language)) = 0
    or named.problem ~ ':(too_long|invalid)$';
$$;
comment on function public.landing_language_problems(jsonb, text) is
  'Internal: what is wrong with a landing page''s words in one language besides Romanian and English (S1-E18-21).';
revoke all on function public.landing_language_problems(jsonb, text) from public;

/**
 * landing_other_languages: the languages a page holds words in, besides Romanian and English.
 *
 * @param content - a version's content
 * @returns the codes, in the site's own order
 * Errors: none. Who calls it: landing_page_problems() and landing_complete_languages().
 */
create function public.landing_other_languages(content jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(known.code order by known.place), '{}')
  from unnest(public.interface_language_codes()) with ordinality as known (code, place)
  where known.code not in ('ro', 'en')
    and exists (select 1 from public.landing_words_places(content) as places
                where places.holder ? known.code);
$$;
comment on function public.landing_other_languages(jsonb) is
  'Internal: the languages a landing page holds words in besides Romanian and English (S1-E18-21).';
revoke all on function public.landing_other_languages(jsonb) from public;

/**
 * landing_page_problems: everything that stops a page from being published: the checks for Romanian
 * and English, then each other language's.
 *
 * @param page_type - contest, campaign or information
 * @param content - the version's content
 * @returns "path:problem" for each problem, empty when the page can go live
 * Errors: none. Who calls it: admin_publish_landing_page() and the database tests.
 */
create function public.landing_page_problems(page_type text, content jsonb)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select public.landing_two_language_problems(page_type, content) || coalesce((
    select array_agg(own.problem)
    from unnest(public.landing_other_languages(content)) as others (code)
    cross join lateral unnest(public.landing_language_problems(content, others.code)) as own (problem)
  ), '{}');
$$;
comment on function public.landing_page_problems(text, jsonb) is
  'What stops a landing page version from being published, in every language it has (S1-E11-14 criterion 9; S1-E18-21).';
revoke all on function public.landing_page_problems(text, jsonb) from public;
grant execute on function public.landing_page_problems(text, jsonb) to authenticated;

-- 3. Each version knows the languages it is complete in --------------------------------------------

/**
 * landing_complete_languages: the languages a page can be read in from start to end.
 *
 * @param content - a version's content
 * @returns English and Romanian, which publishing needs, then every other language with no text
 *   missing and nothing wrong
 * Errors: none. Who calls it: the trigger below.
 */
create function public.landing_complete_languages(content jsonb)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array['en', 'ro'] || coalesce((
    select array_agg(others.code order by others.place)
    from unnest(public.landing_other_languages(content)) with ordinality as others (code, place)
    where cardinality(public.landing_missing_words(content, others.code)) = 0
      and cardinality(public.landing_language_problems(content, others.code)) = 0
  ), '{}');
$$;
comment on function public.landing_complete_languages(jsonb) is
  'Internal: the languages a landing page is complete in, English and Romanian first (S1-E18-21).';
revoke all on function public.landing_complete_languages(jsonb) from public;

-- Every version so far has Romanian and English only, which is the default, so no row changes.
alter table public.landing_page_versions
  add column languages text[] not null default array['en', 'ro'];
comment on column public.landing_page_versions.languages is
  'The languages this version is complete in; a reader in any other gets the English page. Worked out by a trigger, never sent by a client (S1-E18-21).';

/**
 * set_landing_page_languages: the trigger that refuses a language the site doesn't know and works out
 * the complete ones, each time a version's words change.
 *
 * Why a trigger: a version changes in several ways (the editor, a restore, a copy, a migration with
 * new words), and the list must be right after each.
 * Errors: check_violation with the hint "unknown_language".
 */
create function public.set_landing_page_languages()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: only the languages the site knows.
  if cardinality(public.landing_unknown_languages(new.content)) > 0 then
    raise exception 'The page has words in a language the site doesn''t have.'
      using errcode = 'check_violation', hint = 'unknown_language';
  end if;
  -- Step 2: the ones a reader can have.
  new.languages := public.landing_complete_languages(new.content);
  return new;
end;
$$;
comment on function public.set_landing_page_languages() is
  'Trigger: refuses an unknown language and keeps landing_page_versions.languages right (S1-E18-21).';
revoke all on function public.set_landing_page_languages() from public;

-- "languages" is in the list too, so nothing can write that column past the trigger.
create trigger landing_page_versions_set_languages
  before insert or update of content, languages on public.landing_page_versions
  for each row execute function public.set_landing_page_languages();

-- 4. What a visitor reads -------------------------------------------------------------------------

/**
 * landing_content_in: a page's content with only some of its languages.
 *
 * @param content - a version's content
 * @param kept_languages - the languages to keep
 * @returns the content without the other languages' words
 * Errors: none. Who calls it: landing_page().
 */
create function public.landing_content_in(content jsonb, kept_languages text[])
returns jsonb
language sql
immutable
set search_path = ''
as $$
  with dropped as (
    select array(select unnest(public.interface_language_codes())
                 except select unnest(kept_languages)) as codes
  )
  select case
    -- Nothing to leave out: the content goes as it is.
    when public.landing_other_languages(content) <@ kept_languages then content
    else content
      || jsonb_build_object('blocks', (
        select coalesce(jsonb_agg(case when jsonb_typeof(blocks.block) = 'object'
                 then blocks.block - dropped.codes else blocks.block end order by blocks.place), '[]')
        from jsonb_array_elements(public.landing_json_list(content -> 'blocks'))
          with ordinality as blocks (block, place)))
      || case when jsonb_typeof(content -> 'search') = 'object'
           then jsonb_build_object('search', (content -> 'search') - dropped.codes) else '{}' end
  end
  from dropped;
$$;
comment on function public.landing_content_in(jsonb, text[]) is
  'Internal: a landing page''s content with only the named languages'' words (S1-E18-21).';
revoke all on function public.landing_content_in(jsonb, text[]) from public;

/**
 * landing_open_languages: of the languages a page is complete in, the ones staff have opened.
 *
 * @param complete_languages - landing_page_versions.languages
 * @returns English and Romanian, and each other one that is open, in the same order
 * Errors: none. Who calls it: landing_page().
 */
create function public.landing_open_languages(complete_languages text[])
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(complete.code order by complete.place), '{}')
  from unnest(complete_languages) with ordinality as complete (code, place)
  where complete.code in ('en', 'ro')
    or exists (select 1 from public.languages
               where languages.code = complete.code and languages.is_interface
                 and languages.status = 'open');
$$;
comment on function public.landing_open_languages(text[]) is
  'Internal: the open languages among those a landing page is complete in (S1-E18-21).';
revoke all on function public.landing_open_languages(text[]) from public;

/**
 * landing_page: the public read of /c/<slug>, now with the reader's language.
 *
 * @param page_slug - the page's name
 * @param wanted_language - the reader's language; left out for Romanian and English, which every
 *   answer holds
 * @returns the live version as before, or null when there is none. "languages" says which languages
 *   the page can be read in today; the words of the wanted one are there only when it is in that list.
 * Errors: none. Who may call it: everybody, signed in or not. It never shows a draft.
 * Where it fits: usePublicLandingPage() and server/landing-preview.ts call it.
 */
drop function public.landing_page(text);
create function public.landing_page(page_slug text, wanted_language text default null)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'slug', pages.slug,
    'type', pages.page_type,
    'state', case when live.take_down_on is not null and live.take_down_on <= public.romania_today()
                  then 'ended' else 'live' end,
    'show_from', live.show_from,
    'take_down_on', live.take_down_on,
    -- S1-E18-21: the languages it can be read in, and the words of the reader's own.
    'languages', to_jsonb(readable.languages),
    'content', public.landing_content_in(live.content, array['en', 'ro']
      || case when wanted_language = any (readable.languages) then array[wanted_language]
              else '{}'::text[] end),
    -- Part a2a: the pictures visitors may see, and each Featured stories block's story cards.
    'pictures', public.landing_page_pictures(live.content),
    'featured', public.landing_featured_cards(live.content),
    -- Part a2b: the Remind me block's state for this reader (null when the page has none).
    'reminder', public.landing_reminder_json(pages.id, live.content),
    -- Contests part b2b: the published results (null until then, or on a page without a contest).
    'results', public.contest_results_json(pages.id, live.content))
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral (select public.landing_open_languages(live.languages) as languages) as readable
  where pages.slug = lower(btrim(page_slug)) and pages.archived_at is null and live.id is not null;
$$;
comment on function public.landing_page(text, text) is
  'The public read of a landing page at /c/<slug>: live or ended, never a draft, with the words of the reader''s language when the page is complete in it (S1-E11-14, S1-E18-21).';
revoke all on function public.landing_page(text, text) from public;
grant execute on function public.landing_page(text, text) to anon, authenticated;

-- 5. The sitemap ----------------------------------------------------------------------------------

/**
 * sitemap_entries: every address search engines may list, with the day it last changed. The same
 * rules as before; step 3 lists a landing page only in the languages it is complete in, because in
 * any other its address shows the English words and names the English address (S1-E18-02).
 *
 * @returns path and changed_on
 * Errors: none. Who calls it: refresh_sitemap_rows() every hour, and the database tests.
 */
create or replace function public.sitemap_entries()
returns table (path text, changed_on date)
language sql
stable
security definer
set search_path = ''
as $$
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
      -- S1-E18-21: only at the addresses of the languages the page is complete in.
      and places.language_code = any (live.languages)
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
    union all
    -- Step 15 (MOODS-3): each mood page with at least one listed story (Robert, 17 Dec 2026:
    -- "Google lists them when Google wants").
    select '/discover/m/' || moods.slug, public.romania_today()
    from public.moods
    where exists (select 1 from public.stories
                  where stories.mood_slugs @> array[moods.slug]
                    and public.story_is_searchable(stories.id))
    union all
    -- Step 16 (SAVED-1): each saved-search page with at least one listed story.
    select saved.path, public.romania_today()
    from public.saved_search_paths() as saved
  );
$$;
