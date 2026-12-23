/*
 * Migration: tags, genres and moods have a name in every interface language (story S1-E18-16;
 * Robert, 23 Dec 2026, 06:49 UTC: "tags must be translated into every word, into every language,
 * whenever a new tag is added").
 *
 * Why: a tag already has a name for each language (tag_names, CMS-1e), but nothing asked for the
 * names of the older tags when a language opens. Genres and moods had two names only, so a Swedish
 * reader would have read them in English.
 *
 * What it adds:
 *   1. genres.names and moods.names: the names in the other languages, {"sv": "Kärlek"}. The columns
 *      name_en and name_ro stay, because the apps on people's phones read them.
 *   2. names_missing_in(): every approved or waiting tag, genre and mood without a name in a language.
 *   3. A language opens only when no approved tag, genre or mood lacks a name in it.
 *   4. admin_names_to_write() lists what is missing, with the English and Romanian names beside it,
 *      and admin_save_names() stores a list of names in one go. It says for each name that it
 *      refused why: unknown, empty, too long or already the name of another tag.
 *   5. The answers that carry genre and mood names carry the other languages too, beside the old two.
 *   6. story_search_waiting: a tag on more than 100 stories refreshes their search words in the
 *      minutes after the save, 300 stories a minute, so the save itself stays quick.
 *
 * Not here: a draft name from a translation service when a writer adds a tag. It needs the service of
 * S1-E18-04. Until then staff type or load the names, and a waiting tag can't be approved without them.
 *
 * Who calls it: src/features/tags/api/namesByLanguage.ts (staff), src/features/settings/api/
 * marketsAdmin.ts (opening a language), src/features/writing/api/genres.ts and moods.ts (readers).
 * Tests: supabase/tests/database/622-names-in-every-language.test.sql.
 * Personal data: none. A name describes a tag, never the person who typed it.
 */

/* ---------- 1. Names of genres and moods in the other languages ---------- */

/**
 * other_names_are_valid: whether the names of a genre or mood in other languages may be stored.
 * Inputs: names, for example {"sv": "Kärlek"}; longest, the most characters a name may have.
 * Returns: true when each key is an interface language other than English and Romanian, and each
 * name has 1 to `longest` characters. Errors: none. Where it fits: the checks on genres and moods.
 */
create function public.other_names_are_valid(names jsonb, longest integer)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(names) = 'object' and not exists (
    select 1 from jsonb_each(case when jsonb_typeof(names) = 'object' then names else '{}'::jsonb end) as given
    where not public.is_interface_language(given.key) or given.key in ('en', 'ro')
      or jsonb_typeof(given.value) <> 'string'
      or char_length(btrim(given.value #>> '{}')) not between 1 and longest);
$$;
comment on function public.other_names_are_valid(jsonb, integer) is
  'Internal: whether names hold one name for each interface language beyond English and Romanian (S1-E18-16).';
revoke execute on function public.other_names_are_valid(jsonb, integer) from public, anon, authenticated;

alter table public.genres add column names jsonb not null default '{}'::jsonb
  constraint genres_other_names_are_valid check (public.other_names_are_valid(names, 60));
alter table public.moods add column names jsonb not null default '{}'::jsonb
  constraint moods_other_names_are_valid check (public.other_names_are_valid(names, 40));
comment on column public.genres.names is
  'The names in the interface languages beyond English and Romanian: {"sv": "Romantik"} (S1-E18-16).';
comment on column public.moods.names is
  'The names in the interface languages beyond English and Romanian: {"sv": "Sorglig"} (S1-E18-16).';

/**
 * names_by_language: one object with every name of a genre or mood, English and Romanian included.
 * Inputs: the English name, the Romanian name, the other names.
 * Returns: {"en": "Sad", "ro": "Trist", "sv": "Sorglig"}. Errors: none.
 * Where it fits: the answers a screen reads; it picks the reader's language, else English.
 */
create function public.names_by_language(english text, romanian text, other_names jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select other_names || jsonb_build_object('en', english, 'ro', romanian);
$$;
comment on function public.names_by_language(text, text, jsonb) is
  'Internal: every name of a genre or mood by language code (S1-E18-16).';
revoke execute on function public.names_by_language(text, text, jsonb) from public, anon, authenticated;

/* ---------- 2. What lacks a name ---------- */

/**
 * names_missing_in: every tag, genre and mood that has no name in a language yet.
 * Input: a language code. English and Romanian names of genres and moods can't be missing.
 * Returns: kind (genre, mood or tag), key (the slug, or the tag's id), English and Romanian names
 * (a tag without one shows the writer's spelling) and is_waiting for a tag staff haven't decided on.
 * A rejected tag is never listed. Errors: none.
 * Where it fits: internal; admin_set_language_status() and admin_names_to_write().
 */
create function public.names_missing_in(wanted_language text)
returns table (kind text, key text, english text, romanian text, is_waiting boolean)
language sql
stable
set search_path = ''
as $$
  select 'genre', genres.slug, genres.name_en, genres.name_ro, false
  from public.genres
  where wanted_language not in ('en', 'ro') and not genres.names ? wanted_language
  union all
  select 'mood', moods.slug, moods.name_en, moods.name_ro, false
  from public.moods
  where wanted_language not in ('en', 'ro') and not moods.names ? wanted_language
  union all
  select 'tag', tags.id::text, coalesce(english.name, tags.name), coalesce(romanian.name, tags.name),
    tags.status = 'waiting'
  from public.tags
  left join public.tag_names as english on english.tag_id = tags.id and english.language_code = 'en'
  left join public.tag_names as romanian on romanian.tag_id = tags.id and romanian.language_code = 'ro'
  where tags.status <> 'rejected' and not exists (
    select 1 from public.tag_names
    where tag_names.tag_id = tags.id and tag_names.language_code = wanted_language);
$$;
comment on function public.names_missing_in(text) is
  'Internal: every tag that isn''t rejected, genre and mood without a name in a language (S1-E18-16).';
revoke execute on function public.names_missing_in(text) from public, anon, authenticated;

/* ---------- 3. A language opens only with every name ---------- */

/** admin_set_language_status: opens, readies or closes a language (S1-E11-05). New in S1-E18-16:
 *  step 3, no interface language opens while an approved tag, genre or mood lacks a name in it (hint
 *  names_missing, the number in the detail). Nothing else changes. */
create or replace function public.admin_set_language_status(language_code text, new_status language_status)
returns language_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.languages;
  moderator_count integer;
  missing_count integer;
begin
  perform public.require_settings_staff();
  select * into target from public.languages where code = language_code for update;
  if target.id is null then
    raise exception 'There is no such language.' using errcode = 'no_data_found';
  end if;
  -- Step 1: Romanian and English stay open: every screen is written in them. MARKETS-2a: the
  -- Nordic interface languages (sv, da, nb) open and close like any other.
  if target.is_interface and target.code in ('ro', 'en') and new_status <> 'open' then
    raise exception 'The interface is in this language, so it stays open.' using errcode = 'check_violation', hint = 'interface_language';
  end if;
  -- Step 2: criterion 2: a language opens only with a moderator who reads it.
  select moderators into moderator_count from public.language_moderator_counts() where code = language_code;
  if new_status <> 'closed' and coalesce(moderator_count, 0) = 0 then
    raise exception 'No moderator who reads this language is on the rota yet.' using errcode = 'check_violation', hint = 'no_moderator';
  end if;
  -- Step 3 (S1-E18-16): an interface language opens only when every approved tag, genre and mood
  -- has a name in it. The count goes with the refusal, so the page can say how many are missing.
  if new_status = 'open' and target.status <> 'open' and target.is_interface then
    select count(*) into missing_count from public.names_missing_in(target.code) where not is_waiting;
    if missing_count > 0 then
      raise exception '% names are missing in this language.', missing_count
        using errcode = 'check_violation', hint = 'names_missing', detail = missing_count::text;
    end if;
  end if;
  update public.languages set status = new_status where id = target.id;
  perform public.log_staff_action('settings.language_status', 'languages', target.code, null, null,
    jsonb_build_object('status', target.status), jsonb_build_object('status', new_status));
  return new_status;
end;
$$;

/* ---------- 4. Staff: what is missing, and a list of names in one go ---------- */

/**
 * admin_names_to_write: the names staff still have to write in a language, open or closed.
 * Input: an interface language. Returns: names_missing_in(), genres first, then moods and tags.
 * Errors: insufficient_privilege (not tag staff); invalid_parameter_value (not an interface language).
 * Where it fits: Staff › Tags › Languages, which shows the number and downloads the list.
 */
create function public.admin_names_to_write(wanted_language text)
returns table (kind text, key text, english text, romanian text, is_waiting boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_tag_staff();
  if not public.is_interface_language(wanted_language) then
    raise exception 'There is no such interface language.' using errcode = 'invalid_parameter_value';
  end if;
  return query
  select missing.kind, missing.key, missing.english, missing.romanian, missing.is_waiting
  from public.names_missing_in(wanted_language) as missing
  order by missing.kind, missing.is_waiting, missing.english;
end;
$$;
comment on function public.admin_names_to_write(text) is
  'The tags, genres and moods without a name in a language; tag staff only (S1-E18-16).';
revoke execute on function public.admin_names_to_write(text) from public, anon;
grant execute on function public.admin_names_to_write(text) to authenticated;

/**
 * save_one_name: stores one name of a genre, mood or tag.
 * Inputs: the language, the kind, the key (a slug, or a tag's id or its English name) and the name.
 * Returns: null when it is stored, else why not: unknown, empty, too_long, taken (another tag has
 * this name in this language) or fixed (English and Romanian names of genres and moods live in their
 * own columns). Errors: none. Where it fits: internal, admin_save_names().
 */
create function public.save_one_name(wanted_language text, kind text, key text, new_name text)
returns text
language plpgsql
set search_path = ''
as $$
declare
  tidy_name text := regexp_replace(btrim(coalesce(new_name, '')), '\s+', ' ', 'g');
  target_tag_id uuid;
begin
  -- Step 1: the name itself.
  if tidy_name = '' then return 'empty'; end if;
  -- The brackets matter: without them plpgsql takes the "then" of "case" for its own.
  if (char_length(tidy_name) > (case when kind = 'genre' then 60 else 40 end)) then return 'too_long'; end if;
  -- Step 2: a genre or a mood keeps its other names in one column.
  if kind in ('genre', 'mood') then
    if wanted_language in ('en', 'ro') then return 'fixed'; end if;
    if kind = 'genre' then
      update public.genres set names = genres.names || jsonb_build_object(wanted_language, tidy_name)
      where genres.slug = save_one_name.key;
    else
      update public.moods set names = moods.names || jsonb_build_object(wanted_language, tidy_name)
      where moods.slug = save_one_name.key;
    end if;
    return case when found then null else 'unknown' end;
  end if;
  if kind is distinct from 'tag' then return 'unknown'; end if;
  -- Step 3: the tag: by its id, else by its English name or the spelling its writer used. A
  -- rejected tag gets no name.
  select tags.id into target_tag_id
  from public.tags
  left join public.tag_names as english on english.tag_id = tags.id and english.language_code = 'en'
  where tags.status <> 'rejected' and (tags.id::text = save_one_name.key
    or english.normalised_name = public.normalise_tag(save_one_name.key)
    or tags.normalised_name = public.normalise_tag(save_one_name.key))
  order by (tags.id::text = save_one_name.key) desc,
    (english.normalised_name = public.normalise_tag(save_one_name.key)) desc nulls last
  limit 1;
  if target_tag_id is null then return 'unknown'; end if;
  -- Step 4: two tags never share a name in one language: staff pick another word.
  if exists (select 1 from public.tag_names
      where tag_names.language_code = wanted_language and tag_names.tag_id <> target_tag_id
        and tag_names.normalised_name = public.normalise_tag(tidy_name)) then
    return 'taken';
  end if;
  insert into public.tag_names (tag_id, language_code, name, normalised_name, named_by_user_id)
  values (target_tag_id, wanted_language, tidy_name, public.normalise_tag(tidy_name), (select auth.uid()))
  on conflict on constraint tag_names_one_per_language do update
    set name = excluded.name, normalised_name = excluded.normalised_name,
        named_by_user_id = excluded.named_by_user_id
    where tag_names.name <> excluded.name;
  return null;
end;
$$;
comment on function public.save_one_name(text, text, text, text) is
  'Internal: stores one name of a genre, mood or tag in a language, or says why not (S1-E18-16).';
revoke execute on function public.save_one_name(text, text, text, text) from public, anon, authenticated;

/**
 * tag_named: the English name of the tag that has a name in a language already.
 * Inputs: the language and the name. Returns: the English name, or null. Errors: none.
 * Where it fits: internal, admin_save_names(), so staff see which two tags share the word.
 */
create function public.tag_named(wanted_language text, taken_name text)
returns text
language sql
stable
set search_path = ''
as $$
  select coalesce(english.name, tags.name)
  from public.tag_names as taken
  join public.tags on tags.id = taken.tag_id
  left join public.tag_names as english on english.tag_id = tags.id and english.language_code = 'en'
  where taken.language_code = wanted_language
    and taken.normalised_name = public.normalise_tag(taken_name)
  limit 1;
$$;
comment on function public.tag_named(text, text) is
  'Internal: the English name of the tag that has a name in a language already (S1-E18-16).';
revoke execute on function public.tag_named(text, text) from public, anon, authenticated;

/**
 * admin_save_names: stores a list of names in one language in one go.
 * Inputs: an interface language, open or closed; the names, [{"kind": "tag", "key": "love",
 * "name": "Kärlek"}, …], at most 500. A name that is there already is replaced.
 * Returns: {"saved": 254, "refused": [{"kind", "key", "name", "problem",
 * "taken_by"}]}. The good names are stored
 * even when others are refused, so staff only repeat what they have to correct.
 * Errors: insufficient_privilege (not tag staff); invalid_parameter_value (not an interface language,
 * or not a list of at most 500).
 * Where it fits: Staff › Tags › Languages. A waiting tag may get its names here too; it still waits
 * for staff to approve it.
 */
create function public.admin_save_names(wanted_language text, new_names jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  given jsonb;
  problem text;
  saved_count integer := 0;
  refused jsonb := '[]'::jsonb;
begin
  perform public.require_tag_staff();
  -- Step 1: a known language and a list of a sensible length.
  if not public.is_interface_language(wanted_language) then
    raise exception 'There is no such interface language.' using errcode = 'invalid_parameter_value';
  end if;
  if new_names is null or jsonb_typeof(new_names) <> 'array' or jsonb_array_length(new_names) not between 1 and 500 then
    raise exception 'Send 1 to 500 names.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: each name on its own, so one mistake doesn't hold back the rest.
  for given in select value from jsonb_array_elements(new_names) loop
    problem := public.save_one_name(wanted_language, given ->> 'kind', btrim(given ->> 'key'), given ->> 'name');
    if problem is null then
      saved_count := saved_count + 1;
    else
      refused := refused || jsonb_build_object('kind', given ->> 'kind', 'key', given ->> 'key',
        'name', given ->> 'name', 'problem', problem, 'taken_by', case when problem = 'taken' then
          public.tag_named(wanted_language, given ->> 'name') end);
    end if;
  end loop;
  -- Step 3: the audit log keeps who loaded how many names in which language.
  perform public.log_staff_action('tag.names_loaded', 'languages', wanted_language, null, null, null,
    jsonb_build_object('saved', saved_count, 'refused', jsonb_array_length(refused)));
  return jsonb_build_object('saved', saved_count, 'refused', refused);
end;
$$;
comment on function public.admin_save_names(text, jsonb) is
  'Stores up to 500 names of tags, genres and moods in one language and lists the refused ones; tag staff only; logged (S1-E18-16).';
revoke execute on function public.admin_save_names(text, jsonb) from public, anon;
grant execute on function public.admin_save_names(text, jsonb) to authenticated;

/* ---------- 5. The answers readers get ---------- */

-- A function's columns can't change in place, so the two lists are dropped and made again with the
-- same rights. name_en and name_ro stay for the apps on people's phones.
drop function public.story_list_genres();

/** story_list_genres: the genres in use, for Discover's genre filter (S1-E3-01). New in S1-E18-16:
 *  names, each name by language code. Nothing else changes. */
create function public.story_list_genres()
returns table (slug text, name_en text, name_ro text, group_key text, story_count bigint, names jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with visible as (
    select listed.genre_slugs
    from public.listed_stories('updated', null, null, null, null) as listed
    where cardinality(listed.genre_slugs) > 0
  ),
  used as (
    select used_slug, count(*) as story_count
    from visible cross join unnest(visible.genre_slugs) as used_slug
    group by used_slug
  )
  select genres.slug, genres.name_en, genres.name_ro, genres.group_key, used.story_count,
    public.names_by_language(genres.name_en, genres.name_ro, genres.names)
  from used
  join public.genres on genres.slug = used.used_slug
  where genres.minimum_rating = 'all_ages' or public.rating_allows(genres.minimum_rating)
  order by genres.position;
$$;
comment on function public.story_list_genres() is
  'The genres used by stories this reader may see, for Discover''s genre filter, with their name in every language (S1-E3-01, S1-E18-16).';
revoke all on function public.story_list_genres() from public;
grant execute on function public.story_list_genres() to anon, authenticated;

drop function public.story_list_moods();

/** story_list_moods: the moods in use, for Discover's mood filter (MOODS-1). New in S1-E18-16:
 *  names, each name by language code. Nothing else changes. */
create function public.story_list_moods()
returns table (slug text, name_en text, name_ro text, story_count bigint, names jsonb)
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
  select moods.slug, moods.name_en, moods.name_ro, used.story_count,
    public.names_by_language(moods.name_en, moods.name_ro, moods.names)
  from used
  join public.moods on moods.slug = used.used_slug
  order by moods.position;
$$;
comment on function public.story_list_moods() is
  'The moods used by stories this reader may see, for Discover''s mood filter, with their name in every language (MOODS-1, S1-E18-16).';
revoke all on function public.story_list_moods() from public;
grant execute on function public.story_list_moods() to anon, authenticated;

/** get_story_page: the public story page (S1-E3-05). New in S1-E18-16: each mood carries names, its
 *  name by language code, beside name_en and name_ro. Nothing else changes. */
create or replace function public.get_story_page(story_slug text)
returns jsonb
language plpgsql
stable security definer
set search_path = ''
as $$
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
    -- APPS-3d: the story's moods (MOODS-1, at most two) with their names, in the list's order.
    'moods', coalesce((
      select jsonb_agg(jsonb_build_object('slug', moods.slug, 'name_en', moods.name_en,
        'name_ro', moods.name_ro, 'names', public.names_by_language(moods.name_en, moods.name_ro, moods.names))
        order by moods.position)
      from public.moods where moods.slug = any (story.mood_slugs)), '[]'::jsonb),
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

/* ---------- 6. Search words of a tag on many stories ---------- */

create table public.story_search_waiting (
  story_id uuid primary key references public.stories (id) on delete cascade,
  created_at timestamptz not null default now()
);
comment on table public.story_search_waiting is
  'kind: platform
Stories whose search words wait to be written again after a tag''s name changed; emptied every minute (S1-E18-16).';
create index story_search_waiting_oldest on public.story_search_waiting (created_at);

alter table public.story_search_waiting enable row level security;

/**
 * Policy story_search_waiting_select_staff: staff who may view stories read the list.
 * Why: the same rule as the search rows themselves (QA-2a). Only the trigger and the job write.
 */
create policy story_search_waiting_select_staff
  on public.story_search_waiting
  for select
  to authenticated
  using ((select public.staff_may('stories', 'view')));
comment on policy story_search_waiting_select_staff on public.story_search_waiting is
  'Allows staff who may view stories to read which stories wait for new search words; only the trigger and the job write (S1-E18-16).';

revoke all on public.story_search_waiting from anon, authenticated;
grant select on public.story_search_waiting to authenticated;

/** story_search_from_tag: the trigger that keeps search in step with a tag and its names (S1-E5-04,
 *  QA-2a). New in S1-E18-16: a tag on more than 100 stories leaves them to the job below. */
create or replace function public.story_search_from_tag()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed_tag_id uuid;
  story_row record;
begin
  -- Step 1: which tag (tags.id, or tag_names.tag_id).
  if tg_table_name = 'tags' then
    changed_tag_id := coalesce(new.id, old.id);
  elsif tg_op = 'DELETE' then
    changed_tag_id := old.tag_id;
  else
    changed_tag_id := new.tag_id;
  end if;
  -- Step 2 (S1-E18-16): a tag on many stories hands them to the job of the next minute. Each story
  -- takes about 6 ms, so a tag on some thousand classics would run past the time a save may take.
  if (select count(*) from (select 1 from public.story_tags
      where story_tags.tag_id = changed_tag_id limit 101) as carried) > 100 then
    insert into public.story_search_waiting (story_id)
    select story_tags.story_id from public.story_tags where story_tags.tag_id = changed_tag_id
    on conflict (story_id) do nothing;
    return null;
  end if;
  -- Step 3: a tag on few stories refreshes them at once.
  for story_row in select story_id from public.story_tags where story_tags.tag_id = changed_tag_id loop
    perform public.refresh_story_search_document(story_row.story_id);
  end loop;
  return null;
end;
$$;

/**
 * refresh_waiting_story_search: writes the search words of the stories that wait, the oldest first.
 * Input: at_most, how many in one run. Returns: how many it did. Errors: none.
 * Where it fits: the pg_cron job refresh-waiting-story-search, once a minute.
 */
create function public.refresh_waiting_story_search(at_most integer default 300)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  waiting record;
  done_count integer := 0;
begin
  -- "skip locked" keeps two runs from doing the same story when one takes longer than a minute.
  for waiting in
    delete from public.story_search_waiting
    where story_search_waiting.story_id in (
      select oldest.story_id from public.story_search_waiting as oldest
      order by oldest.created_at
      limit at_most
      for update skip locked)
    returning story_search_waiting.story_id
  loop
    perform public.refresh_story_search_document(waiting.story_id);
    done_count := done_count + 1;
  end loop;
  return done_count;
end;
$$;
comment on function public.refresh_waiting_story_search(integer) is
  'Internal job, every minute: writes the search words of up to 300 stories that wait (S1-E18-16).';
revoke execute on function public.refresh_waiting_story_search(integer) from public, anon, authenticated;

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('refresh-waiting-story-search', '* * * * *',
  'select public.refresh_waiting_story_search()');
