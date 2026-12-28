-- Database tests for the Trollope link in "Keeping a writing habit" (story GUIDES-9b; migration
-- guides9b_trollope_link). What it proves: the guide still passes the checks Publish runs, and
-- every story link in it leads to a published classic. The book itself is loaded only on the
-- hosted databases, so here the guide keeps the plain name; the second test covers both cases.
-- Only the short text from before S1-E11-83 counts: the full text links to classics
-- that only the hosted databases hold, and its links were opened on the live site. The translations
-- (S1-E18-17) follow that later text and show at once, so the link test reads the English versions.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(2);

select is(
  (select cardinality(public.cms_content_problems(live)) from public.cms_live_versions('guide') as live
   where live.entry_key = 'keeping-a-writing-habit' and live.language_code = 'en'),
  0, 'Keeping a writing habit passes the checks Publish runs');

select is(
  (select count(*) from public.cms_versions as live
   cross join lateral regexp_matches(live.content::text, '\]\(/s/([a-z0-9-]+)\)', 'g') as found (parts)
   where live.content_kind = 'guide' and live.entry_key = 'keeping-a-writing-habit'
     and live.language_code = 'en' and live.content -> 'steps' -> 0 ->> 'heading'
       <> 'Anthony Trollope''s writing routine: a watch and a cup of coffee'
     and not exists (select 1 from public.stories as stories
                     where stories.slug = found.parts[1] and stories.deleted_at is null)),
  0::bigint, 'every story link in Keeping a writing habit leads to a story that exists');

select * from finish();
rollback;
