/*
 * Migration: the landing pages for /llms.txt (bundle GEO-1; Robert, 15 Dec 2026, 06:24 UTC, "SEO ·
 * Check and fix GEO and AI search": AI tools may read and quote the platform's pages and story
 * pages).
 *
 * Why: /llms.txt is a short plain-text map of the site for AI assistants and AI search (the
 * llmstxt.org proposal). It lists the pages that say what the platform is: the landing pages
 * behind the home page's buttons (/c/write, /c/read, /c/together, /c/teachers, /c/plans,
 * /c/about). Staff add, archive and hide landing pages in Staff › Website, so the list can't be
 * written into the code; the visitor's role (anon) can't read landing_pages itself (its RLS is
 * staff only), and landing_page() answers one page by its address only.
 *
 * What it does: llms_landing_slugs() answers the address of every landing page a visitor can open
 * today and search engines may list: not archived, with a live version, and not hidden from search
 * by staff (S1-E11-38). The same rule as the sitemap's step 3 (sitemap_entries()), so llms.txt
 * never names a page the sitemap leaves out. The page's words are then read through
 * landing_page() (server/landing-preview.ts), which answers only live text.
 *
 * Who calls it: server/llms-txt.ts, from functions/llms.txt.ts (and the local plugin in
 * server/pages-functions-plugin.ts).
 * Personal data: none. A landing page is staff-written platform text.
 */

/*
 * llms_landing_slugs(): the landing pages /llms.txt lists.
 * Inputs: none.
 * Returns: a jsonb array of slugs ("write", "read" ...), each once, in alphabetical order; an
 *   empty array when there are none.
 * Errors: none.
 * Flow: GET /llms.txt (server/llms-txt.ts) → this function → landing_page(<slug>) for each.
 * Security: security definer so a visitor can read the list without reading landing_pages; it
 *   answers only what /c/<slug> already shows anyone.
 */
create or replace function public.llms_landing_slugs()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(pages.slug order by pages.slug), '[]'::jsonb)
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  -- The sitemap's step 3: live, not archived, not hidden from search engines by staff.
  where pages.archived_at is null
    and live.id is not null
    and (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb;
$$;

comment on function public.llms_landing_slugs() is
  'The landing pages /llms.txt lists: live, not archived, not hidden from search (GEO-1).';
revoke all on function public.llms_landing_slugs() from public;
grant execute on function public.llms_landing_slugs() to anon, authenticated;
