/*
 * Migration: an anthem's kind and country, so an official national anthem can show its
 * country's flag (story ANTHEM-FLAGS-1; Robert, 16 Dec 2026, 19:39 UTC: "the flag of the country
 * on them, but only for the official national anthems"; boards B24 and B24b, canvas
 * V1797450191-ce44).
 *
 * Who calls it: Supabase applies it on main. Who writes the columns: the classics loader
 * (scripts/classics/load-classic.sql, Step 3e, from the pack's "anthem_kind" and "flag_country").
 * Who reads them: story_classic_author(), which every card, the story page and the reader
 * already call, so DrawnCover and the story page get the flag without a new request.
 *
 * What it does:
 *   1. classic_works.anthem_kind: national_official, regional, town or historic; null for every
 *      work that isn't an anthem.
 *   2. classic_works.flag_country: the country as an ISO 3166 code (two capital letters).
 *   3. story_classic_author() adds anthem_kind, and anthem_flag: the country code, only for an
 *      official national anthem. Regional, town and historic anthems never get a flag (B24b).
 *      Whether a flag file exists is the website's list (public/flags), so a country without a
 *      file draws the ordinary cover, never a guessed flag.
 *   4. link_card_story_details() sends the anthem's country in the cover, so a link preview
 *      draws the cover in the flag's colour too (DESIGN, 16 Dec 2026, 20:37 UTC).
 * The flag files are kept in our own static files (public/flags), never hotlinked from Wikimedia
 * Commons; their source and licence are in public/flags/credits.json.
 * Safe to run twice: add column if not exists, and the function is replaced.
 */

-- Step 1: the two columns, both optional.
alter table public.classic_works
  add column if not exists anthem_kind text
    constraint classic_works_anthem_kind_check
    check (anthem_kind in ('national_official', 'regional', 'town', 'historic')),
  add column if not exists flag_country text
    constraint classic_works_flag_country_check check (flag_country ~ '^[A-Z]{2}$');

comment on column public.classic_works.anthem_kind is
  'For an anthem: national_official, regional, town or historic; null for any other work. Only national_official shows a flag (ANTHEM-FLAGS-1, Robert, 16 Dec 2026).';
comment on column public.classic_works.flag_country is
  'For an anthem: its country as an ISO 3166 code, the flag drawn on an official national anthem (ANTHEM-FLAGS-1).';

/**
 * story_classic_author: a classic's real author and its source, for cards, the story page and
 * the reader (S1-E5-06, S1-E11-16).
 *
 * Inputs: target_story_id.
 * Returns: {name, died_year, source_title, source_url, translator_name, first_published_year,
 *   anthem_kind, anthem_flag}, or null for a writer's own story. anthem_flag is the country code
 *   for an official national anthem only (ANTHEM-FLAGS-1).
 * Errors: none.
 */
create or replace function public.story_classic_author(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('name', classic_authors.name, 'died_year', classic_authors.died_year,
    'source_title', works.source_title, 'source_url', works.source_url,
    'translator_name', works.translator_name,
    'first_published_year', stories.first_published_year,
    -- ANTHEM-FLAGS-1: only an official national anthem carries its flag.
    'anthem_kind', works.anthem_kind,
    'anthem_flag', case when works.anthem_kind = 'national_official' then works.flag_country end,
    -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, boards B09, B21, B24): the author card's
    -- "N classics in the library": this author's published works, one indexed count.
    'classics_count', (select count(*) from public.stories as same_author
      where same_author.classic_author_id = stories.classic_author_id
        and same_author.deleted_at is null and same_author.first_published_at is not null))
  from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  left join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;

comment on function public.story_classic_author(uuid) is
  'Internal: a classic''s real author {name, died_year, source, first_published_year, anthem_kind, anthem_flag, classics_count}, or null (S1-E5-06; ANTHEM-FLAGS-1).';

/* ---------- 4. Link preview cards follow the flag's colour ---------- */

/**
 * link_card_story_details: unchanged from LINKCARDS-FIT except the cover's anthem_flag, the
 * country code of an official national anthem (null for every other story), which the link-cards
 * function turns into the same cover colour the site draws (server/anthem-cover-colours.ts).
 * Grants and comment stay as they were.
 */
create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql
stable
security definer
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
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    'opening', case when story.classic_author_id is not null then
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
      'plain', story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;
