/*
 * Migration: a search title and a search description staff write for the public pages that have
 * no editor of their own (bundle SEO-META-1; Robert, 15 Dec 2026, 06:19 UTC: "all pages have a
 * Meta Title, Meta Description ... for me to be able to edit easier").
 *
 * Why: the home page, help pages, guides and landing pages already have a Search and sharing box
 * in their editors (S1-E11-37). Every other public page (Discover, the forums, Contact us, the
 * help centre, joining and signing in, the legal pages, and each genre, tag and category page)
 * gets its title and description made automatically (SEO-FIX-2, SEO-FIX-4 to 6), and nobody could
 * change them without a code change. Now staff can write both per page and language; an empty
 * field keeps the automatic words, so nothing changes until someone writes one.
 *
 * What it adds:
 * - page_search_overrides: one row per page address and language: the title exactly as search
 *   results show it, and the description. "{{productName}}" in either is replaced with the site's
 *   name when the page is drawn, so a rename needs no edit here (CLAUDE.md, names are settings).
 * - page_search_address_problem(page_path): which addresses take one (the pages above), so a page
 *   with its own editor can't get a second, competing set of words.
 * - page_search_override(page_path): what the server writes into a page's first HTML (all the
 *   languages written for that address, never who wrote them).
 * - public_page_search_overrides(): every title, for the app's own <title> once it starts.
 * - admin_page_search_overrides() and admin_set_page_search_override(...) for Staff › Website ›
 *   Search and sharing, owner and admin only (decided 17 Oct 2026, 19:19), each change logged.
 * - data_export_held_tables() gains the table (its user_id is the admin who wrote the words).
 * Who calls it: server/page-search-override.ts (Cloudflare Pages Functions), src/lib/
 * usePageSearchOverride.ts (the app's <title>) and src/features/website (staff).
 * Personal data: none about members; user_id is the admin who saved the row, never shown publicly.
 * Tests: supabase/tests/database/530-seo-meta-1-page-search-overrides.test.sql.
 */

/* ---------- 1. Which addresses take words of their own ---------- */

/**
 * page_search_address_problem: says whether staff may write search words for an address.
 * Input: page_path, the address as the app normalises it (src/lib/pageSearchAddress.ts): lower
 *   case, no country and language in front, no trailing slash, no query ("/discover",
 *   "/discover/g/fantasy", "/legal/terms").
 * Returns: null when it may; 'not_normalised' for an address in another form; 'has_editor' for a
 *   page whose own editor already has a Search and sharing box (home, help pages, guides, landing
 *   pages) or any other address the list doesn't name.
 * Errors: none. Where it fits: admin_set_page_search_override() checks every save with it.
 */
create or replace function public.page_search_address_problem(page_path text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    -- The one form both the server and the app look up: lower case, a leading slash, no
    -- trailing slash, no spaces, query or fragment.
    when page_path is null or page_path <> lower(page_path) or page_path !~ '^/[^\s?#]+$'
      or page_path ~ '/$' then 'not_normalised'
    -- The fixed pages with automatic words and no editor of their own.
    when page_path in ('/discover', '/forums', '/contact', '/help', '/sign-up', '/sign-in') then null
    -- Every genre, tag and category page, and every legal document.
    when page_path ~ '^/discover/(c|t|g)/[^/]+$' then null
    when page_path ~ '^/legal/[a-z0-9-]+$' then null
    else 'has_editor'
  end;
$$;

comment on function public.page_search_address_problem(text) is
  'Null when staff may write search words for this address, else why not (SEO-META-1).';

grant execute on function public.page_search_address_problem(text) to authenticated;

/* ---------- 2. The table ---------- */

create table public.page_search_overrides (
  id uuid primary key default gen_random_uuid(),
  -- The page's address, normalised (see page_search_address_problem()).
  page_path text not null,
  -- The language the words are written in, a code from public.languages ('ro', 'en', …).
  language text not null references public.languages (code),
  -- The <title> exactly as search results show it; null keeps the automatic one.
  title text,
  -- The meta description; null keeps the automatic one.
  description text,
  -- The admin who saved it last (convention: the owner column is user_id).
  user_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint page_search_overrides_address check (public.page_search_address_problem(page_path) is null),
  constraint page_search_overrides_something check (num_nonnulls(title, description) > 0),
  -- The same longest lengths as the editors' Search and sharing box (pageSearchLimits).
  constraint page_search_overrides_title_length check (char_length(title) between 1 and 70),
  constraint page_search_overrides_description_length check (char_length(description) between 1 and 200),
  constraint page_search_overrides_one_per_language unique (page_path, language)
);

comment on table public.page_search_overrides is
  'kind: staff; the search title and description an admin wrote for a public page without its own editor, per language (SEO-META-1).';

create index page_search_overrides_user_id_idx on public.page_search_overrides (user_id);
create index page_search_overrides_language_idx on public.page_search_overrides (language);

alter table public.page_search_overrides enable row level security;

-- Owner and admins read the rows; every change goes through admin_set_page_search_override(),
-- and visitors and the server read the words only through the two functions below, which never
-- return user_id (CLAUDE.md rule 15: the user ID is never public).
create policy page_search_overrides_select_website_staff on public.page_search_overrides
  for select to authenticated
  using ((select public.staff_may('website_cms', 'act')));

comment on policy page_search_overrides_select_website_staff on public.page_search_overrides is
  'Allows owner and admin to read the pages'' search words; changes go only through admin_* functions (SEO-META-1).';

grant select on public.page_search_overrides to authenticated;

create trigger page_search_overrides_set_updated_at
  before update on public.page_search_overrides
  for each row execute function public.set_updated_at();

/* ---------- 3. What the server and the app read ---------- */

/**
 * page_search_override: the words staff wrote for one address, in every language written.
 * Input: page_path, normalised as above.
 * Returns: a JSON list of {language, title, description}; empty when nobody wrote any. Never who
 *   wrote them.
 * Where it fits: server/page-search-override.ts picks the one in the page's own language and
 *   writes it over the automatic <title> and description tags.
 */
create or replace function public.page_search_override(page_path text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'language', overrides.language,
      'title', overrides.title,
      'description', overrides.description) order by overrides.language), '[]'::jsonb)
  from public.page_search_overrides as overrides
  where overrides.page_path = lower(page_search_override.page_path);
$$;

comment on function public.page_search_override(text) is
  'The search title and description staff wrote for one public address, per language (SEO-META-1).';

revoke execute on function public.page_search_override(text) from public;
grant execute on function public.page_search_override(text) to anon, authenticated;

/**
 * public_page_search_overrides: every title staff wrote, for the app's <title>.
 * Input: none.
 * Returns: a JSON list of {path, language, title}, only rows with a title. A short list (a few
 *   dozen pages at most), so the app reads it once and keeps it.
 * Where it fits: src/lib/usePageSearchOverride.ts, through useSearchTitle.
 */
create or replace function public.public_page_search_overrides()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'path', overrides.page_path,
      'language', overrides.language,
      'title', overrides.title) order by overrides.page_path, overrides.language), '[]'::jsonb)
  from public.page_search_overrides as overrides
  where overrides.title is not null;
$$;

comment on function public.public_page_search_overrides() is
  'Every search title staff wrote, by address and language, for the app''s <title> (SEO-META-1).';

revoke execute on function public.public_page_search_overrides() from public;
grant execute on function public.public_page_search_overrides() to anon, authenticated;

/* ---------- 4. Staff changes ---------- */

/**
 * admin_set_page_search_override: writes, changes or clears a page's search words in a language.
 * Input: page_path (normalised), words_language (a code from public.languages), new_title and
 *   new_description (empty or only spaces clears that field; both empty removes the row, so the
 *   page goes back to its automatic words).
 * Returns: nothing.
 * Errors: insufficient_privilege for anyone but owner and admin; check_violation with a hint:
 *   not_normalised or has_editor (the address), no_language, title_too_long (over 70),
 *   description_too_long (over 200).
 * Where it fits: Staff › Website › Search and sharing, "Page titles and descriptions", Save.
 */
create or replace function public.admin_set_page_search_override(
  page_path text, words_language text, new_title text, new_description text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  address_problem text := public.page_search_address_problem(page_path);
  cleaned_title text := nullif(btrim(coalesce(new_title, '')), '');
  cleaned_description text := nullif(btrim(coalesce(new_description, '')), '');
  earlier public.page_search_overrides;
begin
  -- Step 1: owner or admin (website content is admin-only, decided 17 Oct 2026, 19:19).
  perform public.require_website_staff();
  -- Step 2: an address that takes words, a real language and lengths the table takes.
  if address_problem is not null then
    raise exception 'This address can''t take search words here.' using errcode = 'check_violation', hint = address_problem;
  end if;
  if not exists (select 1 from public.languages where languages.code = words_language) then
    raise exception 'There is no such language.' using errcode = 'check_violation', hint = 'no_language';
  end if;
  if char_length(cleaned_title) > 70 then
    raise exception 'The title is longer than 70 characters.' using errcode = 'check_violation', hint = 'title_too_long';
  end if;
  if char_length(cleaned_description) > 200 then
    raise exception 'The description is longer than 200 characters.' using errcode = 'check_violation', hint = 'description_too_long';
  end if;
  -- Step 3: the earlier words, for the audit log.
  select * into earlier from public.page_search_overrides as overrides
  where overrides.page_path = admin_set_page_search_override.page_path and overrides.language = words_language;
  -- Step 4: both empty takes the row away; otherwise write over any earlier words.
  if cleaned_title is null and cleaned_description is null then
    delete from public.page_search_overrides as overrides
    where overrides.page_path = admin_set_page_search_override.page_path and overrides.language = words_language;
  else
    insert into public.page_search_overrides (page_path, language, title, description, user_id)
    values (page_path, words_language, cleaned_title, cleaned_description, (select auth.uid()))
    on conflict on constraint page_search_overrides_one_per_language do update
      set title = excluded.title, description = excluded.description,
          user_id = excluded.user_id, updated_at = now();
  end if;
  -- Step 5: the audit log, in the same transaction (architecture 1.8.1), only when it changed.
  if earlier.title is distinct from cleaned_title or earlier.description is distinct from cleaned_description then
    perform public.log_staff_action('website.page_search_set', 'page_search_overrides',
      page_path || ':' || words_language, null, null,
      jsonb_build_object('title', earlier.title, 'description', earlier.description),
      jsonb_build_object('title', cleaned_title, 'description', cleaned_description));
  end if;
end;
$$;

comment on function public.admin_set_page_search_override(text, text, text, text) is
  'Writes or clears a public page''s search title and description in one language; owner and admin only; logged (SEO-META-1).';

revoke execute on function public.admin_set_page_search_override(text, text, text, text) from public, anon;
grant execute on function public.admin_set_page_search_override(text, text, text, text) to authenticated;

/**
 * admin_page_search_overrides: every saved row, for the staff page.
 * Input: none.
 * Returns: a JSON list of {path, language, title, description, set_by, updated_at} by address and
 *   language; set_by is the admin's username.
 * Errors: insufficient_privilege for anyone but owner and admin.
 * Where it fits: Staff › Website › Search and sharing, "Page titles and descriptions".
 */
create or replace function public.admin_page_search_overrides()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_website_staff();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
        'path', overrides.page_path,
        'language', overrides.language,
        'title', overrides.title,
        'description', overrides.description,
        'set_by', profiles.handle,
        'updated_at', overrides.updated_at)
      order by overrides.page_path, overrides.language)
    from public.page_search_overrides as overrides
    left join public.profiles on profiles.id = overrides.user_id), '[]'::jsonb);
end;
$$;

comment on function public.admin_page_search_overrides() is
  'Staff: every page''s search title and description with who saved it; owner and admin only (SEO-META-1).';

revoke execute on function public.admin_page_search_overrides() from public, anon;
grant execute on function public.admin_page_search_overrides() to authenticated;

/* ---------- 5. Download my data's register of staff tables ---------- */

/**
 * data_export_held_tables: redefined in full with page_search_overrides added (its user_id is the
 * admin who wrote the words, not data about their account). Everything else is as
 * 20270205101004_newlook_prompt_picks.sql left it.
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
    ('page_search_overrides', false, 'user_id is the admin who wrote a page''s search title and description, not data about their account'),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('prompt_picks', false, 'user_id is the staff member who chose a story for Prompt picks, not data about their account; the pick itself shows on the Writers'' hub, and the writer''s story is in their own export'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_preferences', false, 'a staff member''s own side menu pins and the kind and ID of the last records they opened: working data of the job, never another person''s details, forgotten after 30 days (S1-E11-42); staff copy it in by hand if the person asks'),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;

comment on function public.data_export_held_tables() is
  'Internal: every staff table with a user_id and whether Download my data''s "held_about_you" includes it, or why not (QA-7, LOGS-1a, LOOK-4a, S1-E11-33, S1-E11-42, NEWLOOK-3c, SEO-META-1, user stories 1.4, 1.6 and 1.9; GDPR art. 15).';
revoke execute on function public.data_export_held_tables() from public, anon, authenticated;
