-- TAGLINKS-1: staff link a tag to a genre and a mood, so a story's tags add the words people search
-- with to its page (Robert, 17 Dec 2026: "implement all other proposals", proposal 5 of the doc
-- "SEO: how genres, tags and categories get found": "staff can link a tag to a genre or mood";
-- "main aim is search outside the site": a linked tag adds its genre's and mood's words to each
-- story page's search title, description and keywords; templates only, no AI).
--
-- What it does:
--   1. tags.genre_slug and tags.mood_slug: the genre and the mood an approved tag stands for
--      (#heartbreak → Romance, Sad). Both optional. Only a genre open to every age can be linked,
--      because a tag can sit on a story of any rating.
--   2. tag_link_suggestion(): what the database suggests when staff approve a tag: the genre most
--      of the tag's stories carry, and the mood whose English or Romanian name (or key) is the
--      tag's own word (#sad, #trist → Sad).
--   3. admin_list_tags() also returns each tag's links and the suggestion, so the staff screen
--      can fill the two drop-downs in the same step as the names.
--   4. admin_link_tag(): saves the two links; tag staff only; logged as tag.linked.
--   5. story_genre_name() and story_search_tags() read the links: a story with no genre of its
--      own names its first linked tag's genre, and the keywords add the linked genres and moods
--      after the story's own (each once, still at most ten).
-- Who calls it: the staff Tags screen (src/features/tags) and get_link_preview().
-- What it calls next: the tags, genres, moods and story_tags tables; log_staff_action().

/* ---------- 1. The links ---------- */

alter table public.tags
  add column genre_slug text references public.genres (slug) on update cascade on delete set null,
  add column mood_slug text references public.moods (slug) on update cascade on delete set null;

comment on column public.tags.genre_slug is
  'TAGLINKS-1: the genre an approved tag stands for (open to every age), or null; staff set it with admin_link_tag().';
comment on column public.tags.mood_slug is
  'TAGLINKS-1: the mood an approved tag stands for, or null; staff set it with admin_link_tag().';

-- The links are plain facts about a public tag: whoever reads approved tags may read them
-- (tags_select_public already lets anyone read approved tags; the existing column grant covers
-- the table, so nothing new to grant).

/* ---------- 2. The suggestion ---------- */

/**
 * tag_link_suggestion: the genre and mood the database suggests for a tag (TAGLINKS-1).
 * Input: the tag. Returns: one row: the genre most of its stories carry (open to every age;
 *   ties go to the genre listed first), and the mood whose key or English or Romanian name is
 *   the tag's own word; either may be null.
 * Errors: none. Where it fits: admin_list_tags() only.
 */
create or replace function public.tag_link_suggestion(target_tag_id uuid)
returns table (suggested_genre_slug text, suggested_mood_slug text)
language sql
stable
security definer
set search_path = ''
as $$
  select
    -- Step 1: the genre the tag's stories carry most often.
    (select genres.slug
     from public.story_tags
     join public.stories on stories.id = story_tags.story_id
     cross join lateral unnest(stories.genre_slugs) as picked (slug)
     join public.genres on genres.slug = picked.slug
     where story_tags.tag_id = target_tag_id and genres.minimum_rating = 'all_ages'
     group by genres.slug, genres.position
     order by count(*) desc, genres.position
     limit 1),
    -- Step 2: the mood the tag names in so many words (#sad, #trist, #feel_good).
    (select moods.slug
     from public.tags
     join public.moods
       on public.normalise_tag(moods.name_en) = tags.normalised_name
       or public.normalise_tag(moods.name_ro) = tags.normalised_name
       or public.normalise_tag(replace(moods.slug, '_', ' ')) = tags.normalised_name
       or moods.slug = tags.normalised_name
     where tags.id = target_tag_id
     order by moods.position
     limit 1);
$$;
comment on function public.tag_link_suggestion(uuid) is
  'TAGLINKS-1: the genre most of a tag''s stories carry and the mood its word names, suggested to staff.';
revoke all on function public.tag_link_suggestion(uuid) from public, anon, authenticated;

/* ---------- 3. The staff list, with links and suggestions ---------- */

-- The answer gains four columns, so the function is replaced, not changed in place.
drop function public.admin_list_tags(text);

/**
 * admin_list_tags: the tags staff work on (CMS-1e; open languages MARKETS-2a; links TAGLINKS-1).
 * Input: which_tags: 'waiting', 'missing' or 'approved', as before.
 * Returns: as before, plus the tag's linked genre and mood and the suggested ones.
 * Errors: insufficient_privilege unless tag staff.
 */
create function public.admin_list_tags(which_tags text)
returns table (
  tag_id uuid, name text, status public.tag_status, is_recommended boolean, story_count bigint,
  names jsonb, missing_languages text[], created_at timestamptz,
  genre_slug text, mood_slug text, suggested_genre_slug text, suggested_mood_slug text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_tag_staff();
  return query
  with named as (
    select tags.id, tags.name, tags.status, tags.is_recommended, tags.created_at,
      tags.genre_slug, tags.mood_slug,
      (select count(*) from public.story_tags where story_tags.tag_id = tags.id) as story_count,
      coalesce((select jsonb_object_agg(tag_names.language_code, tag_names.name)
        from public.tag_names where tag_names.tag_id = tags.id), '{}'::jsonb) as names,
      array(select languages.code from public.languages
        where languages.is_interface and languages.status = 'open' and not exists (
          select 1 from public.tag_names
          where tag_names.tag_id = tags.id and tag_names.language_code = languages.code)
        order by languages.code) as missing_languages
    from public.tags
  )
  select named.id, named.name, named.status, named.is_recommended, named.story_count, named.names,
    named.missing_languages, named.created_at, named.genre_slug, named.mood_slug,
    suggestion.suggested_genre_slug, suggestion.suggested_mood_slug
  from named
  cross join lateral public.tag_link_suggestion(named.id) as suggestion
  where case which_tags
      when 'waiting' then named.status = 'waiting'
      when 'missing' then named.status = 'approved' and cardinality(named.missing_languages) > 0
      when 'approved' then named.status = 'approved'
      else false
    end
  order by case when which_tags = 'waiting' then named.created_at end,
    named.name;
end;
$$;
comment on function public.admin_list_tags(text) is
  'The tags waiting for staff, missing a name, or approved, with story counts, names, genre and mood links and the suggested links; tag staff only (CMS-1e, TAGLINKS-1).';
revoke execute on function public.admin_list_tags(text) from public, anon;
grant execute on function public.admin_list_tags(text) to authenticated;

/* ---------- 4. Saving the links ---------- */

/**
 * admin_link_tag: links a tag to a genre and a mood, or clears them (TAGLINKS-1).
 * Inputs: tag_id; genre_slug and mood_slug (null or '' clears that link).
 * Returns: nothing.
 * Errors: insufficient_privilege unless tag staff; no_data_found for an unknown or rejected tag;
 *   check_violation with hint "genre:unknown", "genre:adult" (a genre not open to every age) or
 *   "mood:unknown".
 * Logged as tag.linked with the links before and after.
 */
create or replace function public.admin_link_tag(tag_id uuid, genre_slug text, mood_slug text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_tag public.tags;
  chosen_genre text := nullif(btrim(coalesce(admin_link_tag.genre_slug, '')), '');
  chosen_mood text := nullif(btrim(coalesce(admin_link_tag.mood_slug, '')), '');
  genre_rating public.story_rating;
begin
  perform public.require_tag_staff();
  -- Step 1: the tag, which must not be rejected.
  select * into before_tag from public.tags where tags.id = admin_link_tag.tag_id for update;
  if before_tag.id is null or before_tag.status = 'rejected' then
    raise exception 'There is no tag to link with that id.' using errcode = 'no_data_found';
  end if;
  -- Step 2: the genre must exist and be open to every age (a tag can sit on any story).
  if chosen_genre is not null then
    select genres.minimum_rating into genre_rating from public.genres where genres.slug = chosen_genre;
    if genre_rating is null then
      raise exception 'There is no genre with that key.' using errcode = 'check_violation', hint = 'genre:unknown';
    end if;
    if genre_rating <> 'all_ages' then
      raise exception 'Only a genre open to every age can be linked to a tag.'
        using errcode = 'check_violation', hint = 'genre:adult';
    end if;
  end if;
  -- Step 3: the mood must exist.
  if chosen_mood is not null and not exists (select 1 from public.moods where moods.slug = chosen_mood) then
    raise exception 'There is no mood with that key.' using errcode = 'check_violation', hint = 'mood:unknown';
  end if;
  -- Step 4: save, then the audit log.
  update public.tags set genre_slug = chosen_genre, mood_slug = chosen_mood
  where tags.id = before_tag.id;
  perform public.log_staff_action(
    'tag.linked', 'tags', before_tag.id::text, null, null,
    jsonb_build_object('name', before_tag.name, 'genre', before_tag.genre_slug, 'mood', before_tag.mood_slug),
    jsonb_build_object('name', before_tag.name, 'genre', chosen_genre, 'mood', chosen_mood));
end;
$$;
comment on function public.admin_link_tag(uuid, text, text) is
  'TAGLINKS-1: links a tag to a genre (open to every age) and a mood, or clears them; tag staff; logged as tag.linked.';
revoke execute on function public.admin_link_tag(uuid, text, text) from public, anon;
grant execute on function public.admin_link_tag(uuid, text, text) to authenticated;

/* ---------- 5. Story pages read the links ---------- */

/**
 * story_genre_name: the genre a story page names (CALM-9s; STORYLABELS-1; TAGLINKS-1).
 * Input: the story and its language. Returns: its first genre in the story's language; else the
 *   genre linked to its first approved tag that has one; else its first approved recommended
 *   tag; null with none.
 * Errors: none. Where it fits: get_link_preview() only.
 */
create or replace function public.story_genre_name(target_story_id uuid, story_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    -- Step 1: the writer's first genre (S1-E3-01).
    (select case when public.story_names_in_romanian(story_language) then genres.name_ro
                 else genres.name_en end
     from public.stories
     join public.genres on genres.slug = stories.genre_slugs[1]
     where stories.id = target_story_id),
    -- Step 2: the genre staff linked to one of its tags (TAGLINKS-1), first tag first.
    (select case when public.story_names_in_romanian(story_language) then genres.name_ro
                 else genres.name_en end
     from public.story_tags
     join public.tags on tags.id = story_tags.tag_id
     join public.genres on genres.slug = tags.genre_slug
     where story_tags.story_id = target_story_id and tags.status = 'approved'
     order by story_tags.created_at, tags.name
     limit 1),
    -- Step 3: otherwise the first recommended tag, as before (CALM-9s).
    (select coalesce(
              (select tag_names.name from public.tag_names
               where tag_names.tag_id = tags.id and tag_names.language_code = story_language
               limit 1),
              tags.name)
     from public.story_tags
     join public.tags on tags.id = story_tags.tag_id
     where story_tags.story_id = target_story_id
       and tags.status = 'approved' and tags.is_recommended
     order by story_tags.created_at, tags.name
     limit 1));
$$;
comment on function public.story_genre_name(uuid, text) is
  'CALM-9s, STORYLABELS-1, TAGLINKS-1: a story''s first genre in its language, else its first tag''s linked genre, else its first approved recommended tag.';
revoke all on function public.story_genre_name(uuid, text) from public, anon, authenticated;

/**
 * story_search_tags: a story's search keywords (S1-E11-36; STORYLABELS-1; TAGLINKS-1): its
 *   genres, then its moods, then the genres and moods its approved tags are linked to, then the
 *   tags themselves, each in the story's language, at most ten, no name twice.
 * Input: the story and its language. Returns: a JSON array of names ('[]' with none).
 * Errors: none. Where it fits: get_link_preview() only (the keywords meta tag and JSON-LD).
 */
create or replace function public.story_search_tags(target_story_id uuid, story_language text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with labels as (
    -- Step 1: the genres, in the order the writer picked them.
    select case when public.story_names_in_romanian(story_language) then genres.name_ro
                else genres.name_en end as name,
           1 as source, picked.position as place
    from public.stories
    cross join lateral unnest(stories.genre_slugs) with ordinality as picked (slug, position)
    join public.genres on genres.slug = picked.slug
    where stories.id = target_story_id
    union all
    -- Step 2: the moods (MOODS-1), in the writer's order.
    select case when public.story_names_in_romanian(story_language) then moods.name_ro
                else moods.name_en end,
           2, picked.position
    from public.stories
    cross join lateral unnest(stories.mood_slugs) with ordinality as picked (slug, position)
    join public.moods on moods.slug = picked.slug
    where stories.id = target_story_id
    union all
    -- Step 3: the genres and moods staff linked to its approved tags (TAGLINKS-1).
    select case when public.story_names_in_romanian(story_language) then linked.name_ro
                else linked.name_en end,
           3, row_number() over (order by linked.added_at, linked.kind)
    from (
      select genres.name_en, genres.name_ro, story_tags.created_at as added_at, 1 as kind
      from public.story_tags
      join public.tags on tags.id = story_tags.tag_id
      join public.genres on genres.slug = tags.genre_slug
      where story_tags.story_id = target_story_id and tags.status = 'approved'
      union all
      select moods.name_en, moods.name_ro, story_tags.created_at, 2
      from public.story_tags
      join public.tags on tags.id = story_tags.tag_id
      join public.moods on moods.slug = tags.mood_slug
      where story_tags.story_id = target_story_id and tags.status = 'approved'
    ) as linked
    union all
    -- Step 4: the approved tags, as before (in the story's language when the tag has a name in it).
    select coalesce(
             (select tag_names.name from public.tag_names
              where tag_names.tag_id = tags.id and tag_names.language_code = story_language
              limit 1),
             tags.name),
           4, row_number() over (order by story_tags.created_at)
    from public.story_tags
    join public.tags on tags.id = story_tags.tag_id
    where story_tags.story_id = target_story_id and tags.status = 'approved'
  ),
  -- Step 5: each name once, in order.
  first_of_each as (
    select distinct on (lower(labels.name)) labels.name, labels.source, labels.place
    from labels
    where labels.name is not null and btrim(labels.name) <> ''
    order by lower(labels.name), labels.source, labels.place
  )
  select coalesce(jsonb_agg(chosen.name order by chosen.source, chosen.place), '[]'::jsonb)
  from (select * from first_of_each order by source, place limit 10) as chosen;
$$;
comment on function public.story_search_tags(uuid, text) is
  'S1-E11-36, STORYLABELS-1, TAGLINKS-1: a story''s genres, moods, its tags'' linked genres and moods, then its approved tags, in its language, at most ten.';
revoke all on function public.story_search_tags(uuid, text) from public, anon, authenticated;
