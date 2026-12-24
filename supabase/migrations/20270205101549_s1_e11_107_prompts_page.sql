/*
 * Migration: the page of every writing prompt and its stories, /prompts (S1-E11-107; epic S1-E11).
 * Database group 1: functions only. No table changes.
 *
 * Why: Robert, 24 Dec 2026, 13:12 UTC: "they should create a specific area where people can see all
 * the stories that were part of this prompt thing." The Writers' hub shows this week's prompt to
 * members; the page shows every prompt that has started, to visitors too.
 * What changes:
 *   1. stories_by_prompt() answers for many prompts at once, and prompt_story_ids() (S1-E11-105) now
 *      asks it, so one place still decides which stories a reader may see.
 *   2. open_campaign_slug() is the one rule for the link to a campaign's page; hub_writing_prompts()
 *      (S1-E11-104) uses it and answers as before.
 *   3. prompts_page() gives the page its prompts, each with its stories.
 *   4. The sitemap lists /prompts once a prompt has started.
 * Personal data: none new; the story cards are the ones of every public list. Who calls the
 * functions: src/features/hub/api/promptsPage.ts and server/start-data.ts.
 * Tests: 689-prompts-page.test.sql.
 */

-- 1. The stories of several prompts ---------------------------------------------------------------

/**
 * stories_by_prompt: which stories written from these prompts this reader may see. The list check
 * runs once for all of them, because the page shows every prompt and asking for each one apart
 * would make it slower every week.
 *
 * @param prompt_ids - the prompts
 * @returns one row for each story, with its prompt, in no order: published and public, not deleted,
 *   removed, hidden or restricted by moderators, not above the reader's rating (CLAUDE.md rule 18),
 *   not across a block (rule 6) and not hidden in the reader's country (COUNTRY-1). A story in
 *   several languages is there once, in this reader's edition.
 * Errors: none. Who calls it: prompt_story_ids() and prompts_page(). What it calls:
 *   listed_story_ids(), the check behind every public list.
 */
create function public.stories_by_prompt(prompt_ids uuid[])
returns table (prompt_id uuid, story_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(stories.writing_prompt_id, written.writing_prompt_id), stories.id
  from public.listed_story_ids('new', null, null, null, null, null, array(
    select started.id from public.stories as started where started.writing_prompt_id = any (prompt_ids)
    union
    -- The other languages of those stories, because the list shows the reader's own edition.
    select editions.id from public.stories as editions
    join public.stories as original on original.id = editions.edition_of_story_id
    where original.writing_prompt_id = any (prompt_ids))) as listed
  join public.stories on stories.id = listed.story_id
  -- Another language of a story carries the story's prompt.
  left join public.stories as written on written.id = stories.edition_of_story_id;
$$;
comment on function public.stories_by_prompt(uuid[]) is
  'Internal: which stories written from these prompts this reader may see, by the rules of every public list (S1-E11-107).';
revoke all on function public.stories_by_prompt(uuid[]) from public, anon, authenticated;

/**
 * prompt_story_ids: the stories written from one prompt that this reader may see (S1-E11-105). Since
 * S1-E11-107 it asks stories_by_prompt(); its answer is the same.
 *
 * @param target_prompt_id - the prompt
 * @returns story IDs in no order
 * Errors: none. Who calls it: prompt_stories().
 */
create or replace function public.prompt_story_ids(target_prompt_id uuid)
returns table (story_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select found.story_id from public.stories_by_prompt(array[target_prompt_id]) as found;
$$;

-- 2. The link to a campaign's page ----------------------------------------------------------------

/**
 * open_campaign_slug: a campaign's page, only while visitors can open it.
 *
 * @param wanted_slug - the page staff picked for the campaign, or null
 * @returns the same slug while its page is live, else null (none picked, a draft, archived, or taken
 *   down on its last day)
 * Errors: none. Who calls it: hub_writing_prompts() and prompts_page().
 */
create function public.open_campaign_slug(wanted_slug text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select pages.slug from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = wanted_slug and pages.archived_at is null and live.id is not null
    and (live.take_down_on is null or live.take_down_on > public.romania_today());
$$;
comment on function public.open_campaign_slug(text) is
  'Internal: a campaign prompt''s landing page, only while visitors can open it (S1-E11-107).';
revoke all on function public.open_campaign_slug(text) from public, anon, authenticated;

/**
 * hub_writing_prompts: as S1-E11-104 wrote it; the link to the campaign's page now comes from
 * open_campaign_slug(). Its answer is the same.
 */
create or replace function public.hub_writing_prompts(wanted_language text default 'en',
  wanted_prompt_id uuid default null)
returns table (
  prompt_id uuid,
  prompt_kind text,
  words text,
  words_language text,
  tag_name text,
  starts_on date,
  ends_on date,
  is_current boolean,
  writer_count integer,
  campaign_slug text
)
language sql
stable
security definer
set search_path = ''
as $$
  with weekly as (
    -- Step 1: the weekly prompts, exactly the ones the apps show.
    select listed.prompt_id as id, listed.ends_on, listed.is_current, listed.writer_count
    from public.writers_hub_prompts() as listed
  ),
  shown as (
    select weekly.id, weekly.ends_on, weekly.is_current, weekly.writer_count from weekly
    union all
    -- Step 2: the campaign prompt that runs today, and the prompt a link asks for.
    select writing_prompts.id, last_day.ends_on, public.romania_today() <= last_day.ends_on,
      (select count(distinct stories.user_id)::integer from public.stories
        where stories.writing_prompt_id = writing_prompts.id and stories.deleted_at is null)
    from public.writing_prompts
    cross join lateral (
      select coalesce(writing_prompts.ends_on, writing_prompts.starts_on + 6) as ends_on) as last_day
    where (select auth.uid()) is not null
      and writing_prompts.deleted_at is null
      and writing_prompts.starts_on <= public.romania_today()
      and ((writing_prompts.prompt_kind = 'campaign' and public.romania_today() <= writing_prompts.ends_on)
        or writing_prompts.id = wanted_prompt_id)
      and writing_prompts.id not in (select weekly.id from weekly)
  )
  -- Step 3: the reader's own words, or the English ones.
  select prompts.id, prompts.prompt_kind,
    coalesce(own.words, prompts.prompt_en),
    case when own.words is null then 'en' else wanted_language end,
    coalesce(prompts.tag_names ->> wanted_language, prompts.tag_names ->> 'en'),
    prompts.starts_on, shown.ends_on, shown.is_current, shown.writer_count,
    -- Step 4: the link to the page only while the page is there to open.
    public.open_campaign_slug(prompts.campaign_slug)
  from shown
  join public.writing_prompts as prompts on prompts.id = shown.id
  cross join lateral (select case when wanted_language = 'ro' then prompts.prompt_ro
    else prompts.other_words ->> wanted_language end as words) as own
  order by prompts.prompt_kind desc, prompts.starts_on desc;
$$;

-- 3. The page ------------------------------------------------------------------------------------

/**
 * prompts_page: every writing prompt that has started, each with the stories written from it.
 *
 * @param wanted_language - the page's language ("sv"); an unknown one, or null, reads in English
 * @returns an array: this week's prompt, the campaign that runs today, then the earlier prompts of
 *   both kinds, newest first. Each has its words and the language they are in, its short name (null
 *   without one), its days, whether it runs today, the campaign's page while it is open, how many
 *   stories this reader may see ("total") and the newest 20 of them as cards ("stories"). A prompt
 *   that hasn't started, or that staff deleted, is never in it. An empty array before the first one.
 * Errors: none. Who may call it: everyone; the page is open to visitors.
 * Flow: PromptsPage → usePromptsPage → api/promptsPage.ts → this function.
 */
create function public.prompts_page(wanted_language text default 'en')
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with started as (
    -- Step 1: the prompts the site shows, with their last day.
    select prompts.*, coalesce(prompts.ends_on, prompts.starts_on + 6) as last_day,
      public.romania_today() <= coalesce(prompts.ends_on, prompts.starts_on + 6) as is_running,
      case when wanted_language = 'ro' then prompts.prompt_ro
        else prompts.other_words ->> wanted_language end as own_words
    from public.writing_prompts as prompts
    where prompts.deleted_at is null and prompts.starts_on <= public.romania_today()
  ),
  seen as (
    -- Step 2: the stories this reader may see, numbered in each prompt, the newest first.
    select found.prompt_id, found.story_id,
      row_number() over (partition by found.prompt_id
        order by stories.first_published_at desc nulls last, stories.slug) as place
    from public.stories_by_prompt(array(select started.id from started)) as found
    join public.stories on stories.id = found.story_id
  ),
  row_of_prompt as (
    -- Step 3: each prompt's number of stories and its row, at most 20 cards (CLAUDE.md rule 20).
    select seen.prompt_id, count(*) as total,
      jsonb_agg(public.story_card_json(seen.story_id) order by seen.place)
        filter (where seen.place <= 20) as cards
    from seen group by seen.prompt_id
  )
  -- Step 4: the reader's own words, or the English ones; what runs today first, weekly before campaign.
  select coalesce(jsonb_agg(jsonb_build_object(
      'prompt_id', started.id,
      'prompt_kind', started.prompt_kind,
      'words', coalesce(started.own_words, started.prompt_en),
      'words_language', case when started.own_words is null then 'en' else wanted_language end,
      'tag_name', coalesce(started.tag_names ->> wanted_language, started.tag_names ->> 'en'),
      'starts_on', started.starts_on,
      'ends_on', started.last_day,
      'is_current', started.is_running,
      'campaign_slug', public.open_campaign_slug(started.campaign_slug),
      'total', coalesce(row_of_prompt.total, 0),
      'stories', coalesce(row_of_prompt.cards, '[]'::jsonb))
    order by started.is_running desc,
      case when started.is_running and started.prompt_kind = 'weekly' then 0 else 1 end,
      started.starts_on desc, started.prompt_kind desc), '[]'::jsonb)
  from started left join row_of_prompt on row_of_prompt.prompt_id = started.id;
$$;
comment on function public.prompts_page(text) is
  'Every writing prompt that has started, with the stories this reader may see, for the page /prompts (S1-E11-107).';
revoke all on function public.prompts_page(text) from public;
grant execute on function public.prompts_page(text) to anon, authenticated;

-- 4. The sitemap ----------------------------------------------------------------------------------

/**
 * sitemap_entries: every address search engines may list, with the day it last changed. The same
 * rules as before (S1-E18-21); step 17 adds the page of every writing prompt.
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
    union all
    -- Step 17 (S1-E11-107): the page of every writing prompt, once a prompt has started. It changes
    -- when a new prompt starts.
    select '/prompts', max(prompts.starts_on)
    from public.writing_prompts as prompts
    where prompts.deleted_at is null and prompts.starts_on <= public.romania_today()
    having count(*) > 0
  );
$$;
