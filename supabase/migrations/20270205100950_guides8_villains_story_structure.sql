/*
 * Migration: two more writing guides, "Writing villains" and "Story structure in three parts" (the
 * weekly guides run of 9 Dec 2026, Robert, 28 Nov 2026; texts in the guides doc, tab "Guides: the
 * launch 12", added 10 Dec 2026 as guides 15 and 16).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4), and staff manage them in
 * Staff › Website › Guides. Adding them here puts them on every database at once, the same way
 * GUIDES-6 and GUIDES-7 did, and staff can edit, unpublish or restore them from there.
 * Version number: 20270205100950 leaves room for the new-look branch's own migrations (100935 to
 * 100937 there), so the switch-over does not have to renumber this one.
 * What it adds, in English (guides are English first, Robert, 28 Nov 2026), crediting Robert:
 *   1. "Writing villains" in Characters, after "Goals, conflict and stakes" (order 3).
 *   2. "Story structure in three parts" in Scenes and structure, after "Point of view" (order 4).
 * Their classics (Othello and The Jungle Book; The Wonderful Wizard of Oz) are inside the steps,
 * as in "Point of view", so neither has a separate example box. The doc's "Next" for guide 2 names
 * "Endings that land", which is not written yet, so its related guides are two live ones instead.
 * Each has its search title (search words first; the site's title pattern adds the brand), its
 * search description, related guides and a review day 12 months on (GUIDES-4 "Due for review").
 * Neither is a staff pick; staff choose picks in Staff › Website › Guides.
 * Every published guide joins the sitemap by itself (sitemap_guide_entries(), GUIDES-3).
 * Safe to run twice: a version is added only when that guide has no version in that language yet,
 * so a guide staff already wrote at the same address keeps their text.
 */

/**
 * seed_guide_version: publishes one version of a guide from today, unless the entry already has a
 * version in that language. The same steps as in guides6 and guides7. "create or replace", because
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

/* ---------- 1. Writing villains ---------- */

select pg_temp.seed_guide_version('guide', 'writing-villains', 'en', $json${
  "title": "Writing villains",
  "summary": "A villain is frightening when they make sense: a want, a belief and a way to hurt your hero.",
  "subtitle": "A good villain wants something, believes they are right and stands in the way. Five ways to write one and a 10-minute exercise.",
  "area": "characters",
  "level": "going_further",
  "order": 3,
  "minutes": 3,
  "intro": "A villain is frightening when they make sense. Give them a reason, a belief and a way to hurt your hero, and readers will believe in them.",
  "steps": [
    {
      "heading": "Give them a want.",
      "body": "Nobody wants something for no reason. Money, revenge, love, safety, being noticed: name it, and ask what they get out of it."
    },
    {
      "heading": "Let them believe they are right.",
      "body": "A villain who is sure of themselves fights harder than one who doubts. In their own story, they are the hero."
    },
    {
      "heading": "Show the reason, not an excuse.",
      "body": "In *Othello*, Iago tells the audience \"I hate the Moor\" and offers a rumour as his reason, then admits it may not be true. Readers watch him plan in the open, and that knowing is what makes every scene with him tense."
    },
    {
      "heading": "Put them in the hero's way.",
      "body": "A villain matters because they stand between your hero and what the hero wants. If they could disappear without changing the story, they aren't doing their job."
    },
    {
      "heading": "Make them good at something.",
      "body": "Clever, patient, charming, strong: give them one real skill. Shere Khan in *The Jungle Book* is feared across the jungle long before he appears, because everyone knows what he can do."
    }
  ],
  "tryIt": {
    "title": "The night before",
    "text": "Write one page from your villain's point of view, the night before they act. Let them explain why they are right. Don't let them call themselves evil.",
    "minutes": 10
  },
  "related": [
    "goals-conflict-and-stakes",
    "making-characters-people-care-about"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-10",
  "search": {
    "title": "How to write a villain: 5 ways to make readers fear and believe them",
    "description": "A good villain wants something, believes they are right and stands in the way. Five ways to write one and a 10-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 2. Story structure in three parts ---------- */

select pg_temp.seed_guide_version('guide', 'story-structure-in-three-parts', 'en', $json${
  "title": "Story structure in three parts",
  "summary": "Something changes, things get harder, the question is answered: a tool for finding where a story sags.",
  "subtitle": "A beginning that sets up, a middle that gets harder and an end that answers the question. How three-act structure works and a 15-minute exercise.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 4,
  "minutes": 3,
  "intro": "Most stories move in three parts: something changes, things get harder, and the main question is answered. It is a tool for finding where your story sags, not a rule you have to follow.",
  "steps": [
    {
      "heading": "The beginning (about a quarter).",
      "body": "Show the main character's ordinary world, then break it. In *The Wonderful Wizard of Oz*, Dorothy's grey Kansas farm is the ordinary world, and the cyclone is the break."
    },
    {
      "heading": "The turn into the middle.",
      "body": "The beginning ends when the character chooses a goal and sets off. Dorothy learns that only the Wizard can send her home and starts down the yellow brick road."
    },
    {
      "heading": "The middle (about half).",
      "body": "Each obstacle is harder than the last. Halfway, something changes the goal: the Wizard won't help Dorothy until she defeats the Wicked Witch of the West."
    },
    {
      "heading": "The end (about a quarter, often less).",
      "body": "The biggest test, then the answer to the question you asked at the start. Will Dorothy get home? The Witch is gone, the Wizard turns out to be a humbug, and the answer comes from something she had all along."
    },
    {
      "heading": "Use it to check, not to start.",
      "body": "Write first if you like. When the middle drags, ask: has the goal been clear since the beginning, and does each chapter make it harder?"
    }
  ],
  "tryIt": {
    "title": "Three paragraphs",
    "text": "Write your story in three short paragraphs: how it begins and breaks, what makes the middle hard, and how the question is answered. If one paragraph is empty, that is the part to plan next.",
    "minutes": 15
  },
  "related": [
    "planning-without-a-plan",
    "goals-conflict-and-stakes"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-10",
  "search": {
    "title": "Three-act structure: how to plan a story in three parts",
    "description": "A beginning that sets up, a middle that gets harder and an end that answers the question. How three-act structure works and a 15-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

drop function pg_temp.seed_guide_version(text, text, text, jsonb);
