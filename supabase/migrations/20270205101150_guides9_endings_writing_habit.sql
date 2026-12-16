/*
 * Migration: two more writing guides, "Endings that land" and "Keeping a writing habit" (the
 * weekly guides run, Robert, 28 Nov 2026; texts in the guides doc, tab "Guides: the launch 12",
 * added 16 Dec 2026 as guides 17 and 18; story GUIDES-9).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4), and staff manage them in
 * Staff › Website › Guides. Adding them here puts them on every database at once, the same way
 * GUIDES-6, GUIDES-7 and GUIDES-8 did, and staff can edit, unpublish or restore them from there.
 * What it does, in English (guides are English first, Robert, 28 Nov 2026), crediting Robert:
 *   1. "Endings that land" in Scenes and structure, after "Story structure in three parts" (order 5).
 *   2. "Keeping a writing habit" in Serial writing, after "Hooks at the end of a chapter" (order 3).
 *   3. "Story structure in three parts" gets "Endings that land" as a related guide, because the
 *      doc's "Next" for it names that guide, which GUIDES-8 could not link while it was unwritten.
 * Their classics (Great Expectations; Anthony Trollope's working day) sit inside the steps, as in
 * "Point of view", so neither has a separate example box. "Keeping a writing habit" has a one-week
 * exercise; "Try it" counts minutes, so it says 10, the length of each day's session, and its
 * title says the week.
 * Each has its search title (search words first; the site's title pattern adds the brand), its
 * search description, related guides and a review day 12 months on (GUIDES-4 "Due for review").
 * Neither is a staff pick; staff choose picks in Staff › Website › Guides.
 * Every published guide joins the sitemap by itself (sitemap_guide_entries(), GUIDES-3).
 * The brand in "Keep count" is the {{productName}} token, filled from the brand settings like every
 * guide (CLAUDE.md, names are settings).
 * Safe to run twice: a guide is added only when it has no version in that language yet, so a guide
 * staff already wrote at the same address keeps their text; the related link is added only while
 * the live "Story structure" does not have it.
 */

/**
 * seed_guide_version: publishes one version of a guide from today, unless the entry already has a
 * version in that language. The same steps as in guides6 to guides8. "create or replace", because
 * the migrations run in one session and an earlier one may leave its copy behind.
 * Inputs: the kind, the entry's address, the language and the content.
 * Errors: none of its own; the cms_versions checks refuse content that breaks a guide's limits.
 */
create or replace function pg_temp.seed_guide_version(guide_kind text, guide_key text, guide_language text,
  guide_content jsonb)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select guide_kind, guide_key, null, guide_language, guide_content, 'published',
    public.romania_today(), now()
  where not exists (
    select 1 from public.cms_versions existing
    where existing.content_kind = guide_kind
      and existing.entry_key = guide_key
      and existing.language_code = guide_language
  );
$$;

/* ---------- 1. Endings that land ---------- */

select pg_temp.seed_guide_version('guide', 'endings-that-land', 'en', $json${
  "title": "Endings that land",
  "summary": "Answer the question the story asked, let the main character cause it and leave a little room.",
  "subtitle": "A good ending answers the question your story asked, comes from the main character and leaves room to think. Five ways to write one and a 15-minute exercise.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 5,
  "minutes": 3,
  "intro": "An ending lands when it answers the question your story asked at the start, in a way readers didn't quite expect but can't argue with.",
  "steps": [
    {
      "heading": "Answer the big question.",
      "body": "Every story asks one: will she get home, who did it, will they forgive each other? Readers should be able to say how it ended, even if the answer is no."
    },
    {
      "heading": "Let the main character cause it.",
      "body": "The ending shouldn't just happen to your hero. Their last choice, for better or worse, should decide how things turn out."
    },
    {
      "heading": "No last-minute rescues.",
      "body": "A stranger who turns up with the answer, or a lucky coincidence on the final page, feels like cheating. Build the ending from things readers have already seen."
    },
    {
      "heading": "Leave a little room.",
      "body": "Tie up the main thread, but you don't have to explain everything. Charles Dickens first wrote a sad ending for *Great Expectations*. A friend thought it too gloomy, so Dickens rewrote it, and the final line, \"I saw no shadow of another parting from her\", still leaves readers arguing about what happens next."
    },
    {
      "heading": "Give it a moment to settle.",
      "body": "After the biggest scene, add a short closing scene that shows the world after the change. One image is often enough."
    }
  ],
  "tryIt": {
    "title": "Two endings",
    "text": "Write two endings for your story: one where the main character gets what they want, and one where they don't. Read both and keep the one that feels truer, not the one that feels nicer.",
    "minutes": 15
  },
  "related": [
    "story-structure-in-three-parts",
    "hooks-at-the-end-of-a-chapter"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-16",
  "search": {
    "title": "How to end a story: 5 ways to write an ending readers remember",
    "description": "A good ending answers the question your story asked, comes from the main character and leaves room to think. Five ways to write one and a 15-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 2. Keeping a writing habit ---------- */

select pg_temp.seed_guide_version('guide', 'keeping-a-writing-habit', 'en', $json${
  "title": "Keeping a writing habit",
  "summary": "A fixed time, a small goal and starting again after a miss keep a story moving week after week.",
  "subtitle": "A writing habit comes from a fixed time, a small goal and starting again after a miss. Five ways to build one and a one-week exercise.",
  "area": "serial-writing",
  "level": "first_steps",
  "order": 3,
  "minutes": 3,
  "intro": "Writers who finish stories aren't more inspired than everyone else. They come back to the page often enough that it stops being a big decision.",
  "steps": [
    {
      "heading": "Tie it to something you already do.",
      "body": "\"After dinner, I write\" works better than \"I'll write when I have time\". The same time and place every session make starting easier."
    },
    {
      "heading": "Make the goal small.",
      "body": "Ten minutes, or 150 words, is enough. Anthony Trollope wrote his novels early each morning before work, with his watch in front of him, aiming for 250 words every quarter of an hour."
    },
    {
      "heading": "Read yesterday's page first.",
      "body": "Trollope began each session by reading back the work of the day before. It warms you up and reminds you where the story was going."
    },
    {
      "heading": "Missing a day is fine.",
      "body": "In a 2009 study at University College London, people took around 66 days on average to make a new habit automatic, and missing one chance didn't spoil it. What broke habits was stopping for long stretches. Writing every single day isn't needed; a rhythm you can keep is."
    },
    {
      "heading": "Keep count.",
      "body": "Note the date and how many words or minutes after each session. Watching the list grow is a reason to keep going, and on {{productName}} each chapter you publish shows readers you are still writing."
    }
  ],
  "tryIt": {
    "title": "Seven days, ten minutes",
    "text": "Pick a time tied to something you already do, and write for 10 minutes at that time for seven days. Mark each day you did it. If you miss one, start again the next day.",
    "minutes": 10
  },
  "related": [
    "beating-writers-block",
    "writing-in-chapters"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-16",
  "search": {
    "title": "How to build a writing habit: 5 ways to keep writing every week",
    "description": "A writing habit comes from a fixed time, a small goal and starting again after a miss. Five ways to build one and a one-week exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 3. "Story structure in three parts" links to "Endings that land" ---------- */

-- A new published version of the live guide, the same in every other way, with the related guides
-- as the doc's "Next" orders them: "Planning without a plan", "Endings that land", then the one
-- GUIDES-8 used in its place, "Goals, conflict and stakes" (three at most, cms_guide_extra_problems).
-- clock_timestamp() so it sorts after GUIDES-8's version when every migration runs in one session.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{related}',
    '["planning-without-a-plan", "endings-that-land", "goals-conflict-and-stakes"]'::jsonb),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('guide') as live
where live.entry_key = 'story-structure-in-three-parts'
  and live.language_code = 'en'
  and not (coalesce(live.content -> 'related', '[]'::jsonb) ? 'endings-that-land');

drop function pg_temp.seed_guide_version(text, text, text, jsonb);
