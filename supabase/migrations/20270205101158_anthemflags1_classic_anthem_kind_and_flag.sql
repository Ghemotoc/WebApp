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
    'anthem_flag', case when works.anthem_kind = 'national_official' then works.flag_country end)
  from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  left join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;

comment on function public.story_classic_author(uuid) is
  'Internal: a classic''s real author {name, died_year, source, first_published_year, anthem_kind, anthem_flag}, or null (S1-E5-06; ANTHEM-FLAGS-1).';
