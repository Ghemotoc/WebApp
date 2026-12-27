/*
 * S1-E5-40: a translation under an open license shows its translator and license (Charlie's story
 * of 27 Dec 2026).
 *
 * What it adds: classic_works.translation_rights can be 'open_licence', and the new column
 * translation_licence_url holds the license's own page at Creative Commons. The license's name comes
 * from that link (open_licence_name()), so the name and the link can never disagree.
 * Which licenses: CC BY and CC BY-SA in any version, and CC0. NC and ND are not part of the
 * story, so a link to one of those is refused.
 * Downloads (S1-E5-31): such a book may be downloaded, because the license lets everybody share the
 * translation in every country (LEGAL, 27 Dec 2026). Every other rule stays: the original's writer,
 * the source, no historical note. The file carries the license's own words.
 * What stays as it is: every other translation.
 * Who writes: staff through admin_save_classic_work(), and the loader (load-classic.sql). The table's
 * own rules refuse a half credit, whoever writes.
 * Who reads: the story page, through story_classic_author() and story_edition_json().
 *
 * Release: group 2. It changes classic_works, so the classics load must be quiet.
 */

/* ---------- 1. The license ---------- */

/*
 * open_licence_name(): the short name of a Creative Commons license, read from its link.
 *
 * Input: the link. Returns: "CC BY 4.0", "CC BY-SA 3.0 RO" or "CC0 1.0"; null for null and for any
 * other address. Errors: none.
 * Flow: the rules on classic_works below, story_classic_author() and story_edition_json().
 */
create function public.open_licence_name(licence_url text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when licence_url = 'https://creativecommons.org/publicdomain/zero/1.0/' then 'CC0 1.0'
    -- The link says the kind, the version and, for some older ones, the country.
    when licence_url ~ '^https://creativecommons\.org/licenses/(by|by-sa)/[1-4]\.[0-9]/([a-z]{2}/)?$' then
      rtrim('CC ' || upper(split_part(licence_url, '/', 5)) || ' ' || split_part(licence_url, '/', 6)
        || ' ' || upper(split_part(licence_url, '/', 7)))
  end;
$$;
comment on function public.open_licence_name(text) is
  'The short name of a CC BY, CC BY-SA or CC0 license from its link, or null for any other address (S1-E5-40).';
revoke execute on function public.open_licence_name(text) from public, anon, authenticated;

alter table public.classic_works
  add column translation_licence_url text,
  drop constraint classic_works_translation_rights_check,
  add constraint classic_works_translation_rights_check check (translation_rights in
    ('public_domain', 'signed_licence', 'made_for_platform', 'open_licence')),
  -- An open license always has its link, and nothing else has one.
  add constraint classic_works_open_licence_has_link check
    ((translation_rights is not distinct from 'open_licence') = (translation_licence_url is not null)),
  add constraint classic_works_open_licence_known check
    (translation_licence_url is null or public.open_licence_name(translation_licence_url) is not null),
  -- CC BY and CC BY-SA ask for the translator's name. CC0 doesn't.
  add constraint classic_works_open_licence_names_translator check
    (translation_licence_url is null or translator_name is not null
     or translation_licence_url = 'https://creativecommons.org/publicdomain/zero/1.0/');
comment on column public.classic_works.translation_rights is
  'Why a translated classic may be shown: public_domain (the translator''s rights have run out), signed_licence, made_for_platform, or open_licence (CC BY, CC BY-SA or CC0; S1-E5-40).';
comment on column public.classic_works.translation_licence_url is
  'The page of the open license a translation is under, only with translation_rights open_licence (S1-E5-40).';

/* ---------- 2. Saving ---------- */

/*
 * check_open_licence_details(): refuses a half credit with a hint the staff form can explain, before
 * the table's own rules would refuse it with a bare error.
 *
 * Input: the details from the form. Returns: nothing; any other translation passes untouched.
 * Errors: check_violation with the hint translation_licence_missing (no link, or not one of the
 * licenses above) or open_licence_translator_missing.
 * Flow: admin_save_classic_work().
 */
create function public.check_open_licence_details(details jsonb)
returns void
language plpgsql
immutable
set search_path = ''
as $$
declare
  licence_name text := public.open_licence_name(btrim(details ->> 'translation_licence_url'));
begin
  if details ->> 'translation_rights' is distinct from 'open_licence' then
    return;
  end if;
  if licence_name is null then
    raise exception 'Add the link of a CC BY, CC BY-SA or CC0 license.'
      using errcode = 'check_violation', hint = 'translation_licence_missing';
  end if;
  if licence_name <> 'CC0 1.0' and btrim(coalesce(details ->> 'translator_name', '')) = '' then
    raise exception 'Add the translator''s name.'
      using errcode = 'check_violation', hint = 'open_licence_translator_missing';
  end if;
end;
$$;
comment on function public.check_open_licence_details(jsonb) is
  'Internal: refuses an open-license translation without a known license link or, unless it is CC0, a translator (S1-E5-40).';
revoke execute on function public.check_open_licence_details(jsonb) from public, anon, authenticated;

/*
 * admin_save_classic_work(): unchanged but for the license link and the check above (S1-E11-16,
 * TRANSLATE-1d). Errors: as before, plus the two hints of check_open_licence_details().
 */
create or replace function public.admin_save_classic_work(details jsonb, target_story_id uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_values jsonb := case when target_story_id is null then null else public.classic_work_json(target_story_id) end;
  first_edition_id uuid;
  saved_story_id uuid;
begin
  perform public.require_classics_staff();
  -- Step 1: an edition (an existing one, or a new one that names its classic) is completed from
  -- its first edition.
  if target_story_id is null then
    first_edition_id := nullif(details ->> 'edition_of_story_id', '')::uuid;
  else
    select stories.edition_of_story_id into first_edition_id from public.stories where stories.id = target_story_id;
  end if;
  if first_edition_id is not null then
    details := public.classic_edition_details(first_edition_id, target_story_id, details);
  end if;
  perform public.check_open_licence_details(details);
  -- Step 2: the story itself (title, rating, category, author byline).
  saved_story_id := public.classic_upsert_story(target_story_id, details, public.classic_story_category(details));
  -- Step 3: the public-domain details, kept beside it. A person saved them, so they are checked.
  insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
    translator_name, translator_died_year, translation_rights, translation_licence_url, first_published_year,
    added_by_user_id, details_checked)
  values (saved_story_id, (details ->> 'kind')::public.classic_kind, details ->> 'original_language',
    btrim(details ->> 'source_title'), btrim(details ->> 'source_url'),
    nullif(btrim(coalesce(details ->> 'translator_name', '')), ''),
    (details ->> 'translator_died_year')::integer,
    nullif(details ->> 'translation_rights', ''),
    -- S1-E5-40: a link left over from another choice in the form is dropped, never kept.
    case when details ->> 'translation_rights' = 'open_licence' then btrim(details ->> 'translation_licence_url') end,
    (details ->> 'first_published_year')::integer, (select auth.uid()), true)
  on conflict (story_id) do update set kind = excluded.kind,
    original_language = excluded.original_language, source_title = excluded.source_title,
    source_url = excluded.source_url, translator_name = excluded.translator_name,
    translator_died_year = excluded.translator_died_year,
    translation_rights = excluded.translation_rights,
    translation_licence_url = excluded.translation_licence_url,
    first_published_year = excluded.first_published_year, details_checked = true;
  -- Step 4: the audit log, then the saved work.
  perform public.log_staff_action('classics.work_saved', 'stories', saved_story_id::text,
    public.classics_account_id(), null, before_values, public.classic_work_json(saved_story_id));
  return public.classic_work_json(saved_story_id);
end;
$$;

/* classic_work_json(): the staff page's work, now with the license link. An open license, like a
 * signed one, is an agreement, so the translator's year of death doesn't count. */
create or replace function public.classic_work_json(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'story_id', stories.id, 'slug', stories.slug, 'title', stories.title, 'blurb', stories.blurb,
    'language_code', stories.language_code, 'rating', stories.rating,
    'content_note', stories.content_note,
    'category_slug', (select categories.slug from public.categories where categories.id = stories.category_id),
    'author', jsonb_build_object('id', classic_authors.id, 'name', classic_authors.name,
      'died_year', classic_authors.died_year),
    'kind', works.kind, 'original_language', works.original_language,
    'source_title', works.source_title, 'source_url', works.source_url,
    'translator_name', works.translator_name, 'translator_died_year', works.translator_died_year,
    'translation_rights', works.translation_rights,
    -- S1-E5-40: the license of a translation under an open license, by its link.
    'translation_licence_url', works.translation_licence_url,
    'edition_of_story_id', stories.edition_of_story_id,
    'first_published_year', works.first_published_year,
    'details_checked', works.details_checked,
    'free_markets', public.classic_free_markets(classic_authors.died_year,
      case when works.translation_rights in ('signed_licence', 'made_for_platform', 'open_licence') then null
           else works.translator_died_year end,
      works.first_published_year, (now() at time zone 'Europe/Bucharest')::date),
    -- COUNTRY-1: the countries where readers can't find or open it.
    'hidden_in_countries', to_jsonb(stories.hidden_in_countries),
    'chapters', coalesce((
      select jsonb_agg(jsonb_build_object('code', chapters.code, 'title', chapters.draft_title,
          'word_count', chapters.word_count, 'status', chapters.status) order by chapters.position)
      from public.chapters
      where chapters.story_id = stories.id and chapters.deleted_at is null), '[]'::jsonb),
    -- Once any chapter has been live, the text can't be replaced, only corrected (16b).
    'was_published', exists (select 1 from public.chapters where chapters.story_id = stories.id
      and chapters.deleted_at is null and chapters.first_published_at is not null),
    'updated_at', greatest(stories.updated_at, works.updated_at))
  from public.stories
  join public.classic_works as works on works.story_id = stories.id
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  where stories.id = target_story_id and stories.deleted_at is null;
$$;

/* ---------- 3. Reading ---------- */

/* story_classic_author(): the story page's facts about a classic, now with the translation's license. */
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
    -- S1-E5-40: the credit an open license asks for; null for every other translation.
    'translation_licence_name', public.open_licence_name(works.translation_licence_url),
    'translation_licence_url', works.translation_licence_url,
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

/* story_edition_json(): the "About this edition" facts, now with the translation's license. */
create or replace function public.story_edition_json(story public.stories)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'original_language', coalesce(works.original_language, first_edition.language_code),
    'is_original', public.edition_is_original(story),
    'is_first_edition', story.edition_of_story_id is null,
    'first_edition_slug', first_edition.slug,
    'first_edition_language', first_edition.language_code,
    'chapters_in_story', (select count(*) from public.chapters
      where chapters.story_id = first_edition.id and public.chapter_is_readable(chapters.id)),
    'chapters_here', (select count(*) from public.chapters
      where chapters.story_id = story.id and public.chapter_is_readable(chapters.id)),
    'translator_name', works.translator_name,
    'is_classic', works.story_id is not null,
    'translation_rights', works.translation_rights,
    -- S1-E5-40: the license itself, for the "Rights" row.
    'translation_licence_name', public.open_licence_name(works.translation_licence_url),
    'translation_licence_url', works.translation_licence_url)
  from public.stories as first_edition
  left join public.classic_works as works on works.story_id = story.id
  where first_edition.id = coalesce(story.edition_of_story_id, story.id);
$$;

/* ---------- Which texts are translations ---------- */

/*
 * is_language_of_original(): is a text in the language its work was first written in?
 *
 * Why it exists: classic_works.original_language holds two or three letters ("zh"), a story's
 * language can say more ("zh-TW"). Compared letter by letter, 1,038 Chinese originals counted as
 * translations and had no download (CLASSICS, 27 Dec 2026).
 * Inputs: the text's language and the original's. Returns: true or false. Errors: none.
 * Flow: edition_is_original(), classic_translator_download_problem() and classic_download().
 */
create function public.is_language_of_original(text_language text, original_language text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  -- "zh-TW" is Chinese as written in Taiwan, "pt-BR" is Portuguese: the part before the hyphen counts.
  select split_part(lower(text_language), '-', 1) = original_language
    -- Classical Chinese has a code of its own, and classic_works calls it "zh".
    or (split_part(lower(text_language), '-', 1) in ('lzh', 'zh') and original_language in ('lzh', 'zh'));
$$;
comment on function public.is_language_of_original(text, text) is
  'Whether a text is in the language its work was first written in: zh-TW and lzh count as zh, pt-BR as pt (S1-E5-31).';
revoke execute on function public.is_language_of_original(text, text) from public, anon, authenticated;

/* edition_is_original(): it compared the first two letters, so "lzh" became "lz" and "fil" became
 * "fi", and an original was shown as a translation. */
create or replace function public.edition_is_original(edition public.stories)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select public.is_language_of_original(edition.language_code, works.original_language)
     from public.classic_works as works where works.story_id = edition.id),
    edition.edition_of_story_id is null);
$$;

/* classic_translator_download_problem(): an open license is a "yes" wherever the reader is, so the
 * translator's year of death doesn't count (LEGAL, 27 Dec 2026). The writer's rights are asked about
 * apart, in classic_writer_download_problem(). */
create or replace function public.classic_translator_download_problem(
  target_story_id uuid, confirmed text[], this_year integer)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when works.translation_rights = 'open_licence' then null
    when works.translation_rights in ('signed_licence', 'made_for_platform') then 'translation'
    when not public.is_language_of_original(stories.language_code, works.original_language)
         and works.translation_rights is distinct from 'public_domain' then 'translation'
    when 'free_where_readable' = any (confirmed) then null
    -- Everyone named as translator, collector or editor has been dead for 70 full years.
    when works.translator_name is not null then
      case when works.translator_died_year <= this_year - 71 then null else 'translator' end
    -- A translation that names nobody: we can't work it out, so a person confirms it.
    when not public.is_language_of_original(stories.language_code, works.original_language)
         and not 'translator_rights_ended' = any (confirmed) then 'translator'
  end
  from public.stories
  join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;

/* classic_download(): the facts of the publisher's page also hold the translation's own license
 * (LEGAL, 27 Dec 2026). Everything else is as in S1-E5-31. */
create or replace function public.classic_download(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  works public.classic_works;
  source public.classic_download_sources;
begin
  -- Step 1: the switch, then the book as this reader may open it now: country, age, blocks, hidden.
  if not public.is_feature_enabled('classic_downloads') then
    return null;
  end if;
  select * into story from public.reader_visible_story(story_slug);
  if not found or story.classic_author_id is null or story.visibility <> 'public' then
    return null;
  end if;
  -- Step 2: the check, the rights, and every chapter open to this reader.
  if not public.classic_download_is_checked(story.id)
     or public.classic_download_rights_problem(story.id) is not null
     or not public.classic_book_is_whole_here(story.id) then
    return null;
  end if;
  -- Step 3: the facts.
  select * into works from public.classic_works where classic_works.story_id = story.id;
  select * into source from public.classic_download_sources as sources
  where sources.id = public.classic_download_source_id(works.source_url);
  return jsonb_build_object(
    'version', public.classic_text_stamp(story.id),
    'page_text', source.page_text,
    'source_title', case when source.page_text <> 'unnamed' then works.source_title end,
    'source_url', case when source.page_text <> 'unnamed' then works.source_url end,
    'licence_name', source.licence_name,
    'licence_url', source.licence_url,
    'author', (select jsonb_build_object('name', classic_authors.name, 'is_collection', classic_authors.is_collection)
               from public.classic_authors where classic_authors.id = story.classic_author_id),
    'is_translation', not public.is_language_of_original(story.language_code, works.original_language),
    'original_language', works.original_language,
    'translator_name', works.translator_name,
    -- S1-E5-40: the license of the translation itself, for the publisher's page.
    'translation_licence_name', public.open_licence_name(works.translation_licence_url),
    'translation_licence_url', works.translation_licence_url,
    'first_published_year', works.first_published_year);
end;
$$;
