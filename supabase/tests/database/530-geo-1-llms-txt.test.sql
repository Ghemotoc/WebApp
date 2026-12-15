-- Database tests for GEO-1: the landing pages /llms.txt lists (Robert, 15 Dec 2026, 06:24 UTC:
-- AI tools may read and quote the platform's pages and story pages).
-- What it proves:
-- - a visitor (anon) may call llms_landing_slugs() and gets the live landing pages;
-- - an archived page, and a page staff hid from search engines, are left out, as in the sitemap;
-- - the answer is a list of addresses only, nothing staff-private.
-- No personas: the list is read as a visitor. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- The live landing pages the seed and LANDING-FIX-1b publish.
set local role anon;
select ok(public.llms_landing_slugs() ? 'write',
  'a visitor gets the live Write landing page (allowed: anon may call it)');
select ok(public.llms_landing_slugs() ? 'read', 'and the live Read landing page');
reset role;

-- An archived page leaves the list.
update public.landing_pages set archived_at = now() where slug = 'write';
set local role anon;
select ok(not (public.llms_landing_slugs() ? 'write'),
  'an archived landing page is left out (denied: llms.txt never names a page visitors can''t open)');
reset role;

-- A page whose live version staff hid from search engines leaves the list (S1-E11-38).
update public.landing_page_versions as versions
set content = jsonb_set(versions.content, '{search}',
                        coalesce(versions.content -> 'search', '{}'::jsonb) || '{"hidden": true}'::jsonb)
from public.landing_pages as pages
where pages.slug = 'read' and versions.id = (public.landing_page_live_version(pages.id)).id;
set local role anon;
select ok(not (public.llms_landing_slugs() ? 'read'),
  'a landing page hidden from search engines is left out (denied: the sitemap leaves it out too)');
select is(jsonb_typeof(public.llms_landing_slugs()), 'array',
  'the answer is one list of addresses, so the 1,000-row limit never cuts it short');
reset role;

select * from finish();
rollback;
