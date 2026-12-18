/**
 * MOODS-1: twelve moods a writer can tick on a story, at most two (Robert, 17 Dec 2026: "implement
 * all other proposals", proposal 3 of the doc "SEO: how genres, tags and categories get found").
 *
 * Why: people search by feeling ("sad poems", "cosy fantasy", "scary stories"), and until now a
 * mood was only a free tag, if a writer typed one. A small fixed list, picked and never typed,
 * gives every story page and, later, every Discover filter and saved-search page the words people
 * search with, in English and Romanian.
 *
 * The list: psychology's six basic emotions (Ekman: happiness, sadness, fear, anger, surprise,
 * disgust), named the way readers search (Feel-good, Sad, Scary, Raw, Twisty, Dark), plus six
 * reader tones the basic six miss (Hopeful, Cosy, Funny, Romantic, Tense, Nostalgic).
 *
 * What it adds:
 * - public.moods: the twelve moods with English and Romanian names, readable by anyone;
 * - stories.mood_slugs: up to two moods per story, as their slugs (the shape of genre_slugs, so no
 *   new user table, export or deletion rule is needed);
 * - set_my_story_moods(): the writer's own choice from story settings, written to every edition of
 *   the story (TRANSLATE-1a: editions are one story);
 * - story_list_moods(): the moods Discover's filter will offer, only those on stories this reader
 *   may see (the same rule as story_list_genres()).
 *
 * Who calls it: src/features/writing/api/moods.ts (the list and the save).
 * Tests: supabase/tests/database/545-moods1-story-moods.test.sql.
 * Personal data: none; a mood describes a story, not its writer.
 */

/* ---------- 1. The moods ---------- */

create table public.moods (
  id uuid primary key default gen_random_uuid(),
  -- The fixed key the address and the filter use ("feel_good").
  slug text not null unique,
  -- The names readers and writers see, like genres: data, not interface text.
  name_en text not null,
  name_ro text not null,
  -- The order the picker and the filter show them in.
  position smallint not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint moods_slug_is_a_key check (slug ~ '^[a-z_]{2,40}$'),
  constraint moods_names_length check (
    char_length(name_en) between 2 and 40 and char_length(name_ro) between 2 and 40)
);

comment on table public.moods is
  'kind: platform
The twelve moods a writer can tick on a story, at most two, with English and Romanian names (MOODS-1, Robert 17 Dec 2026).';

create trigger moods_set_updated_at
  before update on public.moods
  for each row execute function public.set_updated_at();

alter table public.moods enable row level security;

/**
 * Policy moods_select_public: anyone, signed out included, reads the moods.
 * Why: story settings offer them and Discover's filter lists them; a mood says nothing about a
 * person and no mood is limited by age.
 */
create policy moods_select_public
  on public.moods
  for select
  to anon, authenticated
  using (true);

comment on policy moods_select_public on public.moods is
  'Allows anyone to read the moods: a fixed list that describes stories, never people.';

-- Table privileges, exactly what the policy needs (CLAUDE.md, Conventions): anyone may read.
revoke all on public.moods from anon, authenticated;
grant select on public.moods to anon, authenticated;  -- moods_select_public

-- The list: Ekman's six basic emotions as readers name them, then six reader tones. Robert reads
-- every new Romanian text (17 Oct 2026, 19:33).
insert into public.moods (position, slug, name_en, name_ro) values
  (1, 'feel_good', 'Feel-good', 'Bună dispoziție'),
  (2, 'sad', 'Sad', 'Trist'),
  (3, 'scary', 'Scary', 'Înfricoșător'),
  (4, 'raw', 'Raw', 'Crud'),
  (5, 'twisty', 'Twisty', 'Cu răsturnări de situație'),
  (6, 'dark', 'Dark', 'Întunecat'),
  (7, 'hopeful', 'Hopeful', 'Plin de speranță'),
  (8, 'cosy', 'Cosy', 'Liniștitor'),
  (9, 'funny', 'Funny', 'Amuzant'),
  (10, 'romantic', 'Romantic', 'Romantic'),
  (11, 'tense', 'Tense', 'Tensionat'),
  (12, 'nostalgic', 'Nostalgic', 'Nostalgic');

/* ---------- 2. A story's moods ---------- */

alter table public.stories
  add column mood_slugs text[] not null default '{}',
  add constraint stories_mood_slugs_are_keys check (
    cardinality(mood_slugs) <= 2
    and array_to_string(mood_slugs, ',') ~ '^([a-z_]{2,40}(,[a-z_]{2,40})*)?$');

comment on column public.stories.mood_slugs is
  'The story''s moods (moods.slug), at most two, set by the writer through set_my_story_moods() (MOODS-1).';

create index stories_mood_slugs on public.stories using gin (mood_slugs);

/* ---------- 3. The writer sets them ---------- */

/**
 * clean_mood_slugs: a story's mood list tidied and checked against the list.
 *
 * Inputs: wanted, the slugs the writer picked (null reads as none).
 * Returns: the slugs in lower case, without blanks or repeats, in the order picked.
 * Errors: check_violation (hint too_many_moods) for more than two; check_violation (hint
 *   unknown_mood) for a slug that isn't a mood.
 * Where it fits: set_my_story_moods(), before anything is saved.
 */
create or replace function public.clean_mood_slugs(wanted text[])
returns text[]
language plpgsql
stable
set search_path = ''
as $$
declare
  cleaned text[];
begin
  -- Step 1: lower case, without blanks or repeats, keeping the writer's order.
  cleaned := array(
    select picked.slug
    from (select distinct on (lower(trim(raw.slug))) lower(trim(raw.slug)) as slug, raw.place
          from unnest(coalesce(wanted, '{}')) with ordinality as raw (slug, place)
          where trim(raw.slug) <> ''
          order by lower(trim(raw.slug)), raw.place) as picked
    order by picked.place);
  -- Step 2: at most two, so a story keeps a clear feeling (proposal 3).
  if cardinality(cleaned) > 2 then
    raise exception 'Choose at most 2 moods.' using errcode = 'check_violation', hint = 'too_many_moods';
  end if;
  -- Step 3: every one must be on the list.
  if exists (
    select 1 from unnest(cleaned) as picked (slug)
    where not exists (select 1 from public.moods where moods.slug = picked.slug)) then
    raise exception 'That mood isn''t on the list.' using errcode = 'check_violation', hint = 'unknown_mood';
  end if;
  return cleaned;
end;
$$;

comment on function public.clean_mood_slugs(text[]) is
  'Internal: a story''s mood list tidied and checked against the twelve moods (MOODS-1).';
revoke all on function public.clean_mood_slugs(text[]) from public;

/**
 * set_my_story_moods: the writer sets their own story's moods.
 *
 * Inputs: story_slug, the story's address word; wanted_moods, at most two mood slugs (an empty
 *   list clears them).
 * Returns: { outcome: 'ok' | 'not_active' | 'not_found' }.
 * Errors: insufficient_privilege when signed out; check_violation from clean_mood_slugs().
 * Where it fits: story settings (src/features/writing/api/moods.ts), after the other settings.
 * Rules: only an active member's own live story (is_active_member(), my_live_story_id()); the
 *   moods go on the original and every edition, so each language says the same (TRANSLATE-1a).
 */
create or replace function public.set_my_story_moods(story_slug text, wanted_moods text[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_story_id uuid;
  family_story_id uuid;
  cleaned text[];
begin
  -- Step 1: a signed-in writer who may write.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change a story.' using errcode = 'insufficient_privilege';
  end if;
  cleaned := public.clean_mood_slugs(wanted_moods);
  if not public.is_active_member() then
    return jsonb_build_object('outcome', 'not_active');
  end if;
  -- Step 2: their own live story.
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  select coalesce(stories.edition_of_story_id, stories.id) into family_story_id
  from public.stories where stories.id = target_story_id;
  -- Step 3: save it on the original and every edition.
  update public.stories set mood_slugs = cleaned
  where stories.id = family_story_id or stories.edition_of_story_id = family_story_id;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.set_my_story_moods(text, text[]) is
  'The writer sets their story''s moods, at most two, on every edition (MOODS-1).';
revoke all on function public.set_my_story_moods(text, text[]) from public;
grant execute on function public.set_my_story_moods(text, text[]) to authenticated;

/* ---------- 4. The moods in use, for Discover ---------- */

/**
 * story_list_moods: the moods Discover's filter offers: only those at least one story this
 * reader may see carries, so the list never offers an empty shelf.
 *
 * Inputs: none (the reader is the caller, or a visitor).
 * Returns: one row per mood in use: slug, the two names and how many visible stories carry it,
 *   in the list's order.
 * Errors: none. Where it fits: Discover's mood filter (MOODS-2).
 * Rules: listed_stories() applies every reader rule (ratings by age_band(), blocks, drafts,
 *   moderation, hidden countries).
 */
create or replace function public.story_list_moods()
returns table (slug text, name_en text, name_ro text, story_count bigint)
language sql
stable
security definer
set search_path = ''
as $$
  with visible as (
    select listed.mood_slugs
    from public.listed_stories('updated', null, null, null, null) as listed
    where cardinality(listed.mood_slugs) > 0
  ),
  used as (
    select used_slug, count(*) as story_count
    from visible cross join unnest(visible.mood_slugs) as used_slug
    group by used_slug
  )
  select moods.slug, moods.name_en, moods.name_ro, used.story_count
  from used
  join public.moods on moods.slug = used.used_slug
  order by moods.position;
$$;

comment on function public.story_list_moods() is
  'The moods used by stories this reader may see, for Discover''s mood filter (MOODS-1).';
revoke all on function public.story_list_moods() from public;
grant execute on function public.story_list_moods() to anon, authenticated;
