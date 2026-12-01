/*
 * Migration: writing guides as their own kind of website content (story GUIDES-1; Robert approved
 * the guide designs and the build on 28 Nov 2026, 23:06 UTC; spec "Guides: writing guides
 * research, content, pages and staff tools").
 *
 * Craft guides ("How to start a story") are staff-written website pages, like help pages, but
 * they must never mix with the help pages' how-tos. So they get three new kinds in the one CMS
 * table, cms_versions, and their own staff area:
 *   guide         one guide: title, card line, area, level, order, reading minutes, intro,
 *                 numbered steps, an optional classic example, "Try it", related guides ("Next"),
 *                 author, review date and search fields
 *   guide_area    one of the areas guides are grouped in (Start, Characters, …): title, line and
 *                 order; the entry "home" holds the Guides home page's own title and line
 *   guide_author  a staff member credited on guides: name, role line and short bio (Robert,
 *                 28 Nov 2026: the team member who creates a guide is credited; staff opt in)
 * Guides are English first (Robert, 28 Nov 2026, 20:15 UTC): a guide is one shared page per
 * language (no country wording), and a language without a full translation shows the English
 * page (LOCALISE-2), as every other CMS page does.
 *
 * What it adds:
 *   cms_versions kinds              guide, guide_area, guide_author
 *   staff_role_areas                guides (owner, admin and content editor write and review),
 *                                   guides_publish (owner and admin publish; Robert, 28 Nov 2026)
 *   cms_versions_select_guides_staff  the Guides area reads guide versions
 *   guide_reviews                   the review of one guide draft: asked by, approved or sent back
 *   cms_guide_kind_problems()       what stops a guide, area or author from being published
 *   cms_content_problems()          as before, plus the three guide kinds
 *   cms_entry_problem()             as before, plus the three guide kinds (shared pages only)
 *   published_guides()              the live guides for a visitor's country and language
 *   admin_save_guide_draft(), admin_request_guide_review(), admin_review_guide(),
 *   admin_publish_guide(), admin_unpublish_guide(), admin_restore_guide_version()
 *                                   the staff editor's actions, each written to the audit log
 * Called by: src/features/website/api/websiteContentStore.ts (published_guides) and the staff
 *   guides editor (GUIDES-4). The public pages, sitemap and app bands come in GUIDES-2, 3 and 5.
 */

/* ---------- 1. Three new kinds of website content ---------- */

alter table public.cms_versions drop constraint cms_versions_kind_is_known;
alter table public.cms_versions add constraint cms_versions_kind_is_known check (
  content_kind in ('home_page', 'notice', 'help_page', 'question', 'guide', 'guide_area', 'guide_author')
);

comment on table public.cms_versions is 'kind: platform
Every version of the website''s pages, notices, help pages, questions and writing guides (with their areas and authors). One page per entry, translated per language; market_code is null for the shared page and set only for wording one country needs (S1-E11-06, 10, 12; LOCALISE-1; GUIDES-1). Staff-written site copy, not user content; user_id is the staff member who saved it.';

/**
 * cms_entry_problem: a reason word when a draft's place is wrong, or null when it is fine.
 * Input: the kind, the entry's address (key), the country (null for the shared page) and the
 *   language. Returns: unknown_kind, bad_address, unknown_market or unknown_language.
 * Guides, guide areas and guide authors are shared pages only (GUIDES-1: no country wording for
 * guides), in a language the interface has.
 * Where it fits: admin_save_cms_draft() and admin_save_guide_draft() check it before saving.
 */
create or replace function public.cms_entry_problem(wanted_kind text, wanted_key text, wanted_market text, wanted_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $_$
  select case
    when wanted_kind not in ('home_page', 'notice', 'help_page', 'question', 'guide', 'guide_area', 'guide_author')
      then 'unknown_kind'
    when wanted_key !~ '^[a-z0-9][a-z0-9-]{0,59}$' then 'bad_address'
    when wanted_kind = 'home_page' and wanted_key <> 'home' then 'bad_address'
    -- A guide never takes the Guides home page's address, so /guides/home stays free of doubt,
    -- and no area takes "authors", the address of the author pages (/guides/authors/<name>).
    when wanted_kind = 'guide' and wanted_key = 'home' then 'bad_address'
    when wanted_kind = 'guide_area' and wanted_key = 'authors' then 'bad_address'
    -- GUIDES-1: guides have no wording for one country.
    when wanted_kind in ('guide', 'guide_area', 'guide_author') and wanted_market is not null then 'unknown_market'
    when wanted_market is not null
      and not exists (select 1 from public.markets where country_code = wanted_market) then 'unknown_market'
    when wanted_kind = 'notice' and wanted_language is not null then 'unknown_language'
    when wanted_kind <> 'notice' and wanted_market is null and not exists (
      select 1 from public.languages where code = wanted_language and is_interface
    ) then 'unknown_language'
    when wanted_kind <> 'notice' and wanted_market is not null and not exists (
      select 1 from public.markets
      where country_code = wanted_market and wanted_language = any (languages)
    ) then 'unknown_language'
  end;
$_$;

comment on function public.cms_entry_problem(text, text, text, text) is
  'Internal: a reason word when a draft''s place is wrong (S1-E11-06; guide kinds GUIDES-1).';

/* ---------- 2. Who may write, review and publish guides ---------- */

-- Content editors draft and review guides; only the owner and admins publish them (Robert,
-- 28 Nov 2026, answering the spec's question). Both are areas, so a custom role can hold them
-- (S1-E11-33).
insert into public.staff_role_areas (area, role, access, required_permission) values
  ('guides', 'owner', 'act', null),
  ('guides', 'admin', 'act', null),
  ('guides', 'content_editor', 'act', null),
  ('guides_publish', 'owner', 'act', null),
  ('guides_publish', 'admin', 'act', null)
on conflict (role, area) do nothing;

/**
 * Policy cms_versions_select_guides_staff: staff with the Guides area read every guide, guide area
 * and guide author version, drafts and earlier versions included.
 * Why: content editors write and review guides (GUIDES-4) but have no website CMS area, so
 * cms_versions_select_staff alone would hide guides from them. Other kinds stay with that policy.
 */
create policy cms_versions_select_guides_staff
  on public.cms_versions for select to authenticated
  using (
    content_kind in ('guide', 'guide_area', 'guide_author')
    and (select public.staff_may('guides', 'view'))
  );

comment on policy cms_versions_select_guides_staff on public.cms_versions is
  'Allows owner, admin and content editor, in a staff session, to read every guide, guide area and guide author version (GUIDES-1).';

/**
 * require_guides_staff: refuses anyone who may not write guides, or (publishing true) publish them.
 * Input: publishing, true for publish, unpublish and restore. Errors: insufficient_privilege.
 * Where it fits: the first step of every admin_*guide* function below.
 */
create function public.require_guides_staff(publishing boolean)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: drafting and reviewing need the Guides area (owner, admin, content editor).
  if not public.staff_may('guides', 'act') then
    raise exception 'Only staff with the Guides area can write guides.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: publishing needs the publishing area too (owner and admin; Robert, 28 Nov 2026).
  if publishing and not public.staff_may('guides_publish', 'act') then
    raise exception 'Only the owner and admins can publish guides.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed_to_publish';
  end if;
end;
$$;

comment on function public.require_guides_staff(boolean) is
  'Internal: refuses anyone who may not write guides, or publish them (GUIDES-1).';
revoke execute on function public.require_guides_staff(boolean) from public, anon, authenticated;

/* ---------- 3. Reviews ---------- */

create table public.guide_reviews (
  -- The guide draft under review: one review per draft version.
  version_id uuid primary key references public.cms_versions (id) on delete cascade,
  -- The staff member who asked for the review (the owner column, CLAUDE.md conventions).
  user_id uuid not null references public.profiles (id),
  -- Who approved it or sent it back, and when.
  reviewer_user_id uuid references public.profiles (id),
  state text not null default 'waiting',
  note_text text,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint guide_reviews_state_is_known check (state in ('waiting', 'approved', 'sent_back')),
  constraint guide_reviews_note_fits check (note_text is null or char_length(note_text) <= 1000),
  constraint guide_reviews_sent_back_has_a_note check (state <> 'sent_back' or btrim(coalesce(note_text, '')) <> '')
);

comment on table public.guide_reviews is 'kind: staff
The review of one guide draft: who asked, who approved it or sent it back with a note, and when (GUIDES-1, GUIDES-4). Content editors draft and review; the author never approves their own guide. Written only by the admin_*guide* functions.';

create index guide_reviews_user_id_idx on public.guide_reviews (user_id);
create index guide_reviews_reviewer_user_id_idx on public.guide_reviews (reviewer_user_id);

create trigger guide_reviews_set_updated_at before update on public.guide_reviews
  for each row execute function public.set_updated_at();

alter table public.guide_reviews enable row level security;

/**
 * Policy guide_reviews_select_staff: staff with the Guides area read every review.
 * Why: the editor's "Waiting for review" tab lists them (GUIDES-4). Nobody else sees them.
 */
create policy guide_reviews_select_staff on public.guide_reviews
  for select to authenticated
  using ((select public.staff_may('guides', 'view')));
comment on policy guide_reviews_select_staff on public.guide_reviews is
  'Allows owner, admin and content editor, in a staff session, to read guide reviews; nobody else (GUIDES-1).';

-- Reads only: rows are written by admin_request_guide_review() and admin_review_guide().
grant select on public.guide_reviews to authenticated;

/* ---------- 4. What a guide needs before it is published ---------- */

/**
 * cms_guide_steps_problems: the numbered steps of a guide: one to ten, each with a heading of up
 * to 120 characters and a body of up to 2,000 (safe Markdown, links checked).
 * Input: the steps (a JSON list). Returns: field:problem pairs, steps.<n>.<field> counting from 1.
 * Where it fits: cms_guide_kind_problems() for a guide.
 */
create function public.cms_guide_steps_problems(steps jsonb)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  step jsonb;
  place integer := 0;
begin
  -- Step 1: a list of one to ten steps.
  if steps is null or jsonb_typeof(steps) <> 'array' or jsonb_array_length(steps) = 0 then
    return array['steps:empty'];
  end if;
  if jsonb_array_length(steps) > 10 then
    problems := problems || 'steps:too_many'::text;
  end if;
  -- Step 2: each step's heading and body.
  for step in select value from jsonb_array_elements(steps) loop
    place := place + 1;
    problems := problems
      || public.cms_text_problem(step ->> 'heading', 'steps.' || place || '.heading', 120)
      || public.cms_text_problem(step ->> 'body', 'steps.' || place || '.body', 2000)
      || public.cms_link_problems(step ->> 'body', null, 'steps.' || place || '.body');
  end loop;
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_guide_steps_problems(jsonb) is
  'Internal: a guide''s numbered steps, one to ten, each with a heading and a body (GUIDES-1).';
revoke execute on function public.cms_guide_steps_problems(jsonb) from public, anon, authenticated;

/**
 * cms_guide_extra_problems: a guide's optional parts: the classic example, "Try it", the related
 * guides ("Next") and the review date.
 * Input: the guide's content. Returns: field:problem pairs.
 * Where it fits: cms_guide_kind_problems() for a guide.
 */
create function public.cms_guide_extra_problems(body jsonb)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
begin
  -- Step 1: a classic example, when there is one: the book, its author and the lines about it.
  if body ? 'example' and jsonb_typeof(body -> 'example') = 'object' then
    problems := problems
      || public.cms_text_problem(body -> 'example' ->> 'title', 'example.title', 120)
      || public.cms_text_problem(body -> 'example' ->> 'author', 'example.author', 80)
      || public.cms_text_problem(body -> 'example' ->> 'text', 'example.text', 600);
  end if;
  -- Step 2: "Try it" is required: a short exercise with its minutes (the board A13).
  problems := problems
    || public.cms_text_problem(body -> 'tryIt' ->> 'title', 'tryIt.title', 80)
    || public.cms_text_problem(body -> 'tryIt' ->> 'text', 'tryIt.text', 800);
  if coalesce(body -> 'tryIt' ->> 'minutes', '') !~ '^[0-9]{1,2}$'
    or (body -> 'tryIt' ->> 'minutes')::integer not between 1 and 60 then
    problems := problems || 'tryIt.minutes:invalid'::text;
  end if;
  -- Step 3: up to three related guides, by address.
  if body ? 'related' and (jsonb_typeof(body -> 'related') <> 'array' or jsonb_array_length(body -> 'related') > 3) then
    problems := problems || 'related:invalid'::text;
  end if;
  -- Step 4: the date the guide is next checked (the "Due for review" tab, GUIDES-4).
  if coalesce(body ->> 'reviewBy', '') !~ '^\d{4}-\d{2}-\d{2}$' then
    problems := problems || 'reviewBy:empty'::text;
  end if;
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_guide_extra_problems(jsonb) is
  'Internal: a guide''s classic example, Try it, related guides and review date (GUIDES-1).';
revoke execute on function public.cms_guide_extra_problems(jsonb) from public, anon, authenticated;

/**
 * cms_guide_problems: what stops one guide from being published.
 * Input: the guide's content. Returns: field:problem pairs (empty, too_long, invalid, unknown).
 * The area and the author must be live, so a guide never points at a page that isn't there.
 * Where it fits: cms_guide_kind_problems().
 */
create function public.cms_guide_problems(body jsonb)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
begin
  -- Step 1: the words: title, card line, the line under the title (optional) and the intro.
  problems := problems
    || public.cms_text_problem(body ->> 'title', 'title', 80)
    || public.cms_text_problem(body ->> 'summary', 'summary', 140)
    || public.cms_text_problem(body ->> 'intro', 'intro', 1500)
    || public.cms_link_problems(body ->> 'intro', null, 'intro');
  if char_length(coalesce(body ->> 'subtitle', '')) > 200 then
    problems := problems || 'subtitle:too_long'::text;
  end if;
  -- Step 2: where it sits: a live area, a level, its place in the area and its reading minutes.
  if not exists (
    select 1 from public.cms_live_versions('guide_area') as areas
    where areas.entry_key = body ->> 'area' and areas.entry_key <> 'home'
  ) then
    problems := problems || 'area:unknown'::text;
  end if;
  if coalesce(body ->> 'level', '') not in ('first_steps', 'going_further') then
    problems := problems || 'level:empty'::text;
  end if;
  if coalesce(body ->> 'order', '') !~ '^[0-9]{1,3}$' then
    problems := problems || 'order:invalid'::text;
  end if;
  if coalesce(body ->> 'minutes', '') !~ '^[0-9]{1,2}$' or (body ->> 'minutes')::integer not between 1 and 30 then
    problems := problems || 'minutes:invalid'::text;
  end if;
  -- Step 3: a live author (a real person, never a made-up one; spec, search research).
  if not exists (
    select 1 from public.cms_live_versions('guide_author') as authors
    where authors.entry_key = body ->> 'author'
  ) then
    problems := problems || 'author:unknown'::text;
  end if;
  -- Step 4: the steps, the optional parts and the search fields.
  problems := problems || public.cms_guide_steps_problems(body -> 'steps')
    || public.cms_guide_extra_problems(body)
    || public.cms_search_problems(body -> 'search');
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_guide_problems(jsonb) is
  'Internal: what stops a writing guide from being published (GUIDES-1).';
revoke execute on function public.cms_guide_problems(jsonb) from public, anon, authenticated;

/**
 * cms_guide_kind_problems: what stops a guide, a guide area or a guide author from being published.
 * Input: the kind and the content. Returns: field:problem pairs.
 * Where it fits: cms_content_problems(), which admin_publish_guide() calls.
 */
create function public.cms_guide_kind_problems(content_kind text, body jsonb)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Step 1: a guide has its own list.
  if content_kind = 'guide' then
    return public.cms_guide_problems(body);
  end if;
  -- Step 2: an area: its title, the line under it and its place among the areas.
  if content_kind = 'guide_area' then
    return array_remove(array[
      public.cms_text_problem(body ->> 'title', 'title', 60),
      public.cms_text_problem(body ->> 'summary', 'summary', 200),
      case when coalesce(body ->> 'order', '') !~ '^[0-9]{1,3}$' then 'order:invalid' end
    ], null) || public.cms_search_problems(body -> 'search');
  end if;
  -- Step 3: an author: their name, a role line and a short bio. No photo (board A15).
  return array_remove(array[
    public.cms_text_problem(body ->> 'name', 'name', 60),
    public.cms_text_problem(body ->> 'role', 'role', 80),
    public.cms_text_problem(body ->> 'bio', 'bio', 400)
  ], null);
end;
$$;

comment on function public.cms_guide_kind_problems(text, jsonb) is
  'Internal: what stops a guide, guide area or guide author from being published (GUIDES-1).';
revoke execute on function public.cms_guide_kind_problems(text, jsonb) from public, anon, authenticated;

/**
 * cms_content_problems: what stops a website content version from being published.
 * Input: the version. Returns: field:problem pairs. As before (S1-E11-06, S1-E11-37,
 * LOCALISE-1), plus the three guide kinds (GUIDES-1).
 * Where it fits: admin_publish_cms_version() and admin_publish_guide().
 */
create or replace function public.cms_content_problems(version_row public.cms_versions)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  body jsonb := version_row.content;
  problems text[] := array[]::text[];
  notice_languages text[];
  language text;
begin
  if version_row.content_kind = 'home_page' then
    -- A home page: its own fields, then its search fields (S1-E11-37).
    problems := public.cms_home_page_problems(body) || public.cms_search_problems(body -> 'search');
    -- The underlined word is no longer drawn and the editor no longer shows it (LOGO-2; Robert,
    -- 11 Nov 2026), so a page written from nothing (a new language) has none: not a problem.
    problems := array_remove(problems, 'underlinedWord:not_in_headline');
  elsif version_row.content_kind = 'question' then
    -- A question: the question, the answer (safe Markdown) and where it shows.
    problems := problems || public.cms_text_problem(body ->> 'question', 'question', 160)
      || public.cms_text_problem(body ->> 'answer', 'answer', 1500)
      || public.cms_link_problems(body ->> 'answer', version_row.market_code, 'answer');
    if coalesce(body ->> 'showOn', '') not in ('home', 'help', 'both') then problems := problems || 'showOn:empty'::text; end if;
  elsif version_row.content_kind = 'help_page' then
    -- A help page: its title, section and body (safe Markdown), then its search fields.
    problems := problems || public.cms_text_problem(body ->> 'title', 'title', 80)
      || public.cms_text_problem(body ->> 'section', 'section', 40)
      || public.cms_text_problem(body ->> 'body', 'body', 20000)
      || public.cms_link_problems(body ->> 'body', version_row.market_code, 'body')
      || public.cms_search_problems(body -> 'search');
  elsif version_row.content_kind in ('guide', 'guide_area', 'guide_author') then
    -- A writing guide, a guide area or a guide author (GUIDES-1): their own fields.
    problems := public.cms_guide_kind_problems(version_row.content_kind, body);
  else
    -- A notice: a country's notice needs the text in every language of that country (S1-E11-10
    -- criterion 2); a shared notice needs English, and any other language only fits the length.
    if version_row.market_code is null then
      problems := problems || public.cms_text_problem(body -> 'texts' ->> 'en', 'texts.en', 120);
      select array_agg(languages.code order by languages.code) into notice_languages
      from public.languages where languages.is_interface and languages.code <> 'en';
      foreach language in array coalesce(notice_languages, array[]::text[]) loop
        if char_length(coalesce(body -> 'texts' ->> language, '')) > 120 then
          problems := problems || ('texts.' || language || ':too_long');
        end if;
      end loop;
    else
      select markets.languages into notice_languages from public.markets where markets.country_code = version_row.market_code;
      foreach language in array coalesce(notice_languages, array[]::text[]) loop
        problems := problems || public.cms_text_problem(body -> 'texts' ->> language, 'texts.' || language, 120);
      end loop;
    end if;
    if coalesce(body ->> 'noticeType', '') not in ('news', 'contest', 'important') then problems := problems || 'noticeType:empty'::text; end if;
    if coalesce(body ->> 'showOn', '') not in ('all', 'home') then problems := problems || 'showOn:empty'::text; end if;
    if coalesce(body ->> 'link', '') <> '' then
      problems := problems || public.cms_link_problems('](' || (body ->> 'link') || ')', version_row.market_code, 'link');
    end if;
  end if;
  problems := array_remove(problems, null);
  -- LOCALISE-1: a translation of the shared page may leave fields empty once there is an English
  -- page to fill them from.
  if version_row.market_code is null and version_row.language_code is not null
    and version_row.language_code <> 'en'
    and exists (
      select 1 from public.cms_versions as english
      where english.content_kind = version_row.content_kind and english.entry_key = version_row.entry_key
        and english.market_code is null and english.language_code = 'en' and not english.is_removal
    ) then
    problems := array(select problem from unnest(problems) as listed (problem) where problem not like '%:empty');
  end if;
  return problems;
end;
$$;

comment on function public.cms_content_problems(public.cms_versions) is
  'What stops a website content version from being published: field:problem pairs (S1-E11-06; search fields S1-E11-37; guides GUIDES-1).';

/* ---------- 5. Reading live guides ---------- */

/**
 * published_guides: the live guides a visitor sees, in their language or else in English.
 * Input: the visitor's country (from the connection, may be null), the wanted language and,
 *   optionally, one area's address. Returns: one row per guide: its address, the language shown,
 *   its content (without the review date, which is staff business) and the day it last changed.
 * A guide whose translation leaves anything out shows in English (LOCALISE-2, through
 * website_content()). Drafts and scheduled versions are never returned (GUIDES-1 criterion 3).
 * Where it fits: the Guides pages (GUIDES-2), the sitemap (GUIDES-3) and the app bands (GUIDES-5)
 * read it through websiteContentStore.ts.
 */
create function public.published_guides(visitor_country text default null, wanted_language text default null, wanted_area text default null)
returns table (entry_key text, language_code text, content jsonb, updated_on date)
language sql
stable
security definer
set search_path = ''
as $$
  select live.entry_key, live.language_code, live.content - 'reviewBy', live.show_from
  from public.website_content('guide', visitor_country, wanted_language) as live
  where wanted_area is null or live.content ->> 'area' = wanted_area
  order by live.content ->> 'area', (live.content ->> 'order')::integer, live.entry_key;
$$;

comment on function public.published_guides(text, text, text) is
  'The live writing guides for a visitor''s country and language, English when a translation is missing; never drafts (GUIDES-1).';
revoke execute on function public.published_guides(text, text, text) from public;
grant execute on function public.published_guides(text, text, text) to anon, authenticated;

/* ---------- 6. The staff editor's actions ---------- */

/**
 * admin_save_guide_draft: saves the draft of a guide, a guide area or a guide author.
 * Input: the kind, the address, the language, the content and an optional "show from" date.
 * Returns: the draft's id. A saved draft needs a new review: any earlier review of it is cleared.
 * Errors: insufficient_privilege without the Guides area; check_violation (hint: the reason
 *   word) for a wrong kind, address or language.
 * Logged: guide.saved, with the draft before and after (GUIDES-4 criterion 4).
 * Where it fits: the staff Guides editor (GUIDES-4) → websiteContentEditor.ts → here.
 */
create function public.admin_save_guide_draft(content_kind text, entry_key text, language_code text, new_content jsonb, new_show_from date default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  place_problem text;
  earlier public.cms_versions;
  draft_id uuid;
begin
  perform public.require_guides_staff(false);
  -- Step 1: only the three guide kinds, on a shared page in a known language.
  if content_kind not in ('guide', 'guide_area', 'guide_author') then
    raise exception 'This editor saves guides only.' using errcode = 'check_violation', hint = 'unknown_kind';
  end if;
  place_problem := public.cms_entry_problem(content_kind, entry_key, null, language_code);
  if place_problem is not null then
    raise exception 'This draft can''t be saved there.' using errcode = 'check_violation', hint = place_problem;
  end if;
  -- Step 2: the draft as it was, for the log.
  select * into earlier from public.cms_versions as versions
  where versions.status = 'draft' and versions.content_kind = admin_save_guide_draft.content_kind
    and versions.entry_key = admin_save_guide_draft.entry_key and versions.market_code is null
    and versions.language_code = admin_save_guide_draft.language_code;
  -- Step 3: update the draft, or start one, and clear any earlier review of it.
  if earlier.id is not null then
    update public.cms_versions
    set content = coalesce(new_content, '{}'::jsonb), show_from = new_show_from, user_id = (select auth.uid())
    where id = earlier.id;
    delete from public.guide_reviews where version_id = earlier.id;
    draft_id := earlier.id;
  else
    insert into public.cms_versions (content_kind, entry_key, market_code, language_code, content, show_from, user_id)
    values (content_kind, entry_key, null, language_code, coalesce(new_content, '{}'::jsonb), new_show_from, (select auth.uid()))
    returning id into draft_id;
  end if;
  perform public.log_staff_action('guide.saved', 'cms_versions', draft_id::text, null, null,
    jsonb_build_object('content', earlier.content),
    jsonb_build_object('kind', content_kind, 'entry', entry_key, 'language', language_code, 'content', new_content));
  return draft_id;
end;
$$;

comment on function public.admin_save_guide_draft(text, text, text, jsonb, date) is
  'Saves a guide, guide area or guide author draft; Guides area; clears its review; logged (GUIDES-1).';
revoke execute on function public.admin_save_guide_draft(text, text, text, jsonb, date) from public, anon;
grant execute on function public.admin_save_guide_draft(text, text, text, jsonb, date) to authenticated;

/**
 * admin_request_guide_review: asks for a review of a guide draft.
 * Input: the draft's id. Errors: insufficient_privilege; no_data_found when there is no such
 *   guide draft. Logged: guide.review_asked.
 * Where it fits: "Ask for review" in the staff editor; the draft then shows under "Waiting for
 *   review" (GUIDES-4 criterion 1).
 */
create function public.admin_request_guide_review(version_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  draft public.cms_versions;
begin
  perform public.require_guides_staff(false);
  -- Step 1: a guide draft.
  select * into draft from public.cms_versions
  where id = version_id and status = 'draft' and content_kind = 'guide' for update;
  if draft.id is null then
    raise exception 'There is no guide draft with that id.' using errcode = 'no_data_found';
  end if;
  -- Step 2: waiting for review, asked by the caller (a new ask replaces an earlier answer).
  insert into public.guide_reviews (version_id, user_id, state)
  values (draft.id, (select auth.uid()), 'waiting')
  on conflict on constraint guide_reviews_pkey do update
  set user_id = excluded.user_id, state = 'waiting', reviewer_user_id = null, note_text = null, reviewed_at = null;
  perform public.log_staff_action('guide.review_asked', 'cms_versions', draft.id::text, null, null, null,
    jsonb_build_object('entry', draft.entry_key, 'language', draft.language_code));
end;
$$;

comment on function public.admin_request_guide_review(uuid) is
  'Asks for a review of a guide draft; Guides area; logged (GUIDES-1).';
revoke execute on function public.admin_request_guide_review(uuid) from public, anon;
grant execute on function public.admin_request_guide_review(uuid) to authenticated;

/**
 * admin_review_guide: approves a guide draft, or sends it back with a note.
 * Input: the draft's id, approved (true or false) and the note (required when sending back).
 * Errors: insufficient_privilege; no_data_found when nothing is waiting; check_violation with
 *   hint own_guide when the reviewer wrote the draft or asked for the review (GUIDES-4: the author
 *   cannot approve it), or note_needed when a sent-back draft has no note.
 * Logged: guide.approved or guide.sent_back, with the note.
 */
create function public.admin_review_guide(version_id uuid, approved boolean, review_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  draft public.cms_versions;
  review public.guide_reviews;
begin
  perform public.require_guides_staff(false);
  -- Step 1: a draft waiting for review.
  select * into draft from public.cms_versions where id = version_id and status = 'draft';
  select * into review from public.guide_reviews
  where guide_reviews.version_id = admin_review_guide.version_id and state = 'waiting' for update;
  if draft.id is null or review.version_id is null then
    raise exception 'Nothing is waiting for review there.' using errcode = 'no_data_found';
  end if;
  -- Step 2: never by the person who wrote it or asked (GUIDES-4 criterion 1).
  if (select auth.uid()) in (draft.user_id, review.user_id) then
    raise exception 'Someone else reviews this guide.' using errcode = 'check_violation', hint = 'own_guide';
  end if;
  if not approved and btrim(coalesce(review_note, '')) = '' then
    raise exception 'Say what to change.' using errcode = 'check_violation', hint = 'note_needed';
  end if;
  -- Step 3: the answer, and the log.
  update public.guide_reviews
  set state = case when approved then 'approved' else 'sent_back' end,
    reviewer_user_id = (select auth.uid()), note_text = nullif(btrim(coalesce(review_note, '')), ''), reviewed_at = now()
  where guide_reviews.version_id = draft.id;
  perform public.log_staff_action(case when approved then 'guide.approved' else 'guide.sent_back' end,
    'cms_versions', draft.id::text, null, review_note, null,
    jsonb_build_object('entry', draft.entry_key, 'language', draft.language_code));
end;
$$;

comment on function public.admin_review_guide(uuid, boolean, text) is
  'Approves a guide draft or sends it back with a note, never by its author; Guides area; logged (GUIDES-1).';
revoke execute on function public.admin_review_guide(uuid, boolean, text) from public, anon;
grant execute on function public.admin_review_guide(uuid, boolean, text) to authenticated;

/**
 * admin_publish_guide: publishes a guide, guide area or guide author draft from its "show from"
 * date (today when none or past).
 * Input: the draft's id. Returns: the day it goes live.
 * Errors: insufficient_privilege (hint not_allowed_to_publish for a content editor);
 *   no_data_found; check_violation listing the fields to fix in the hint (GUIDES-4 criterion 2).
 * Logged: guide.published, with what showed before and what will show.
 */
create function public.admin_publish_guide(version_id uuid)
returns date
language plpgsql
security definer
set search_path = ''
as $$
declare
  draft public.cms_versions;
  problems text[];
  goes_live date;
begin
  perform public.require_guides_staff(true);
  -- Step 1: the guide draft, locked so it is published once.
  select * into draft from public.cms_versions
  where id = version_id and status = 'draft' and content_kind in ('guide', 'guide_area', 'guide_author')
  for update;
  if draft.id is null then
    raise exception 'There is no guide draft with that id.' using errcode = 'no_data_found';
  end if;
  -- Step 2: refuse while a field is missing or wrong, listing every field to fix.
  problems := public.cms_content_problems(draft);
  if cardinality(problems) > 0 then
    raise exception 'Fix these fields before publishing.' using errcode = 'check_violation', hint = array_to_string(problems, ',');
  end if;
  -- Step 3: publish and log.
  goes_live := greatest(coalesce(draft.show_from, public.romania_today()), public.romania_today());
  perform public.log_staff_action('guide.published', 'cms_versions', draft.id::text, null, null,
    jsonb_build_object('content', public.cms_live_content_of(draft)),
    jsonb_build_object('kind', draft.content_kind, 'entry', draft.entry_key, 'language', draft.language_code,
      'show_from', goes_live, 'content', draft.content));
  update public.cms_versions
  set status = 'published', show_from = goes_live, published_at = clock_timestamp(), user_id = (select auth.uid())
  where id = draft.id;
  return goes_live;
end;
$$;

comment on function public.admin_publish_guide(uuid) is
  'Publishes a guide, guide area or guide author draft; owner and admin only; logged (GUIDES-1).';
revoke execute on function public.admin_publish_guide(uuid) from public, anon;
grant execute on function public.admin_publish_guide(uuid) to authenticated;

/**
 * admin_unpublish_guide: takes a guide, guide area or guide author down from today, in one
 * language. Earlier versions stay, so it can be restored.
 * Input: the kind, the address and the language. Errors: insufficient_privilege; no_data_found
 *   when nothing is live there. Logged: guide.unpublished, with what showed before.
 */
create function public.admin_unpublish_guide(content_kind text, entry_key text, language_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  live_content jsonb;
  removal_id uuid;
begin
  perform public.require_guides_staff(true);
  -- Step 1: what is live there now.
  select live.content into live_content
  from public.cms_live_versions(admin_unpublish_guide.content_kind) as live
  where live.entry_key = admin_unpublish_guide.entry_key and live.market_code is null
    and live.language_code = admin_unpublish_guide.language_code
    and admin_unpublish_guide.content_kind in ('guide', 'guide_area', 'guide_author');
  if live_content is null then
    raise exception 'Nothing is live there.' using errcode = 'no_data_found';
  end if;
  -- Step 2: a published removal from today hides it; clock_timestamp() so it counts as the latest
  -- even in the transaction that published it (as admin_remove_cms_entry()).
  insert into public.cms_versions (content_kind, entry_key, market_code, language_code, status, is_removal, show_from, user_id, published_at)
  values (content_kind, entry_key, null, language_code, 'published', true, public.romania_today(), (select auth.uid()), clock_timestamp())
  returning id into removal_id;
  perform public.log_staff_action('guide.unpublished', 'cms_versions', removal_id::text, null, null,
    jsonb_build_object('content', live_content),
    jsonb_build_object('kind', content_kind, 'entry', entry_key, 'language', language_code));
end;
$$;

comment on function public.admin_unpublish_guide(text, text, text) is
  'Takes a guide, guide area or guide author down from today; owner and admin only; logged (GUIDES-1).';
revoke execute on function public.admin_unpublish_guide(text, text, text) from public, anon;
grant execute on function public.admin_unpublish_guide(text, text, text) to authenticated;

/**
 * admin_restore_guide_version: brings an earlier published version back as the draft. Nothing
 * changes on the website until the draft is published again.
 * Input: the earlier version's id. Returns: the draft's id.
 * Errors: insufficient_privilege; no_data_found. Logged: guide.saved (through
 *   admin_save_guide_draft()) and guide.restored.
 */
create function public.admin_restore_guide_version(version_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  earlier public.cms_versions;
  draft_id uuid;
begin
  perform public.require_guides_staff(false);
  -- Step 1: an earlier guide version (a removal has nothing to restore).
  select * into earlier from public.cms_versions
  where id = version_id and status = 'published' and not is_removal
    and content_kind in ('guide', 'guide_area', 'guide_author');
  if earlier.id is null then
    raise exception 'There is no earlier version with that id.' using errcode = 'no_data_found';
  end if;
  -- Step 2: its copy becomes the draft, with no date chosen yet.
  draft_id := public.admin_save_guide_draft(earlier.content_kind, earlier.entry_key, earlier.language_code, earlier.content, null);
  perform public.log_staff_action('guide.restored', 'cms_versions', draft_id::text, null, null,
    jsonb_build_object('restored_from', earlier.id, 'published_at', earlier.published_at),
    jsonb_build_object('kind', earlier.content_kind, 'entry', earlier.entry_key, 'language', earlier.language_code));
  return draft_id;
end;
$$;

comment on function public.admin_restore_guide_version(uuid) is
  'Restores an earlier guide, guide area or guide author version as the draft; Guides area; logged (GUIDES-1).';
revoke execute on function public.admin_restore_guide_version(uuid) from public, anon;
grant execute on function public.admin_restore_guide_version(uuid) to authenticated;

/* ---------- 7. Links between guides ---------- */

/**
 * cms_link_problems: links to our own pages that don't exist, in one Markdown field.
 * Input: the Markdown, the country (null for a shared page) and the field's name.
 * Returns: field:broken_link:<address> for each. As before (S1-E11-12, CONTESTS-13a2c), plus
 * guide addresses (GUIDES-1): /guides and /guides/<area> are fine; /guides/<area>/<guide> must be
 * a guide that exists, live or drafted, so guides can link to each other.
 */
create or replace function public.cms_link_problems(markdown text, market text, field_name text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $_$
  select coalesce(array_agg(field_name || ':broken_link:' || links.address), array[]::text[])
  from (
    select (regexp_matches(coalesce(markdown, ''), '\]\((/[^)\s]*)\)', 'g'))[1] as address
  ) as links
  where case
    -- A help page must exist as a shared page or in the same country, live or drafted.
    when links.address ~ '^/help/[a-z0-9-]+$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'help_page'
        and (versions.market_code is null or versions.market_code = market)
        and versions.entry_key = substring(links.address from '^/help/([a-z0-9-]+)$')
    )
    -- A landing page must exist and not be archived (CONTESTS-13a2c).
    when links.address ~ '^/c/[a-z0-9-]+/?$' then not exists (
      select 1 from public.landing_pages as pages
      where pages.slug = substring(links.address from '^/c/([a-z0-9-]+)')
        and pages.archived_at is null
    )
    -- A guide must exist, live or drafted (GUIDES-1).
    when links.address ~ '^/guides/[a-z0-9-]+/[a-z0-9-]+/?$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'guide'
        and versions.entry_key = substring(links.address from '^/guides/[a-z0-9-]+/([a-z0-9-]+)')
    )
    -- Otherwise the path must start with one of the app's public addresses.
    else links.address !~ '^/(help|guides(/[a-z0-9-]+)?|legal(/[a-z-]+)?|discover|sign-up|sign-in|contact|report|write|settings|moderator-mail|my-reports|s/[a-z0-9-]+|u/[A-Za-z0-9._-]+)?/?(#[a-z0-9-]+)?$'
  end;
$_$;

comment on function public.cms_link_problems(text, text, text) is
  'Internal: links to our own pages that don''t exist (S1-E11-12; guides GUIDES-1).';

/* ---------- 8. Download my data's register of staff tables ---------- */

/**
 * data_export_held_tables: redefined in full with guide_reviews added. Its user_id is the staff
 * member who asked for a review of a guide, which is work on site copy, not data about their
 * account. Everything else is as migration 20270205100833 left it.
 */
create or replace function public.data_export_held_tables()
returns table (table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;

comment on function public.data_export_held_tables() is
  'Internal: every staff table with a user_id and whether Download my data''s "held_about_you" includes it, or why not (QA-7, LOGS-1a, LOOK-4a, S1-E11-33, user stories 1.4, 1.6 and 1.9; GDPR art. 15).';
revoke execute on function public.data_export_held_tables() from public, anon, authenticated;

/* ---------- 9. The public read never shows a guide's review date ---------- */

/**
 * website_content: the same as in …_localise2_whole_page_fallback.sql, with one more step: a
 * guide's "reviewBy" date is left out, so a visitor reading guides through this function sees what
 * published_guides() shows (GUIDES-1 criterion 2: the review date is never shown to visitors).
 * Input, output and errors as before. Where it fits: useWebsiteContent → WebsiteContentStore → here.
 */
create or replace function public.website_content(
  wanted_kind text,
  visitor_country text default null,
  wanted_language text default null
)
returns table (entry_key text, market_code text, language_code text, content jsonb, show_from date, show_until date)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  country text;
  language text;
begin
  -- Step 1: a country we know, or none; a language we know, or English.
  select markets.country_code into country
  from public.markets where markets.country_code = upper(coalesce(visitor_country, ''));
  select languages.code into language
  from public.languages where languages.code = wanted_language;
  language := coalesce(language, 'en');
  -- Step 2: a notice holds every language in one row; it shows in the wanted language when it has
  -- that text, else in English.
  if wanted_kind = 'notice' then
    return query
    select live.entry_key, live.market_code,
      case when btrim(coalesce(live.content -> 'texts' ->> language, '')) <> '' then language else 'en' end,
      live.content, live.show_from, live.show_until
    from public.cms_live_versions('notice') as live
    where live.market_code is null or live.market_code = country
    order by live.entry_key;
    return;
  end if;
  -- Step 3: every other kind. Per entry: the best row in the wanted language, and the best
  -- English row. The wanted one shows only when it is fully translated; else the English one.
  return query
  with candidates as (
    select live.*
    from public.cms_live_versions(wanted_kind) as live
    where (live.market_code is null or live.market_code = country)
      and live.language_code in (language, 'en')
  ),
  chosen as (
    select distinct on (candidates.entry_key) candidates.*
    from candidates
    order by candidates.entry_key, (candidates.language_code = language) desc, (candidates.market_code is not null) desc
  ),
  english as (
    select distinct on (candidates.entry_key) candidates.*
    from candidates
    where candidates.language_code = 'en'
    order by candidates.entry_key, (candidates.market_code is not null) desc
  ),
  judged as (
    select chosen.entry_key as judged_key,
      chosen.language_code <> 'en'
        and english.entry_key is not null
        and not public.cms_is_fully_translated(chosen.content, english.content) as shows_english
    from chosen
    left join english on english.entry_key = chosen.entry_key
  )
  -- Step 4: a guide's review date is for staff only (GUIDES-4 "Due for review"): it never leaves.
  select shown.entry_key, shown.market_code, shown.language_code,
    case when wanted_kind = 'guide' then shown.content - 'reviewBy' else shown.content end,
    shown.show_from, shown.show_until
  from judged
  join chosen on chosen.entry_key = judged.judged_key
  left join english on english.entry_key = judged.judged_key
  cross join lateral (
    select chosen.entry_key, chosen.market_code, chosen.language_code, chosen.content, chosen.show_from, chosen.show_until
    where not judged.shows_english
    union all
    select english.entry_key, english.market_code, english.language_code, english.content, english.show_from, english.show_until
    where judged.shows_english
  ) as shown
  order by shown.entry_key;
end;
$$;
