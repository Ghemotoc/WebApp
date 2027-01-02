-- The link pictures of the home page, sign-up, help pages, writing guides and landing pages take the color
-- of their page and show a piece of it (S1-E18-65; Robert, 2 January 2027; Sasha's page table, same day).
--
-- What a picture shows is the public, published content of its page, as before. This migration only changes
-- which fields go to the drawing (supabase/functions/link-cards/page-content.ts) and has each of these
-- pictures drawn once more. Who may ask for a picture stays the same.

/**
 * link_card_landing_block: the parts of a landing page's block that a link picture shows.
 *
 * Inputs: the block as stored, and the picture's language. Returns: the block's kind, color and showcase,
 * and its words in Romanian and English (the page's own fallback) and in the picture's language; null for
 * no block. Errors: none.
 * Internal: link_card_landing_details().
 */
create function public.link_card_landing_block(block jsonb, card_language text) returns jsonb
language sql immutable set search_path = ''
as $$
  select jsonb_object_agg(parts.key, parts.value)
  from jsonb_each(case when jsonb_typeof(block) = 'object' then block else '{}'::jsonb end) as parts
  where parts.key in ('kind', 'tint', 'showcase', 'ro', 'en', card_language);
$$;
revoke execute on function public.link_card_landing_block(jsonb, text) from public, anon, authenticated;
comment on function public.link_card_landing_block(jsonb, text) is
  'Internal: the parts of a landing page''s block that its link picture shows, in the picture''s language with Romanian and English behind it (S1-E18-65).';

/**
 * link_card_landing_details: what a landing page's link picture shows in one language.
 *
 * Input: the picture's subject, a made-up ID for a version and a language. Returns: the details; null when
 * the page isn't live (or waiting) with this version, or is taken down. Errors: none.
 * Internal: link_card_details().
 */
create or replace function public.link_card_landing_details(subject uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  version_row public.landing_page_versions;
  found_version_id uuid;
  card_language text;
  page_type text;
  page_slug text;
  blocks jsonb;
  hero jsonb;
  tool jsonb;
begin
  -- Step 1: which version and language the made-up ID stands for (published versions are few).
  -- PL/pgSQL takes a row variable only on its own in an INTO list, so the row is read after.
  select versions.id, wanted.language into found_version_id, card_language
  from public.landing_page_versions as versions
  cross join unnest(public.link_card_landing_languages(versions.content)) as wanted(language)
  where versions.status = 'published'
    and public.link_card_landing_subject(versions.id, wanted.language) = subject
  limit 1;
  if card_language is null then
    return null;
  end if;
  select * into version_row from public.landing_page_versions where id = found_version_id;
  -- Step 2: the page is live (or waiting) with this version, and not taken down.
  select pages.page_type, pages.slug into page_type, page_slug from public.landing_pages as pages
  where pages.id = version_row.page_id and pages.archived_at is null;
  if page_type is null
     or (version_row.take_down_on is not null and version_row.take_down_on <= public.romania_today())
     or not (version_row.show_from > public.romania_today()
             or (public.landing_page_live_version(version_row.page_id)).id = version_row.id) then
    return null;
  end if;
  -- Step 3: the hero, which gives the color and the words, and the tool under it when the hero shows one.
  blocks := case when jsonb_typeof(version_row.content -> 'blocks') = 'array'
                 then version_row.content -> 'blocks' else '[]'::jsonb end;
  select found.block into hero
  from jsonb_array_elements(blocks) with ordinality as found(block, place)
  where found.block ->> 'kind' = 'hero'
  order by found.place
  limit 1;
  if hero ->> 'showcase' = 'tool' then
    select found.block into tool
    from jsonb_array_elements(blocks) with ordinality as found(block, place)
    where found.block ->> 'kind' in ('try_reader', 'try_editor', 'try_play', 'try_recipe', 'try_atlas',
                                     'try_space', 'try_comments', 'class_room')
    order by found.place
    limit 1;
  end if;
  return jsonb_build_object(
    'kind', 'landing',
    'language', card_language,
    'page_type', page_type,
    -- The plans page's picture leaves its offers out.
    'page', page_slug,
    'hero', coalesce(public.link_card_landing_block(hero, card_language), '{}'::jsonb),
    'tool', public.link_card_landing_block(tool, card_language),
    -- Step 4: the wall of covers on About us shows classics for everyone.
    'covers', case when hero ->> 'showcase' = 'cover_wall' then public.link_card_site_covers(card_language) end);
end;
$$;
comment on function public.link_card_landing_details(uuid) is
  'Internal: what a live landing page''s link picture shows in one language: its hero, the tool under it and, for a wall of covers, two classics for everyone (S1-E18-65).';

/**
 * link_card_guide_details: what a writing guide's link picture shows.
 *
 * Input: the guide's version. Returns: its title, the line under it, its area's key (the color) and its
 * first two steps; null when visitors can't read this version. Errors: none.
 * Internal: link_card_details().
 */
create or replace function public.link_card_guide_details(version_id uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  version_row public.cms_versions;
begin
  select * into version_row from public.cms_versions
  where cms_versions.id = version_id and cms_versions.content_kind = 'guide';
  if not found or not public.link_card_cms_version_counts(version_row) then
    return null;
  end if;
  return jsonb_build_object(
    'kind', 'guide',
    'language', version_row.language_code,
    'title', version_row.content -> 'title',
    'subtitle', version_row.content -> 'subtitle',
    'summary', version_row.content -> 'summary',
    'area', version_row.content -> 'area',
    'headings', jsonb_build_array(version_row.content #> '{steps,0,heading}', version_row.content #> '{steps,1,heading}'));
end;
$$;
comment on function public.link_card_guide_details(uuid) is
  'Internal: what a live writing guide''s link picture shows: title, line, the key of its area and its first two steps (S1-E18-65).';

/**
 * link_card_one_a_language_details: what the home page's, sign-up's and the invitation's picture shows.
 *
 * Inputs: the kind (site, join or invite) and the made-up ID of a language. Returns: the details; null for
 * an unknown language or while the home page has no words. Errors: none.
 * Internal: link_card_details().
 */
create or replace function public.link_card_one_a_language_details(kind text, subject uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  card_language text := public.link_card_fixed_language(subject);
  home jsonb;
begin
  if card_language is null then
    return null;
  end if;
  -- The invitation's words are the picture's own (the locale files): it names no offer.
  if kind = 'invite' then
    return jsonb_build_object('kind', kind, 'language', card_language);
  end if;
  -- The home page's headline is the whole picture, so no books stand beside it.
  home := public.link_card_home_words(card_language);
  if home is null then
    return null;
  end if;
  return jsonb_build_object('kind', kind, 'language', card_language, 'home', home);
end;
$$;
comment on function public.link_card_one_a_language_details(text, uuid) is
  'Internal: what the link picture of the home page, sign-up or an invitation shows in one language (S1-E18-65).';

-- These pictures are drawn once more, half an hour from now, because the Edge Function goes out in the same
-- release. The old picture stays until the new one is ready, and a new picture gets a new address. The job
-- removes itself (docs/runbooks/scheduled-jobs.md).
select cron.schedule('redraw-link-pictures-once', '*/5 * * * *',
  format('select public.redraw_link_pictures_once(%L, %L)',
    array['site', 'join', 'landing', 'guide', 'help'],
    now() + interval '30 minutes'));
