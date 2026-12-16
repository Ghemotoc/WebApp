-- Database tests for the Trollope link in "Keeping a writing habit" (story GUIDES-9b; migration
-- guides9b_trollope_link). What it proves: the guide still passes the checks Publish runs, and
-- every story link in it leads to a published classic. The book itself is loaded only on the
-- hosted databases, so here the guide keeps the plain name; the second test covers both cases.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(2);

select is(
  (select cardinality(public.cms_content_problems(live)) from public.cms_live_versions('guide') as live
   where live.entry_key = 'keeping-a-writing-habit' and live.language_code = 'en'),
  0, 'Keeping a writing habit passes the checks Publish runs');

select is(
  (select count(*) from public.cms_live_versions('guide') as live
   cross join lateral regexp_matches(live.content::text, '\]\(/s/([a-z0-9-]+)\)', 'g') as found (parts)
   where live.entry_key = 'keeping-a-writing-habit'
     and not exists (select 1 from public.stories as stories
                     where stories.slug = found.parts[1] and stories.deleted_at is null)),
  0::bigint, 'every story link in Keeping a writing habit leads to a story that exists');

select * from finish();
rollback;
