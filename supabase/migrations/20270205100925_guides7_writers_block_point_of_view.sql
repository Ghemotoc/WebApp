/*
 * Migration: two more writing guides, "Beating writer's block" and "Point of view" (the weekly
 * guides run, Robert, 28 Nov 2026; texts in the guides doc, tab "Guides: the launch 12", added
 * 2 Dec 2026 as guides 13 and 14).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4), and staff manage them in
 * Staff › Website › Guides. Adding them here puts them on every database at once, the same way
 * GUIDES-6 put the launch guides live, and staff can edit, unpublish or restore them from there.
 * What it adds, in English (guides are English first, Robert, 28 Nov 2026), crediting Robert:
 *   1. "Beating writer's block" in the Start area, after "Keeping the work yours" (order 7). Its
 *      classic example (Mary Shelley and Frankenstein) sits in the example box instead of inside
 *      step 5, as GUIDES-6 did, so it isn't said twice.
 *   2. "Point of view" in Scenes and structure, after "Show and tell" (order 3). Its three classics
 *      are the steps themselves (one per kind of narrator), so it has no separate example box.
 * Each has its search title (search words first; the site's title pattern adds the brand), its
 * search description, related guides and a review day 12 months on (GUIDES-4 "Due for review").
 * Neither is a staff pick; staff choose picks in Staff › Website › Guides.
 * Every published guide joins the sitemap by itself (sitemap_guide_entries(), GUIDES-3).
 * Safe to run twice: a version is added only when that guide has no version in that language yet,
 * so a guide staff already wrote at the same address keeps their text.
 */

/**
 * seed_guide_version: publishes one version of a guide from today, unless the entry already has a
 * version in that language. The same steps as in guides6_launch_guides. "create or replace",
 * because the migrations run in one session and guides6 leaves its copy of this function behind.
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

/* ---------- 1. Beating writer's block ---------- */

select pg_temp.seed_guide_version('guide', 'beating-writers-block', 'en', $json${
  "title": "Beating writer's block",
  "summary": "Being stuck usually means a rule is in the way. Loosen it and the words come back.",
  "subtitle": "Stuck on a blank page? Writer's block often comes from rules you hold too tightly. Six ways to start again and a 10-minute exercise.",
  "area": "start",
  "level": "first_steps",
  "order": 7,
  "minutes": 3,
  "intro": "Being stuck rarely means you have nothing to say. More often a rule in your head is stopping the words before they reach the page. Loosen the rule and the words come back.",
  "steps": [
    {
      "heading": "Find the rule that is stopping you.",
      "body": "In a 1980 study, Mike Rose found that students who blocked were following writing rules and plans too rigidly, such as \"the first line must be perfect\" or \"plan everything before you start\". Ask which rule you are obeying, and break it for one session."
    },
    {
      "heading": "Write a bad version on purpose.",
      "body": "Tell yourself this draft is allowed to be terrible. Nobody reads it until you say so. Fixing a bad page is easier than filling an empty one."
    },
    {
      "heading": "Work in short sessions.",
      "body": "Set a timer for 10 to 25 minutes. Start before you feel ready and stop in the middle of a sentence, so tomorrow begins with something to finish. You don't have to write every day; a rhythm that fits your week works."
    },
    {
      "heading": "Skip to the part you want to write.",
      "body": "Stories don't have to be written in order. If the middle is stuck, write the ending, or the scene you have been looking forward to, and come back."
    },
    {
      "heading": "Fill up before you pour out.",
      "body": "Ideas need something to grow from. Read, walk, listen to people talk; invention works with materials you already have."
    },
    {
      "heading": "Change the tool.",
      "body": "Write by hand, move to another room, or say the scene out loud into your phone and type it up later. A new tool can get round an old habit."
    }
  ],
  "example": {
    "title": "Frankenstein",
    "author": "Mary Shelley",
    "text": "In 1816 Mary Shelley could not think of a story for days: \"Have you thought of a story?\" she was asked each morning, and each morning the answer was no. She wrote that invention comes \"out of chaos\", from materials you already have. After a long night of talk with friends, an image came to her in bed, and she began the next day.",
    "link": ""
  },
  "tryIt": {
    "title": "The worst possible version",
    "text": "Set a timer and write the worst possible version of the scene you are stuck on. Don't stop and don't delete. When the timer ends, underline one line worth keeping.",
    "minutes": 10
  },
  "related": [
    "finding-a-story-idea",
    "planning-without-a-plan"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-03",
  "search": {
    "title": "How to beat writer's block: 6 ways to get the words moving again",
    "description": "Stuck on a blank page? Writer's block often comes from rules you hold too tightly. Six ways to start again and a 10-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 2. Point of view ---------- */

select pg_temp.seed_guide_version('guide', 'point-of-view', 'en', $json${
  "title": "Point of view",
  "summary": "Whose eyes the reader sees through decides what they can know and what you can hide.",
  "subtitle": "First person, close third or a narrator who knows everything? How each one works, how to choose, and how to switch without losing readers.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 3,
  "minutes": 3,
  "intro": "Point of view is whose eyes the reader sees through. It decides what the reader can know, and what you can keep hidden.",
  "steps": [
    {
      "heading": "First person: \"I\".",
      "body": "One character tells the story, so readers get a voice and a closeness nothing else gives. The price: the narrator can only tell what they see, hear or find out. *Jane Eyre* is told by Jane herself, right up to \"Reader, I married him.\""
    },
    {
      "heading": "Close third: \"she\" or \"he\", one head at a time.",
      "body": "The story stays beside one character and shares their thoughts. In *Emma*, Jane Austen lets the narration slide into Emma's own thinking, so readers believe her mistakes along with her and only see them when she does."
    },
    {
      "heading": "A narrator who knows everything.",
      "body": "This narrator can go anywhere and into anyone's thoughts. It suits big stories with many people, but it keeps readers at a distance and is the hardest to do well."
    },
    {
      "heading": "One head per scene.",
      "body": "Jumping between characters' thoughts in the same scene (\"head-hopping\") leaves readers unsure whose feelings they are reading. Change point of view at a scene break or a new chapter, and make it clear in the first lines whose eyes we are behind."
    },
    {
      "heading": "Stories inside stories.",
      "body": "*Frankenstein* opens with letters from an explorer, who then hears Victor's story, and inside it the creature tells his own. Each part keeps one narrator, so readers always know who is speaking."
    },
    {
      "heading": "Choose by asking two questions.",
      "body": "Whose life changes most? Who knows the secret you want to keep from readers until the end? Often the answer to the first is your viewpoint character, and the answer to the second is not."
    }
  ],
  "tryIt": {
    "title": "One moment, two narrators",
    "text": "Write the same short moment twice: once in first person from one character, once in close third from the other person in the scene. Notice what each version can't show.",
    "minutes": 15
  },
  "related": [
    "show-and-tell",
    "writing-dialogue"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-03",
  "search": {
    "title": "Point of view in writing: how to choose first or third person",
    "description": "First person, close third or a narrator who knows everything? How each one works, how to choose, and how to switch without losing readers.",
    "hidden": false
  }
}$json$::jsonb);

drop function pg_temp.seed_guide_version(text, text, text, jsonb);
