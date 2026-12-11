/*
 * Migration: the home page's new headline (HEADLINE-1; canvas Version 57, Robert, 11 Dec 2026,
 * 17:18 UTC: "Read more. Write more. Talk about it." replaces the board's "Read and write stories
 * with readers who care.").
 *
 * What it changes, in version 1 of the shared home page only (user_id null, the version this
 * repository seeded in S1-E11-06 and NEWLOOK-3b), in English and Romanian:
 *   headlineFirst   "Read more. Write more." / "Citește mai mult. Scrie mai mult." The hero puts
 *                   each sentence on its own line (HeadlineLines), so the page shows three lines
 *   headlineSecond  "Talk about it." / "Discută cu lumea.", in raspberry
 *   heroNote        "Free to read and write." / "Gratuit la citit și scris." (copy pass, canvas
 *                   Version 41). The old note said "No card needed" and named a joining age,
 *                   which public copy never does (Robert, 10 Dec 2026, 10:41 UTC)
 *   search          the description search engines and link previews read (og:description):
 *                   "Read more. Write more. Talk about it. Free stories, from classics to new
 *                   writers." (canvas Version 57, board P07). It names no product, because the
 *                   page's head writes the description as stored and fills in no {{productName}}
 *
 * Each change applies only while version 1 still holds the words this repository seeded, so a
 * page an admin already reworded keeps their words, and a version an admin saved is never touched.
 *
 * Who reads it: the landing page (src/features/website/components/landing/), the page's head
 * (server/website-head.ts) and the link cards (supabase/functions/link-cards/).
 * Rules it follows: website page text comes only from the CMS (CLAUDE.md rule 4; decided
 * 17 Oct 2026, 19:14), and no hard-coded product name (names are settings). The Romanian
 * headline is Robert's own (11 Dec 2026, 17:43 UTC: "Discută cu lumea."); the Romanian note and
 * description are drafts for him to read (Definition of Done).
 */

/* ---------- 1. English ---------- */

-- The headline, where version 1 still has the headline S1-E11-06 seeded.
update public.cms_versions
set content = content || jsonb_build_object(
  'headlineFirst', 'Read more. Write more.',
  'headlineSecond', 'Talk about it.')
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'en'
  and user_id is null
  and content ->> 'headlineFirst' = 'Write stories.'
  and content ->> 'headlineSecond' = 'Get read.';

-- The note under the buttons, where version 1 still has the note NEWLOOK-3b seeded.
update public.cms_versions
set content = content || jsonb_build_object('heroNote', 'Free to read and write.')
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'en'
  and user_id is null
  and content ->> 'heroNote' = 'No card needed. 18 or over for now, from 13 once the age check is ready.';

-- The search description, where version 1 has none yet; the search title and "hidden" stay.
update public.cms_versions
set content = content || jsonb_build_object('search',
  coalesce(content -> 'search', jsonb_build_object('title', '', 'hidden', false))
  || jsonb_build_object('description',
    'Read more. Write more. Talk about it. Free stories, from classics to new writers.'))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'en'
  and user_id is null
  and coalesce(content #>> '{search,description}', '') = '';

/* ---------- 2. Romanian ---------- */

update public.cms_versions
set content = content || jsonb_build_object(
  'headlineFirst', 'Citește mai mult. Scrie mai mult.',
  'headlineSecond', 'Discută cu lumea.')
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'ro'
  and user_id is null
  and content ->> 'headlineFirst' = 'Scrie povești.'
  and content ->> 'headlineSecond' = 'Fii citit.';

update public.cms_versions
set content = content || jsonb_build_object('heroNote', 'Gratuit la citit și scris.')
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'ro'
  and user_id is null
  and content ->> 'heroNote'
    = 'Nu ai nevoie de card. Deocamdată de la 18 ani, de la 13 ani când verificarea vârstei e gata.';

update public.cms_versions
set content = content || jsonb_build_object('search',
  coalesce(content -> 'search', jsonb_build_object('title', '', 'hidden', false))
  || jsonb_build_object('description',
    'Citește mai mult. Scrie mai mult. Discută cu lumea. Povești gratuite, de la clasici la scriitori noi.'))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'ro'
  and user_id is null
  and coalesce(content #>> '{search,description}', '') = '';
