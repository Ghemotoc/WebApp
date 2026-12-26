/*
 * S1-E5-17: a page for each classic writer with three works or more (Robert, 26 Dec 2026, 10:06 UTC:
 * "We make writers' pages only if the writer has more than two works").
 *
 * AUTHOR-1a built classic_author_page() before the page existed on the website. This migration:
 * 1. says how works are counted: the different titles in each language, and the language with the
 *    most (Oscar, 26 Dec 2026). A book in Romanian, English and French has three titles but is one
 *    work, and nothing in the database links two translations of a classic;
 * 2. marks names such as "Traditional (Danish)" as collections, which get no page;
 * 3. keeps one short line per writer, written again every 10 minutes, so a book, a list of books or
 *    the sitemap knows whether a writer has a page without counting;
 * 4. gives classic_author_page() the minimum of three works and every language of its texts;
 * 5. gives story_classic_author() the page's address only when this reader finds a page there;
 * 6. lists the pages in the sitemap.
 *
 * Flow: pg_cron -> refresh_classic_author_totals() -> classic_author_totals -> the byline, the author
 * card and sitemap_entries(). A page counts for its own reader and doesn't use the lines.
 * Tested in: supabase/tests/database/702-writer-pages.test.sql and 553.
 */

/* ---------- 1. How works are counted ---------- */

/*
 * classic_author_page_minimum(): how many works a classic writer needs for a page.
 *
 * Returns: 3. Errors: none. Flow: classic_author_page() and refresh_classic_author_totals().
 */
create function public.classic_author_page_minimum()
returns integer
language sql
immutable
set search_path = ''
as $$
  select 3;
$$;
comment on function public.classic_author_page_minimum() is
  'Internal: how many works a classic writer needs for a page: more than two (Robert, 26 Dec 2026; S1-E5-17).';
revoke execute on function public.classic_author_page_minimum() from public;

/*
 * classic_works_count(): how many different works some stories are, for this reader.
 *
 * Every language edition of the stories counts in its own language, unless it is hidden in the
 * reader's country. Two editions with the same title are one work.
 * Inputs: the stories this reader may open. Returns: the number, 0 for none. Errors: none.
 * Flow: classic_author_page() only.
 */
create function public.classic_works_count(shown_story_ids uuid[])
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(max(by_language.title_count), 0)::integer
  from (
    select editions.language_code,
      count(distinct public.normalise_tag(editions.title)) as title_count
    from public.stories as shown
    join public.stories as editions
      on editions.id = shown.id
      or editions.id = shown.edition_of_story_id
      or editions.edition_of_story_id = coalesce(shown.edition_of_story_id, shown.id)
    where shown.id = any (shown_story_ids)
      and editions.deleted_at is null and editions.first_published_at is not null
      and not (coalesce((select public.viewer_country()), '') = any (editions.hidden_in_countries))
    group by editions.language_code) as by_language;
$$;
comment on function public.classic_works_count(uuid[]) is
  'Internal: how many different works these stories are: the different titles in the language that has the most (Oscar, 26 Dec 2026; S1-E5-17).';
revoke execute on function public.classic_works_count(uuid[]) from public, anon, authenticated;

/* ---------- 2. Names that stand for a tradition, not a person ---------- */

/*
 * classic_author_name_is_collection(): does this name stand for a tradition or several people?
 *
 * The names are the ones the classics loader writes: "Traditional (Danish)", "Anonymous (Arabic)",
 * "Unknown lyricist", "Hindu scripture". AUTHOR-1a marked the names that were in the library that
 * day; the books loaded since then brought new ones.
 * Input: a writer's name. Returns: true or false. Errors: none.
 * Flow: the update below and classic_authors_mark_collection().
 */
create function public.classic_author_name_is_collection(author_name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select author_name ~* '^(unknown|various|traditional|anonymous|anon\.|folk|necunoscut|anonim|diverși|popular)\M'
    or author_name ~* '\mscripture\M';
$$;
comment on function public.classic_author_name_is_collection(text) is
  'Internal: whether a classic writer''s name stands for a tradition or several people, so it gets no page (S1-E5-17).';
revoke execute on function public.classic_author_name_is_collection(text) from public;

/*
 * classic_authors_mark_collection(): trigger before a new writer is added.
 *
 * Marks a name such as "Traditional (Danish)" as a collection. Only when the row is new: staff can
 * change the mark later and it stays as they set it.
 * Returns: the row. Errors: none. Flow: the classics loader or a staff member adds a writer.
 */
create function public.classic_authors_mark_collection()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.is_collection := new.is_collection or public.classic_author_name_is_collection(new.name);
  return new;
end;
$$;
comment on function public.classic_authors_mark_collection() is
  'Trigger: marks a new classic writer whose name stands for a tradition as a collection (S1-E5-17).';
revoke execute on function public.classic_authors_mark_collection() from public;

create trigger classic_authors_mark_collection
  before insert on public.classic_authors
  for each row execute function public.classic_authors_mark_collection();

-- The names loaded since AUTHOR-1a.
update public.classic_authors set is_collection = true
where not is_collection and public.classic_author_name_is_collection(name);

/* ---------- 3. One short line per writer ---------- */

create table public.classic_author_totals (
  -- The writer. No foreign key: the lines are a copy that is written again every 10 minutes.
  author_id uuid not null,
  -- '' for every country without a line of its own; a code where some of the works are hidden.
  country_code text not null,
  -- The lowest rating a reader must be allowed to open to find enough works for a page; null when
  -- no reader does. A collection never has one.
  lowest_rating public.story_rating,
  -- The number the author card shows: the works of a writer, the books of a collection.
  shown_count integer not null check (shown_count >= 0),
  newest_work_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (author_id, country_code)
);
comment on table public.classic_author_totals is
  'kind: platform. One short line per classic writer, and one more per country where some works are hidden: whether there is a page and how many works, written again every 10 minutes (S1-E5-17).';

alter table public.classic_author_totals enable row level security;

-- Nobody reads the table itself, staff included: the functions below answer for one reader. No role
-- has a grant on it.
create policy classic_author_totals_select_nobody on public.classic_author_totals
  for select to service_role using (false);

/*
 * classic_author_total_candidates(): the lines as they should be now.
 *
 * Inputs: none. Returns: one line per writer, and one per country where a work is hidden.
 * Errors: none. Flow: refresh_classic_author_totals() only. It reads story_row_entries (S1-E5-26),
 * which already holds only stories that some reader can meet.
 */
create function public.classic_author_total_candidates()
returns table (author_id uuid, country_code text, lowest_rating public.story_rating,
  shown_count integer, newest_work_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: every classic on the site with its writer and its title in a comparable form.
  with books as materialized (
    select stories.classic_author_id as author_id, authors.is_collection, entries.language_code,
      public.normalise_tag(stories.title) as title, entries.rating, entries.hidden_in_countries,
      entries.first_published_at
    from public.story_row_entries as entries
    join public.stories on stories.id = entries.story_id
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where entries.is_classic
  ),
  -- Step 2: the places that need a line: everywhere, and each country where a book is hidden.
  places as (
    select books.author_id, '' as country_code from books
    union
    select books.author_id, hidden.country_code
    from books cross join lateral unnest(books.hidden_in_countries) as hidden (country_code)
  ),
  -- Step 3: each title once per place and language, under the lowest rating it is open at.
  titles as (
    select places.author_id, places.country_code, books.is_collection, books.language_code,
      books.title, min(books.rating) as rating, count(*) as book_count,
      max(books.first_published_at) as newest_work_at
    from places
    join books on books.author_id = places.author_id
      and not (places.country_code = any (books.hidden_in_countries))
    group by places.author_id, places.country_code, books.is_collection, books.language_code, books.title
  ),
  -- Step 4: the titles of a language in rating order, so the one that completes a page is known.
  numbered as (
    select titles.*, row_number() over (
      partition by titles.author_id, titles.country_code, titles.language_code
      order by titles.rating, titles.title) as place_in_language
    from titles
  ),
  -- Step 5: the line of each writer and place.
  counted as (
    select numbered.author_id, numbered.country_code,
      min(numbered.rating) filter (
        where numbered.place_in_language = public.classic_author_page_minimum()
          and not numbered.is_collection) as lowest_rating,
      case when bool_or(numbered.is_collection) then sum(numbered.book_count)
           else max(numbered.place_in_language) end::integer as shown_count,
      max(numbered.newest_work_at) as newest_work_at
    from numbered
    group by numbered.author_id, numbered.country_code
  )
  -- Step 6: a country where every book is hidden has a line too, so its readers get no link.
  select places.author_id, places.country_code, counted.lowest_rating,
    coalesce(counted.shown_count, 0), counted.newest_work_at
  from places
  left join counted on counted.author_id = places.author_id and counted.country_code = places.country_code;
$$;
comment on function public.classic_author_total_candidates() is
  'Internal: the lines of classic_author_totals as they should be now (S1-E5-17).';
revoke execute on function public.classic_author_total_candidates() from public, anon, authenticated;

/*
 * refresh_classic_author_totals(): brings classic_author_totals up to date.
 *
 * It writes only the lines that changed. Inputs: none. Returns: how many lines were added, changed
 * or removed. Errors: none of its own; if it fails, the old lines stay.
 * Flow: pg_cron every 10 minutes, after the story lines (refresh_story_row_entries()).
 */
create function public.refresh_classic_author_totals()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed_count integer;
  written_count integer;
begin
  -- Step 1: never two runs at once; the second one has nothing to add.
  if not pg_try_advisory_xact_lock(hashtext('refresh_classic_author_totals')) then
    return 0;
  end if;
  -- Step 2: the lines as they should be now.
  create temporary table wanted_totals on commit drop as
    select * from public.classic_author_total_candidates();
  -- Step 3: lines nobody needs any more go.
  delete from public.classic_author_totals as kept
  where not exists (select 1 from pg_temp.wanted_totals as wanted
                    where wanted.author_id = kept.author_id and wanted.country_code = kept.country_code);
  get diagnostics removed_count = row_count;
  -- Step 4: new lines come in, and a line that differs is replaced.
  insert into public.classic_author_totals as kept
    (author_id, country_code, lowest_rating, shown_count, newest_work_at)
  select wanted.* from pg_temp.wanted_totals as wanted
  on conflict (author_id, country_code) do update set
    lowest_rating = excluded.lowest_rating, shown_count = excluded.shown_count,
    newest_work_at = excluded.newest_work_at, updated_at = now()
  where (kept.lowest_rating, kept.shown_count, kept.newest_work_at)
    is distinct from (excluded.lowest_rating, excluded.shown_count, excluded.newest_work_at);
  get diagnostics written_count = row_count;
  drop table pg_temp.wanted_totals;
  return removed_count + written_count;
end;
$$;
comment on function public.refresh_classic_author_totals() is
  'Internal: writes the changed lines of classic_author_totals; pg_cron runs it every 10 minutes (S1-E5-17).';
revoke execute on function public.refresh_classic_author_totals() from public, anon, authenticated;

/*
 * classic_author_has_page(): whether this reader finds a page for a classic writer.
 *
 * One look-up in the kept lines: the line of the reader's country, else the line for everywhere, and
 * whether the reader's age allows the rating it needs (rule 18).
 * Inputs: the writer. Returns: true or false; false for a writer without a line. Errors: none.
 * Flow: story_classic_author(), so every byline and card.
 */
create function public.classic_author_has_page(target_author_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select kept.lowest_rating is not null and public.rating_allows(kept.lowest_rating)
    from public.classic_author_totals as kept
    where kept.author_id = target_author_id
      and kept.country_code in ('', coalesce(public.viewer_country(), ''))
    order by kept.country_code desc
    limit 1), false);
$$;
comment on function public.classic_author_has_page(uuid) is
  'Internal: whether this reader finds a page for a classic writer, by country and age, from the kept lines (S1-E5-17).';
revoke execute on function public.classic_author_has_page(uuid) from public, anon, authenticated;

/* ---------- 4. The page ---------- */

/*
 * classic_author_texts(): a writer's texts in every language they are written in.
 *
 * Inputs: the four texts by language. Returns: {language: {lede, hook, bio, fun_fact}}, so {} for
 * a writer without a biography. Errors: none. Flow: classic_author_page(); the website shows the
 * page's language, else English with its language marked, and a switch between the biographies.
 */
create function public.classic_author_texts(
  lede_views jsonb, hook_views jsonb, bio_views jsonb, fun_fact_views jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(by_language.language_code, by_language.texts), '{}'::jsonb)
  from (
    select lines.language_code, jsonb_object_agg(texts.field, lines.line) as texts
    from (values ('lede', lede_views), ('hook', hook_views),
                 ('bio', bio_views), ('fun_fact', fun_fact_views)) as texts (field, views)
    cross join lateral jsonb_each_text(texts.views) as lines (language_code, line)
    group by lines.language_code) as by_language;
$$;
comment on function public.classic_author_texts(jsonb, jsonb, jsonb, jsonb) is
  'Internal: a classic writer''s texts by language, {language: {lede, hook, bio, fun_fact}} (S1-E5-17).';
revoke execute on function public.classic_author_texts(jsonb, jsonb, jsonb, jsonb) from public, anon, authenticated;

-- The language of the page no longer changes the answer (every language is in it), so the older
-- function with two arguments goes. Nothing called it yet.
drop function public.classic_author_page(text, text);
drop function public.classic_author_line(jsonb, text);

/*
 * classic_author_page(): a classic writer's page as this reader sees it (AUTHOR-1a, S1-E5-17).
 *
 * Inputs: the page's address (the slug). Returns: null for an unknown address, a collection or a
 *   writer with fewer than three works open to this reader; {moved_to} for an old address; else the
 *   page: id, slug, name, years, pronoun, texts by language, sources, portrait, works_count, the
 *   kinds of the other works, the original languages, the card of the work to start with.
 * Errors: none. Flow: src/features/authors/ and server/author-head.ts.
 */
create function public.classic_author_page(author_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  author public.classic_authors;
  moved_to text;
  shown_ids uuid[];
  works_total integer;
  best_id uuid;
begin
  -- Step 1: the author by address, or the address it moved to.
  select * into author from public.classic_authors where classic_authors.slug = lower(btrim(author_slug));
  if not found then
    select classic_authors.slug into moved_to
    from public.classic_author_old_slugs as old_slugs
    join public.classic_authors on classic_authors.id = old_slugs.author_id
    where old_slugs.slug = lower(btrim(author_slug));
    return case when moved_to is not null then jsonb_build_object('moved_to', moved_to) end;
  end if;
  -- S1-E5-17: a collection ("Traditional") is not a writer, so it has no page.
  if author.is_collection then
    return null;
  end if;
  -- Step 2: the works this reader may open, one edition each (listed_stories() applies every rule).
  shown_ids := array(select listed.id
                     from public.listed_stories('classic_author', author.id::text, null, null, null) as listed);
  -- S1-E5-17 (Robert, 26 Dec 2026): a page only from three works, counted for this reader.
  works_total := public.classic_works_count(shown_ids);
  if works_total < public.classic_author_page_minimum() then
    return null;
  end if;
  -- Step 3: "Start with": staff's pick when this reader may open it, else the most read work.
  select shown.id into best_id
  from public.stories as shown
  where shown.id = any (shown_ids)
  order by (author.best_story_id in (shown.id, shown.edition_of_story_id)) is true desc,
           public.story_read_total(shown.id) desc, shown.title
  limit 1;
  -- Step 4: the page.
  return jsonb_build_object(
    -- The key of the list of works, browse_stories('classic_author', id). An author isn't a member,
    -- so this is no user ID.
    'id', author.id,
    'slug', author.slug,
    'name', author.name,
    'birth_year', author.birth_year,
    'died_year', author.died_year,
    'pronoun', author.pronoun,
    'texts', public.classic_author_texts(
      author.lede_views, author.hook_views, author.bio_views, author.fun_fact_views),
    'source_links', author.source_links,
    'wikidata_id', author.wikidata_id,
    'portrait', case
      when author.portrait_path is not null and author.died_year is not null
           and public.picture_is_visible('author-portraits', author.portrait_path)
      then jsonb_build_object('path', author.portrait_path, 'credit', author.portrait_credit,
             'licence', author.portrait_licence, 'source_url', author.portrait_source_url) end,
    'works_count', works_total,
    -- The kinds of the other works: the page's grid leaves out the one under "Start here".
    'kinds', (
      select coalesce(jsonb_agg(jsonb_build_object('kind', groups.kind_group, 'count', groups.total)
                                order by array_position(
                                  array['novel', 'short_story', 'fairy_tale', 'poem', 'play', 'essay', 'anthem'],
                                  groups.kind_group)), '[]'::jsonb)
      from (select public.classic_work_kind_group(coalesce(shown.edition_of_story_id, shown.id)) as kind_group,
                   count(*) as total
            from public.stories as shown where shown.id = any (shown_ids) and shown.id <> best_id
            group by 1) as groups
      where groups.kind_group is not null),
    'languages', (
      select coalesce(jsonb_agg(jsonb_build_object('code', languages.code, 'count', languages.total)
                                order by languages.total desc, languages.code), '[]'::jsonb)
      from (select works.original_language as code, count(*) as total
            from public.stories as shown
            join public.classic_works as works on works.story_id = coalesce(shown.edition_of_story_id, shown.id)
            where shown.id = any (shown_ids)
            group by works.original_language) as languages),
    'in_english', (
      select count(*) from public.stories as shown
      where shown.id = any (shown_ids)
        and exists (select 1 from public.stories as editions
                    where coalesce(editions.edition_of_story_id, editions.id)
                          = coalesce(shown.edition_of_story_id, shown.id)
                      and editions.language_code = 'en' and editions.deleted_at is null
                      and editions.first_published_at is not null)),
    'best', public.story_card_json(best_id),
    'updated_at', author.updated_at);
end;
$$;
comment on function public.classic_author_page(text) is
  'A classic writer''s page as this reader sees it; null under three works or for a collection, {moved_to} for an old address (AUTHOR-1a, S1-E5-17).';
revoke execute on function public.classic_author_page(text) from public;
grant execute on function public.classic_author_page(text) to anon, authenticated;

/* ---------- 5. The byline ---------- */

/*
 * story_classic_author(): a classic's real author. S1-E5-17: `slug` is there only when this reader
 * finds a page under it, and the count comes from the kept line.
 */
create or replace function public.story_classic_author(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('name', classic_authors.name, 'died_year', classic_authors.died_year,
    -- S1-E5-17: the address only when this reader finds a page there, so a name never links to
    -- "not found".
    'slug', case when public.classic_author_has_page(classic_authors.id) then classic_authors.slug end,
    'is_collection', classic_authors.is_collection,
    -- S1-E5-17: novel, poem, play and so on, for the line under a cover on the writer's page.
    'work_kind', public.classic_work_kind_group(coalesce(stories.edition_of_story_id, stories.id)),
    'source_title', works.source_title, 'source_url', works.source_url,
    'translator_name', works.translator_name,
    'first_published_year', stories.first_published_year,
    -- ANTHEM-FLAGS-1: only an official national anthem carries its flag.
    'anthem_kind', works.anthem_kind,
    'anthem_flag', case when works.anthem_kind = 'national_official' then works.flag_country end,
    -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, boards B09, B21, B24): the author card's
    -- "N classics in the library". S1-E5-17: read from the kept line, because counting here ran
    -- once for every row of a list; an author too new to have a line is counted.
    'classics_count', coalesce(
      (select kept.shown_count from public.classic_author_totals as kept
       where kept.author_id = classic_authors.id and kept.country_code = ''),
      (select count(*) from public.stories as same_author
       where same_author.classic_author_id = stories.classic_author_id
         and same_author.deleted_at is null and same_author.first_published_at is not null)))
  from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  left join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;
comment on function public.story_classic_author(uuid) is
  'Internal: a classic''s real author {name, died_year, slug (null without a page for this reader), is_collection, work_kind, source, first_published_year, anthem_kind, anthem_flag, classics_count}, or null (S1-E5-06; ANTHEM-FLAGS-1; AUTHOR-1a; S1-E5-17).';

/* ---------- 6. The sitemap ---------- */

/*
 * sitemap_entries(): every address search engines should know. S1-E5-17 adds step 18, the writers'
 * pages; every other step is as it was.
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
    union all
    -- Step 18 (S1-E5-17): the page of every classic writer with enough works for a visitor. Google
    -- reads mostly from the United States, so a page that is missing there is not listed.
    select '/authors/' || authors.slug, greatest(authors.updated_at, kept.newest_work_at)::date
    from public.classic_author_totals as kept
    join public.classic_authors as authors on authors.id = kept.author_id
    where kept.country_code = '' and kept.lowest_rating in ('all_ages', '13_plus')
      and not exists (
        select 1 from public.classic_author_totals as american
        where american.author_id = kept.author_id and american.country_code = 'US'
          and (american.lowest_rating is null or american.lowest_rating not in ('all_ages', '13_plus')))
  );
$$;

/* ---------- 7. Every 10 minutes, and once now ---------- */

-- Three minutes after the story lines it reads (they are written at 3, 13, 23...).
select cron.schedule('refresh-classic-author-totals', '6-59/10 * * * *', 'select public.refresh_classic_author_totals()');
select public.refresh_classic_author_totals();
