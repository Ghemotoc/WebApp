-- s1_e18_41_website_link_pictures: the pictures of the website's own shared links show whole headlines.
--
-- Story: S1-E18-41 (Sasha's list of 28 Dec 2026). Goes with the drawing code in supabase/functions/link-cards/.
-- Why: About us showed half a sentence ("Every story starts"), because the picture never got the colored
--   end of the headline ("tangled."). The new drawing also keeps a button on one line, the title of the
--   cover at the back in sight and long page titles whole, and drops the label "Information".
-- What it does: 1. gives the picture the whole headline; 2. draws the pictures again that change: the home
--   page's, the landing pages' and those of help pages and guides with a long title. Story pictures stay.
-- Personal data: none. Undo: put link_card_landing_details() back.

/* ---------- 1. The whole headline ---------- */

/**
 * link_card_landing_details: what the picture of a landing page may show, in one language.
 *
 * Inputs: the made-up ID of a page version and a language (link_card_landing_subject()).
 * Returns: the page's type, colors, headline (title and colored end), introduction and search fields; null
 *   when the page is taken down or the version isn't the one visitors read (or will read).
 * Errors: none. Internal: called by link_card_details().
 */
create or replace function public.link_card_landing_details(subject uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  version_row public.landing_page_versions;
  found_version_id uuid;
  card_language text;
  page_type text;
  hero jsonb;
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
  select pages.page_type into page_type from public.landing_pages as pages
  where pages.id = version_row.page_id and pages.archived_at is null;
  if page_type is null
     or (version_row.take_down_on is not null and version_row.take_down_on <= public.romania_today())
     or not (version_row.show_from > public.romania_today()
             or (public.landing_page_live_version(version_row.page_id)).id = version_row.id) then
    return null;
  end if;
  -- Step 3: the hero block, the one the page's words come from.
  select block into hero
  from jsonb_array_elements(case when jsonb_typeof(version_row.content -> 'blocks') = 'array'
                                 then version_row.content -> 'blocks' else '[]'::jsonb end) as block
  where block ->> 'kind' = 'hero'
  limit 1;
  -- Step 4: the card's words: the hero in Romanian and English (the page's own fallback) and in the
  -- card's language. The headline is the title and, when the page has one, its colored end.
  return jsonb_build_object(
    'kind', 'landing',
    'language', card_language,
    'page_type', page_type,
    'theme', version_row.content -> 'theme',
    'hero', (
      select jsonb_object_agg(wanted.code,
        jsonb_build_object('title', hero #> array[wanted.code, 'title'], 'intro', hero #> array[wanted.code, 'intro'])
        || case when coalesce(hero #>> array[wanted.code, 'title_accent'], '') = '' then '{}'::jsonb
                else jsonb_build_object('title_accent', hero #> array[wanted.code, 'title_accent']) end)
      from (select 'ro' as code union select 'en' union select card_language) as wanted),
    'search', version_row.content -> 'search');
end;
$$;

comment on function public.link_card_landing_details(uuid) is
  'Internal: what the link picture of a landing page may show, with the colored end of its headline; null when the page isn''t live or waiting (NEWLOOK-13b, S1-E18-41).';

/* ---------- 2. The old pictures, once ---------- */

/**
 * redraw_website_link_pictures: makes the website's pictures that the new drawing changes due again, once.
 * The empty version makes the worker draw a picture even when its words are the same. The old picture stays
 * until the new one is ready. A title of 40 letters or fewer was never cut, so its picture stays.
 *
 * Input: the moment to wait for, so that the new drawing code is in place.
 * Returns: how many pictures are due; 0 while it waits. Errors: none.
 * Internal: pg_cron, every five minutes; it removes its own job after the one time it works.
 */
create function public.redraw_website_link_pictures(not_before timestamptz) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  due integer;
begin
  -- Step 1: too early.
  if now() < not_before then
    return 0;
  end if;
  -- Step 2: the home page's, every landing page's, and those of help pages and guides with a long title.
  update public.link_cards set stale = true, drawn_version = null
  where link_cards.subject_kind in ('site', 'landing')
     or (link_cards.subject_kind in ('help', 'guide') and exists (
           select 1 from public.cms_versions
           where cms_versions.id = link_cards.subject_id
             and char_length(cms_versions.content ->> 'title') > 40));
  get diagnostics due = row_count;
  -- Step 3: once is enough.
  perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'redraw-website-link-pictures';
  return due;
end;
$$;

revoke execute on function public.redraw_website_link_pictures(timestamptz) from public, anon, authenticated;
comment on function public.redraw_website_link_pictures(timestamptz) is
  'Internal: draws the link pictures of the home page, landing pages and long help and guide titles again, once, then removes its own job (S1-E18-41); pg_cron.';

-- Half an hour leaves the link-cards Edge Function time to be deployed.
select cron.schedule('redraw-website-link-pictures', '*/5 * * * *',
  format('select public.redraw_website_link_pictures(%L)', now() + interval '30 minutes'));
