-- seo_fix_4_home_search_title: gives the home page a search title in English and Romanian, so its
-- <title> says what the site is in about 50 to 60 characters instead of the site's name alone.
--
-- Story: SEO-FIX-4 (Bing Webmaster Tools, 14 Dec 2026: "title tags too short", aim for about 50 to
-- 60 characters; Robert asked to fix it the same day).
-- Why: the home page's <title> was "ghemotoc" (8 characters) because its search title was empty
-- (S1-E11-37: the tab shows the site's name alone without one). The code now falls back to the
-- headline, but the headline says little about what the site is, so staff's own field, the search
-- title, gets words that do: "Read and write stories, poems and free classics" (with " · " and
-- the site's name after it, 58 characters in all; Romanian 54).
-- What it changes: only the search title, and only where it is empty, in each live English and
-- Romanian home page; every other field stays as it is. A seeded version is changed where it
-- stands, as the earlier copy migrations did (HEADLINE-1, LANDING-FIX-1a); a version staff
-- published gets a new version on top, live from today, so its history stays. A search title
-- staff already wrote wins and is left alone.
-- Who reads it: website_content() for the home page, so server/website-head.ts (the first HTML's
-- <title>) and the home screen's own <title> (src/features/website/components/WebsiteHomePage.tsx);
-- staff see and change it in Staff › Website › Search and sharing.
-- Personal data: none. RLS and grants: unchanged (no new table or function).

/**
 * pg_temp.set_home_search_title: writes the home page's search title in one language where it is
 * empty. A temporary function, dropped at the end of this migration.
 * Inputs: the language and the title.
 * Errors: raises check_violation when the result would not pass Publish in the editor (the same
 * checks as cms_home_page_problems() and cms_search_problems()).
 */
create function pg_temp.set_home_search_title(wanted_language text, title text)
returns void
language plpgsql
as $$
declare
  live_row public.cms_versions;
  new_content jsonb;
  content_problems text[];
begin
  for live_row in
    select * from public.cms_live_versions('home_page') as live
    where live.entry_key = 'home' and live.language_code = wanted_language
  loop
    -- Step 1: a search title staff already wrote wins.
    if coalesce(btrim(live_row.content #>> '{search,title}'), '') <> '' then
      continue;
    end if;
    -- Step 2: the title, inside the search fields (made when the version has none yet).
    new_content := jsonb_set(
      live_row.content,
      '{search}',
      coalesce(live_row.content -> 'search', '{"description": "", "hidden": false}'::jsonb)
        || jsonb_build_object('title', title),
      true
    );
    -- Step 3: the same checks as Publish.
    content_problems := public.cms_home_page_problems(new_content)
      || public.cms_search_problems(new_content -> 'search');
    if cardinality(content_problems) > 0 then
      raise exception 'The % home page has problems: %', wanted_language, content_problems
        using errcode = 'check_violation';
    end if;
    -- Step 4: a seeded version (no staff author) is changed where it stands; a staff version
    -- stays in the history and a new one goes live on top.
    if live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    else
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$$;

-- English: 47 characters, 58 with " · ghemotoc". British English; no possessives or filler.
select pg_temp.set_home_search_title('en', 'Read and write stories, poems and free classics');

-- Romanian: 43 characters, 54 with " · ghemotoc".
select pg_temp.set_home_search_title('ro', 'Citește și scrie povești, poezii și clasici');

drop function pg_temp.set_home_search_title(text, text);
