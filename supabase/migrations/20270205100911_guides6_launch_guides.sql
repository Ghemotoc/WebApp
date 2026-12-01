/*
 * Migration: the writing guides go live (story GUIDES-6; spec "Guides: writing guides research,
 * content, pages and staff tools", tabs "Summary" and "Guides: the launch 12", Robert, 28 Nov
 * 2026).
 *
 * What it adds, all in the CMS (CLAUDE.md rule 4: website page text lives only there):
 *   1. The Guides home's own words (area "home") and the six areas staff manage: Start,
 *      Characters, Scenes and structure, Serial writing, Poems plays and non-fiction, Edit and
 *      share.
 *   2. The guide author Robert (first name only, as he chose for About us, 30 Nov 2026).
 *   3. The 12 launch guides, published in English (Robert, 28 Nov 2026: English first), each
 *      crediting Robert, with its search title (search words first; the site's title pattern adds
 *      the brand), its search description, related guides among the 12 and a review day 12
 *      months on (GUIDES-4 "Due for review"). The classic example of each guide sits in its box
 *      (board A13) instead of inside a step, so it isn't said twice.
 *   4. The three first-story help pages (books_d04_first_story_guides) become Start guides with
 *      their English and Romanian texts, picked for the empty Write page ("write", GUIDES-6),
 *      and the help pages are taken down with a removal version, as Staff › Website does, so
 *      their earlier versions stay for Restore. Their old addresses forward with a 301
 *      (server/guide-forwards.ts).
 * Staff picks (GUIDES-5): "Start here" on the Guides home, Home's "Tools for the next chapter"
 * and the Writers' hub's "Writing guides" each get guides of their own; staff change them in
 * Staff › Website › Guides.
 * Every published guide joins the sitemap by itself (sitemap_guide_entries(), GUIDES-3).
 * {{productName}} is filled from the brand settings when a page is drawn, so a rename needs no
 * change here.
 * Safe to run twice: each version is added only when that entry has no version in that language,
 * and a help page is taken down only while it is still live.
 */

/**
 * seed_guide_version: publishes one version of a guide kind from today, unless the entry already
 * has a version in that language (staging may hold staff's own by then).
 * Inputs: the kind, the entry's address, the language and the content.
 */
create function pg_temp.seed_guide_version(guide_kind text, guide_key text, guide_language text,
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

/* ---------- 1 to 4. The areas, the author and the guides ---------- */

select pg_temp.seed_guide_version('guide_area', 'home', 'en', $json${
  "title": "Writing guides",
  "summary": "Short, practical guides to writing stories, poems and plays, each with an exercise to try.",
  "order": 0
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'start', 'en', $json${
  "title": "Start",
  "summary": "Begin a story, find an idea and keep going.",
  "order": 1
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'characters', 'en', $json${
  "title": "Characters",
  "summary": "People readers care about: what they want, what stops them and what they could lose.",
  "order": 2
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'scenes-and-structure', 'en', $json${
  "title": "Scenes and structure",
  "summary": "Dialogue, showing and telling, and scenes that move the story on.",
  "order": 3
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'serial-writing', 'en', $json${
  "title": "Serial writing",
  "summary": "Chapters readers finish and endings that bring them back for the next one.",
  "order": 4
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'poems-plays-non-fiction', 'en', $json${
  "title": "Poems, plays and non-fiction",
  "summary": "First poems, plays and true stories, each with a shape of its own.",
  "order": 5
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_area', 'edit-and-share', 'en', $json${
  "title": "Edit and share",
  "summary": "Edit your own draft, and give and get feedback that helps.",
  "order": 6
}$json$::jsonb);

select pg_temp.seed_guide_version('guide_author', 'robert', 'en', $json${
  "name": "Robert",
  "role": "Founder",
  "bio": "Started {{productName}} so writers could publish one chapter at a time and hear from readers as they go. Writes and edits the first guides."
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'how-to-start-a-story', 'en', $json${
  "title": "How to start a story",
  "summary": "Start when something changes, and end the first scene on a question.",
  "subtitle": "Start late, give readers one person to follow and one question to carry. Five steps and a 10-minute exercise.",
  "area": "start",
  "level": "first_steps",
  "order": 1,
  "minutes": 2,
  "intro": "A good opening makes one promise: something is about to change. These five steps get you there without planning the whole book.",
  "steps": [
    {
      "heading": "Start when something changes.",
      "body": "Skip the alarm clock and the breakfast. Begin on the day that is different."
    },
    {
      "heading": "Give readers one person to follow.",
      "body": "Pick one character and stay close to them. Show what they want right now, even something small: a seat on the bus, an answer to a message, five minutes alone."
    },
    {
      "heading": "Put something in the way.",
      "body": "A want with nothing against it is a list of errands. Add one thing that pushes back: another person, a rule, a secret, the clock."
    },
    {
      "heading": "Leave out what readers can work out.",
      "body": "You don't need the character's age, hair colour and family tree on page one. Give one sharp detail instead of five vague ones. Readers like working things out."
    },
    {
      "heading": "End the first scene with a question.",
      "body": "Close the opening on something unanswered: a knock, a lie, a letter nobody opens. That question is what turns the page."
    }
  ],
  "example": {
    "title": "The Metamorphosis",
    "author": "Franz Kafka",
    "text": "The story opens with Gregor Samsa waking up as a giant insect. The change is in the first sentence, and the rest of the story is about what it costs.",
    "link": ""
  },
  "tryIt": {
    "title": "Your first 150 words",
    "text": "Write the first 150 words of a story that begins on the day something changes. Then cross out your first paragraph and read what is left. Often the story starts there.",
    "minutes": 10
  },
  "related": [
    "finding-a-story-idea",
    "hooks-at-the-end-of-a-chapter"
  ],
  "author": "robert",
  "picks": [
    "guides_home"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to start a story: 5 steps for a first page readers keep reading",
    "description": "Start late, give readers one person to follow and one question to carry. Five steps and a 10-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'finding-a-story-idea', 'en', $json${
  "title": "Finding a story idea",
  "summary": "Ideas come from a \"what if\" about something you already notice.",
  "subtitle": "Story ideas come from asking \"what if\" about something you already notice. Five ways to find one and a 10-minute exercise.",
  "area": "start",
  "level": "first_steps",
  "order": 2,
  "minutes": 2,
  "intro": "Most story ideas start as a question about something ordinary. You don't need a brilliant idea; you need one that makes you curious enough to keep going.",
  "steps": [
    {
      "heading": "Ask \"what if\".",
      "body": "Take something you saw today and push it one step. What if the bus never stopped? What if the new neighbour already knew your name?"
    },
    {
      "heading": "Start from a feeling, not a plot.",
      "body": "Think of a time you were embarrassed, jealous or brave. Give that feeling to someone who isn't you, in a place you have never been."
    },
    {
      "heading": "Put two things together.",
      "body": "A lighthouse and a talent show. A wedding and a storm warning. Two ideas that don't belong together make a third one."
    },
    {
      "heading": "Steal the shape, not the story.",
      "body": "Every writer borrows. Take the shape of a story you love (a stranger arrives; a promise has to be kept) and fill it with your own people and places."
    },
    {
      "heading": "Keep a list.",
      "body": "Ideas vanish. Keep a note on your phone or in a notebook and add one line a day: a strange sentence you overheard, a picture, a question."
    }
  ],
  "example": {
    "title": "The Time Machine",
    "author": "H. G. Wells",
    "text": "The whole book grows from one \"what if\": what if a man could travel to the far future and see how it turned out?",
    "link": ""
  },
  "tryIt": {
    "title": "Ten \"what if\" lines",
    "text": "Write ten \"what if\" lines without stopping. Circle the one that makes you want to write the next sentence.",
    "minutes": 10
  },
  "related": [
    "how-to-start-a-story",
    "planning-without-a-plan"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to find a story idea: 5 ways to start from what you notice",
    "description": "Story ideas come from asking \"what if\" about something you already notice. Five ways to find one and a 10-minute exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'planning-without-a-plan', 'en', $json${
  "title": "Planning without a plan",
  "summary": "Know the start, one turn and a possible end; discover the rest.",
  "subtitle": "Know where it starts, one turn in the middle and a possible ending. Discover the rest as you write.",
  "area": "start",
  "level": "first_steps",
  "order": 3,
  "minutes": 2,
  "intro": "Some writers plan every chapter; others plan nothing. Most stories need just enough of a plan to keep moving: four things.",
  "steps": [
    {
      "heading": "The start.",
      "body": "Who is your main character, and what changes for them on page one?"
    },
    {
      "heading": "What they want.",
      "body": "One clear want gives the story direction."
    },
    {
      "heading": "One turn in the middle.",
      "body": "Something that makes the want harder or changes what it means: a secret comes out, a friend becomes a rival."
    },
    {
      "heading": "A possible ending.",
      "body": "It can change. Knowing where you might land helps you choose what to put in on the way.\n\nEverything else, you can discover by writing. If you get stuck, go back to the want: what would your character try next?"
    }
  ],
  "example": {
    "title": "Pride and Prejudice",
    "author": "Jane Austen",
    "text": "The first line tells you what the world wants (a rich single man must be \"in want of a wife\"), and the whole novel plays with it.",
    "link": ""
  },
  "tryIt": {
    "title": "Your story in three sentences",
    "text": "Write your story in three sentences: the start, the turn, the ending.",
    "minutes": 10
  },
  "related": [
    "goals-conflict-and-stakes",
    "writing-in-chapters"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to plan a story without an outline: 4 things to know first",
    "description": "Know where it starts, one turn in the middle and a possible ending. Discover the rest as you write.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'making-characters-people-care-about', 'en', $json${
  "title": "Making characters people care about",
  "summary": "Give them a want, a flaw and one surprising detail.",
  "subtitle": "Give characters a want, a flaw and one surprising detail. Five steps and a 100-word exercise.",
  "area": "characters",
  "level": "first_steps",
  "order": 1,
  "minutes": 2,
  "intro": "Readers don't need to like a character. They need to understand them and want to know what they do next.",
  "steps": [
    {
      "heading": "Give them a want.",
      "body": "Big or small, it needs to be clear. A character who wants nothing just waits around."
    },
    {
      "heading": "Give them a flaw that gets in the way.",
      "body": "Pride, fear, a short temper, a habit of lying. The flaw makes the want harder to reach."
    },
    {
      "heading": "Show them through what they do.",
      "body": "Let one action or one line of speech show who someone is, before you describe them at all."
    },
    {
      "heading": "Add one surprising detail.",
      "body": "The bully who keeps a pressed flower in a book. The shy girl who knows every word of a rap song. One detail that doesn't fit makes a character feel real."
    },
    {
      "heading": "Let them change, a little.",
      "body": "By the end, the character should see something they couldn't see at the start."
    }
  ],
  "example": {
    "title": "Little Women",
    "author": "Louisa May Alcott",
    "text": "The novel opens with Jo complaining that Christmas won't be Christmas without any presents. In one line Alcott shows Jo's honesty and her impatience, without describing her at all.",
    "link": ""
  },
  "tryIt": {
    "title": "A character's morning",
    "text": "Write your character's morning in 100 words. Show their want and their flaw without naming either.",
    "minutes": 10
  },
  "related": [
    "goals-conflict-and-stakes",
    "writing-dialogue"
  ],
  "author": "robert",
  "picks": [
    "guides_home",
    "hub"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to create a character readers care about: 5 steps",
    "description": "Give characters a want, a flaw and one surprising detail. Five steps and a 100-word exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'goals-conflict-and-stakes', 'en', $json${
  "title": "Goals, conflict and stakes",
  "summary": "What do they want, what stops them, and what do they lose?",
  "subtitle": "What does your character want, what stops them, and what do they lose if they fail? Three questions and a short exercise.",
  "area": "characters",
  "level": "going_further",
  "order": 2,
  "minutes": 2,
  "intro": "Three questions sit under every story. If you can answer them, you can keep writing.",
  "steps": [
    {
      "heading": "Goal: what do they want?",
      "body": "Make it something you could film. \"Be happy\" is hard to show; \"win the scholarship\" is not."
    },
    {
      "heading": "Conflict: what stops them?",
      "body": "A person, a rule, nature, their own flaw."
    },
    {
      "heading": "Stakes: what happens if they fail?",
      "body": "Stakes don't have to be life or death. Losing a friend's trust can matter more to a reader than the end of the world."
    },
    {
      "heading": "Raise them as you go.",
      "body": "Each time your character tries and fails, make the next try cost a little more."
    }
  ],
  "example": {
    "title": "Treasure Island",
    "author": "Robert Louis Stevenson",
    "text": "Jim Hawkins wants the treasure, and Long John Silver wants it too.",
    "link": ""
  },
  "tryIt": {
    "title": "Goal, conflict, stakes",
    "text": "For your story, write one line each: the goal, the conflict, the stakes. Then make the stakes one step bigger.",
    "minutes": 10
  },
  "related": [
    "making-characters-people-care-about",
    "planning-without-a-plan"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "Goals, conflict and stakes: what every story needs",
    "description": "What does your character want, what stops them, and what do they lose if they fail? Three questions and a short exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'writing-dialogue', 'en', $json${
  "title": "Writing dialogue",
  "summary": "People rarely say exactly what they mean.",
  "subtitle": "People rarely say exactly what they mean. Six tips for natural dialogue, with punctuation and an exercise.",
  "area": "scenes-and-structure",
  "level": "first_steps",
  "order": 1,
  "minutes": 2,
  "intro": "Good dialogue sounds like talk but works harder than talk. Every line should show who someone is or move the story on.",
  "steps": [
    {
      "heading": "Let people avoid the point.",
      "body": "Real people dodge, joke and change the subject."
    },
    {
      "heading": "Cut the small talk.",
      "body": "Skip \"Hi, how are you?\" unless the answer matters. Enter the conversation late and leave early."
    },
    {
      "heading": "Give each person their own voice.",
      "body": "One speaks in short bursts; another never finishes a sentence. Cover the names: can you still tell who is talking?"
    },
    {
      "heading": "Use \"said\" most of the time.",
      "body": "It disappears on the page. \"Exclaimed\", \"retorted\" and \"growled\" pull readers out of the scene."
    },
    {
      "heading": "Mix talk with action.",
      "body": "A character pours tea, looks away, picks at a sleeve. Small actions show what the words hide."
    },
    {
      "heading": "Punctuate it cleanly.",
      "body": "New speaker, new paragraph. The comma goes inside the quote marks: \"I'm fine,\" she said."
    }
  ],
  "example": {
    "title": "The Importance of Being Earnest",
    "author": "Oscar Wilde",
    "text": "The characters talk about cucumber sandwiches while they lie about who they are.",
    "link": ""
  },
  "tryIt": {
    "title": "Two people lying",
    "text": "Write a conversation where both people lie. Don't explain the lies; let readers spot them.",
    "minutes": 15
  },
  "related": [
    "show-and-tell",
    "making-characters-people-care-about"
  ],
  "author": "robert",
  "picks": [
    "home"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to write dialogue: 6 tips for conversations that sound real",
    "description": "People rarely say exactly what they mean. Six tips for natural dialogue, with punctuation and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'show-and-tell', 'en', $json${
  "title": "Show and tell",
  "summary": "Show what matters, tell what doesn't, and know which is which.",
  "subtitle": "Show what matters, tell what doesn't, and know which is which. Five steps with examples and an exercise.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 2,
  "minutes": 2,
  "intro": "\"Show, don't tell\" is the most repeated writing rule. It is half right: good writers do both.",
  "steps": [
    {
      "heading": "Showing means letting readers see it.",
      "body": "\"She was angry\" tells. \"She put the cup down so hard the tea jumped\" shows."
    },
    {
      "heading": "Show the moments that matter.",
      "body": "Big feelings, turning points and first meetings deserve a scene."
    },
    {
      "heading": "Tell to move fast.",
      "body": "\"Three weeks passed\" is fine. Nobody wants every day of those weeks."
    },
    {
      "heading": "Trust readers.",
      "body": "Name fewer feelings. Show a gesture or a detail and let readers do the rest."
    },
    {
      "heading": "Don't overdo it.",
      "body": "Five sentences of clenched fists and racing hearts can be worse than one plain line. Pick one strong detail."
    }
  ],
  "example": {
    "title": "Short stories",
    "author": "Anton Chekhov",
    "text": "His stories rarely name a feeling; they show a gesture or a detail and let readers do the rest.",
    "link": ""
  },
  "tryIt": {
    "title": "Angry, three ways",
    "text": "Rewrite \"She was angry\" three ways: through an action, through something she says, and through what she notices.",
    "minutes": 10
  },
  "related": [
    "writing-dialogue",
    "editing-your-own-draft"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "Show don't tell: what it means and when to tell instead",
    "description": "Show what matters, tell what doesn't, and know which is which. Five steps with examples and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'writing-in-chapters', 'en', $json${
  "title": "Writing in chapters",
  "summary": "Each chapter changes one thing and asks one question.",
  "subtitle": "Each chapter changes one thing and asks one question. Five steps for chapters readers finish, and an exercise.",
  "area": "serial-writing",
  "level": "first_steps",
  "order": 1,
  "minutes": 2,
  "intro": "On {{productName}}, stories come out one chapter at a time. Each chapter is a small story of its own.",
  "steps": [
    {
      "heading": "Change one thing.",
      "body": "By the end of a chapter something is different: a secret is out, a choice is made, someone leaves."
    },
    {
      "heading": "Keep one question open.",
      "body": "Readers carry a question into the next chapter. Answer an old one, open a new one."
    },
    {
      "heading": "Pick a length and mostly stick to it.",
      "body": "1,500 to 3,000 words reads well on a phone. Shorter is fine for a fast scene."
    },
    {
      "heading": "Start close to the action.",
      "body": "Skip the warm-up. Open the chapter in the middle of something happening."
    },
    {
      "heading": "Publish on a rhythm.",
      "body": "Readers return when they know when the next chapter comes. Once a week is a good start; you can schedule chapters ahead."
    }
  ],
  "example": {
    "title": "Great Expectations",
    "author": "Charles Dickens",
    "text": "Dickens published it in weekly parts, and most parts start in the middle of something happening.",
    "link": ""
  },
  "tryIt": {
    "title": "One scene, two chapters",
    "text": "Take a scene you have written and split it into two chapters. Where is the best place to cut?",
    "minutes": 15
  },
  "related": [
    "hooks-at-the-end-of-a-chapter",
    "planning-without-a-plan"
  ],
  "author": "robert",
  "picks": [
    "guides_home"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to write a chapter: length, shape and where to end it",
    "description": "Each chapter changes one thing and asks one question. Five steps for chapters readers finish, and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'hooks-at-the-end-of-a-chapter', 'en', $json${
  "title": "Hooks at the end of a chapter",
  "summary": "End on a turn, a choice or a question, not a cliff every time.",
  "subtitle": "End on a turn, a choice or a question, not a cliffhanger every time. Four hooks and an exercise.",
  "area": "serial-writing",
  "level": "going_further",
  "order": 2,
  "minutes": 2,
  "intro": "A hook is any reason to read on. It doesn't have to be a cliffhanger.",
  "steps": [
    {
      "heading": "A reveal.",
      "body": "One new fact that changes what the reader thought was going on."
    },
    {
      "heading": "A choice.",
      "body": "The character has to decide, and the chapter ends before they do."
    },
    {
      "heading": "A question.",
      "body": "A letter arrives; a name is mentioned; someone isn't where they should be."
    },
    {
      "heading": "A quiet change.",
      "body": "Sometimes the strongest ending is calm: a character realises something and the reader feels the ground shift.\n\nUse cliffhangers sparingly. If every chapter ends with danger, readers stop believing it."
    }
  ],
  "example": {
    "title": "The Hound of the Baskervilles",
    "author": "Arthur Conan Doyle",
    "text": "A chapter ends with Dr Mortimer saying the footprints were those of a gigantic hound. One line turns a mystery into a fear.",
    "link": ""
  },
  "tryIt": {
    "title": "Three last lines",
    "text": "Write three possible last lines for your next chapter: a reveal, a choice and a quiet change. Pick the one that makes you want to write the next chapter.",
    "minutes": 10
  },
  "related": [
    "writing-in-chapters",
    "how-to-start-a-story"
  ],
  "author": "robert",
  "picks": [
    "home"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to end a chapter: 4 kinds of hook that make readers turn the page",
    "description": "End on a turn, a choice or a question, not a cliffhanger every time. Four hooks and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'writing-your-first-poem', 'en', $json${
  "title": "Writing your first poem",
  "summary": "Start from one image and let sound do half the work.",
  "subtitle": "Start from one image and let sound do half the work. Five steps for a first poem and a six-line exercise.",
  "area": "poems-plays-non-fiction",
  "level": "first_steps",
  "order": 1,
  "minutes": 2,
  "intro": "A poem doesn't have to rhyme or be long. It has to make a reader see or feel one thing clearly.",
  "steps": [
    {
      "heading": "Start with one image.",
      "body": "Not \"love\" or \"sadness\", but a cracked phone screen, a coat on a chair, rain on a bus window."
    },
    {
      "heading": "Look closely.",
      "body": "Write down what you see, hear, smell and touch. Specific words beat big ones."
    },
    {
      "heading": "Let the image carry the feeling.",
      "body": "One image says more than a page of explanation."
    },
    {
      "heading": "Listen to the sound.",
      "body": "Read every line aloud. Repeat a sound, break a line where you would pause for breath."
    },
    {
      "heading": "Cut.",
      "body": "Take out every word the poem doesn't need, then one more.\n\nOn {{productName}}, set the chapter's Layout to Poem so your line breaks stay exactly where you put them."
    }
  ],
  "example": {
    "title": "Poems",
    "author": "Emily Dickinson",
    "text": "Dickinson wrote that hope is \"the thing with feathers\": one image says more than a page of explanation.",
    "link": ""
  },
  "tryIt": {
    "title": "Six lines, one object",
    "text": "Write a six-line poem about one object in the room. Don't name the feeling it gives you.",
    "minutes": 10
  },
  "related": [
    "show-and-tell",
    "editing-your-own-draft"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to write a poem: 5 steps for a first poem",
    "description": "Start from one image and let sound do half the work. Five steps for a first poem and a six-line exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'editing-your-own-draft', 'en', $json${
  "title": "Editing your own draft",
  "summary": "Edit in passes: story first, scenes next, sentences last.",
  "subtitle": "Edit in passes: the story first, then scenes, then sentences. Six steps and a cut-10% exercise.",
  "area": "edit-and-share",
  "level": "going_further",
  "order": 1,
  "minutes": 2,
  "intro": "The first draft is for you. Editing is for the reader. Do it in passes, from big to small.",
  "steps": [
    {
      "heading": "Rest it.",
      "body": "Leave the draft for a day or more. You will see it with fresh eyes."
    },
    {
      "heading": "Read it as a reader.",
      "body": "Read it through without fixing anything. Note where you got bored or confused."
    },
    {
      "heading": "Fix the story first.",
      "body": "Does every scene change something? Cut or merge the ones that don't."
    },
    {
      "heading": "Then fix scenes.",
      "body": "Does each one start late and end early? Is it clear whose point of view we are in?"
    },
    {
      "heading": "Then fix sentences.",
      "body": "Cut repeated words, weak verbs and \"very\". Read dialogue aloud."
    },
    {
      "heading": "Check the last details.",
      "body": "Spelling, names, punctuation. Use the editor's spelling check, then read it once more yourself."
    }
  ],
  "tryIt": {
    "title": "Cut 10%",
    "text": "Take one chapter and cut 10% of its words without losing anything that matters.",
    "minutes": 15
  },
  "related": [
    "giving-and-getting-feedback",
    "show-and-tell"
  ],
  "author": "robert",
  "picks": [
    "home"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to edit your own writing: 6 passes from story to sentences",
    "description": "Edit in passes: the story first, then scenes, then sentences. Six steps and a cut-10% exercise.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'giving-and-getting-feedback', 'en', $json${
  "title": "Giving and getting feedback",
  "summary": "Say what works, ask one question, suggest one change.",
  "subtitle": "Say what works, ask one question, suggest one change. A four-step pattern for kind, useful comments.",
  "area": "edit-and-share",
  "level": "first_steps",
  "order": 2,
  "minutes": 2,
  "intro": "Good feedback helps the writer write the next draft. It is kind, specific and short.",
  "steps": [
    {
      "heading": "Say what works.",
      "body": "Name one thing exactly: \"The line about the cold tea made me laugh.\""
    },
    {
      "heading": "Ask one question.",
      "body": "\"Why does Maya trust him so quickly?\" A question helps more than a verdict."
    },
    {
      "heading": "Suggest one change.",
      "body": "One. A writer can act on one suggestion; ten feel like a wall."
    },
    {
      "heading": "Talk about the writing, never the writer.",
      "body": "\"This scene moves fast\", not \"You rush everything\".\n\n**When you get feedback:** thank people, wait a day before replying, and look for what several readers say. You don't have to take every suggestion. If a comment is unkind or breaks the rules, report it; a person on the moderation team reads every report."
    }
  ],
  "tryIt": {
    "title": "One comment, three parts",
    "text": "Read one chapter on {{productName}} and leave a comment that follows the pattern: one thing that works, one question, one suggestion.",
    "minutes": 10
  },
  "related": [
    "editing-your-own-draft",
    "keeping-the-work-yours"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "How to give feedback on writing: a simple pattern that helps",
    "description": "Say what works, ask one question, suggest one change. A four-step pattern for kind, useful comments.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'your-first-chapter', 'en', $json${
  "title": "Your first chapter in 5 steps",
  "summary": "Start late, end early, and give readers one question to carry.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 4,
  "minutes": 2,
  "intro": "A first chapter has one job: to make a reader want the second. These five steps get you there without a plan of the whole book.",
  "steps": [
    {
      "heading": "Start late",
      "body": "Open as close to the moment things change as you can. Skip the alarm clock, the weather report and the drive to work, unless something goes wrong on the way. If your first page explains who everyone is, try cutting it and starting on page two. Readers forgive a little confusion; they don't forgive waiting."
    },
    {
      "heading": "Give readers one person to follow",
      "body": "Pick one character and stay with them. Let the reader see what this person wants right now, even if it is small: a seat on the bus, an answer to a letter, five minutes alone. A want gives every scene a direction."
    },
    {
      "heading": "Put something in the way",
      "body": "A want with nothing against it is a list of errands. Add one thing that pushes back: another person, a rule, a secret, the clock. The first chapter doesn't need the book's big problem yet, only a sign that trouble has started."
    },
    {
      "heading": "Leave out what the reader can work out",
      "body": "Trust readers with gaps. Show a cold cup of tea and a coat still on, and they will guess she has been sitting there a long time. Every line of explanation you cut leaves room for the reader to take part."
    },
    {
      "heading": "End early, on a question",
      "body": "Stop the chapter before the scene settles. End on a choice not yet made, a door not yet opened, a line that changes what came before. The question a reader carries into chapter two is the reason they come back.\n\nWhen you're ready, publish the chapter from the editor, or schedule it for later. Only you can see the story until then."
    }
  ],
  "tryIt": {
    "title": "Before you publish",
    "text": "Read the chapter out loud once: where you stumble, readers will too. Cut the first paragraph and see if anything is lost; often nothing is. Then check the last line. Would you turn the page?",
    "minutes": 10
  },
  "related": [
    "how-to-start-a-story",
    "hooks-at-the-end-of-a-chapter"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "Start late, end early, and give readers one question to carry.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'your-first-chapter', 'ro', $json${
  "title": "Primul capitol în 5 pași",
  "summary": "Începe târziu, termină devreme și lasă-i cititorului o întrebare de dus mai departe.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 4,
  "minutes": 2,
  "intro": "Un prim capitol are o singură treabă: să-l facă pe cititor să-l vrea pe al doilea. Acești cinci pași te duc acolo fără un plan al întregii cărți.",
  "steps": [
    {
      "heading": "Începe târziu",
      "body": "Deschide cât mai aproape de momentul în care ceva se schimbă. Sari peste ceasul deșteptător, peste vreme și peste drumul spre serviciu, dacă nu se întâmplă ceva pe drum. Dacă prima pagină explică cine e fiecare, încearcă s-o tai și să începi cu pagina a doua. Cititorii iartă puțină confuzie; nu iartă așteptarea."
    },
    {
      "heading": "Dă-i cititorului un om de urmărit",
      "body": "Alege un personaj și rămâi cu el. Lasă-l pe cititor să vadă ce vrea omul acesta chiar acum, chiar dacă e ceva mic: un loc în autobuz, un răspuns la o scrisoare, cinci minute singur. O dorință dă fiecărei scene o direcție."
    },
    {
      "heading": "Pune ceva în cale",
      "body": "O dorință fără nimic împotrivă e o listă de treburi. Adaugă un lucru care se opune: alt om, o regulă, un secret, timpul. Primul capitol nu are nevoie încă de marea problemă a cărții, doar de un semn că necazul a început."
    },
    {
      "heading": "Lasă deoparte ce poate ghici cititorul",
      "body": "Ai încredere în cititori și lasă goluri. Arată un ceai rece și o haină încă pe umeri, iar ei vor ghici că ea stă acolo de mult. Fiecare rând de explicație pe care îl tai lasă loc cititorului să participe."
    },
    {
      "heading": "Termină devreme, cu o întrebare",
      "body": "Oprește capitolul înainte ca scena să se liniștească. Termină cu o alegere încă nefăcută, o ușă încă închisă, un rând care schimbă ce a fost înainte. Întrebarea pe care cititorul o duce în capitolul doi e motivul pentru care se întoarce.\n\nCând ești gata, publică capitolul din editor sau programează-l pentru mai târziu. Până atunci, doar tu vezi povestea."
    }
  ],
  "tryIt": {
    "title": "Înainte să publici",
    "text": "Citește capitolul o dată cu voce tare: unde te împiedici tu, se vor împiedica și cititorii. Taie primul paragraf și vezi dacă se pierde ceva; de multe ori, nu se pierde nimic. Apoi verifică ultimul rând. Ai da pagina?",
    "minutes": 10
  },
  "related": [
    "how-to-start-a-story",
    "hooks-at-the-end-of-a-chapter"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "Începe târziu, termină devreme și lasă-i cititorului o întrebare de dus mai departe.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'show-then-tell', 'en', $json${
  "title": "Show, then tell (a little)",
  "summary": "When telling is fine, and when a scene does it better.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 5,
  "minutes": 2,
  "intro": "\"Show, don't tell\" is the most repeated writing advice there is, and it is only half right. Good stories do both. The skill is knowing which one a moment needs.",
  "steps": [
    {
      "heading": "Show the moments that matter",
      "body": "When something changes for a character, slow down and let the reader be there. Give them what the character sees, hears and does, and let them feel the change for themselves.\n\nTelling: *Mara was furious with her brother.*\n\nShowing: *Mara set the plate down so hard the fork jumped. \"Fine,\" she said. \"Keep it.\"*\n\nThe second asks the reader to notice, and noticing is what makes a scene stay with someone."
    },
    {
      "heading": "Tell the parts in between",
      "body": "Not every hour deserves a scene. Travel, waiting, the three weeks before the exam: tell them in a line and move on. *They drove north for two days and barely spoke.* That sentence does in nine words what a scene would take pages to do, and the reader is grateful."
    },
    {
      "heading": "Tell a little after you show",
      "body": "Sometimes one line of telling, right after a scene, makes it land. The reader has seen the moment; a short reflection gives it weight.\n\n*Mara set the plate down so hard the fork jumped. \"Fine,\" she said. \"Keep it.\" It was the last thing she gave him for a year.*\n\nThe last sentence tells, but only because the scene earned it."
    }
  ],
  "tryIt": {
    "title": "A quick test",
    "text": "Look at a paragraph and ask: is this a moment that changes something? If yes, show it. If it only gets us from one moment to the next, tell it, briefly. If you're not sure, try both and read them out loud.",
    "minutes": 10
  },
  "related": [
    "show-and-tell",
    "writing-dialogue"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "When telling is fine, and when a scene does it better.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'show-then-tell', 'ro', $json${
  "title": "Arată, apoi spune (puțin)",
  "summary": "Când e bine să spui și când o scenă face treaba mai bine.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 5,
  "minutes": 2,
  "intro": "„Arată, nu spune” e cel mai repetat sfat despre scris și e adevărat doar pe jumătate. Poveștile bune fac amândouă. Meșteșugul e să știi de care are nevoie fiecare moment.",
  "steps": [
    {
      "heading": "Arată momentele care contează",
      "body": "Când ceva se schimbă pentru un personaj, încetinește și lasă-l pe cititor să fie acolo. Dă-i ce vede, aude și face personajul și lasă-l să simtă singur schimbarea.\n\nSpus: *Mara era furioasă pe fratele ei.*\n\nArătat: *Mara a pus farfuria jos atât de tare, încât furculița a sărit. „Bine”, a zis. „Păstreaz-o.”*\n\nA doua variantă îi cere cititorului să observe, iar observația e ce face o scenă să rămână cu cineva."
    },
    {
      "heading": "Spune ce e între ele",
      "body": "Nu fiecare oră merită o scenă. Drumurile, așteptarea, cele trei săptămâni dinaintea examenului: spune-le într-un rând și mergi mai departe. *Au condus spre nord două zile și aproape că n-au vorbit.* Fraza aceasta face în câteva cuvinte ce ar lua pagini întregi unei scene, iar cititorul îți mulțumește."
    },
    {
      "heading": "Spune puțin după ce arăți",
      "body": "Uneori, un singur rând spus, imediat după o scenă, o face să cântărească. Cititorul a văzut momentul; o reflecție scurtă îi dă greutate.\n\n*Mara a pus farfuria jos atât de tare, încât furculița a sărit. „Bine”, a zis. „Păstreaz-o.” A fost ultimul lucru pe care i l-a dat timp de un an.*\n\nUltima frază spune, dar doar pentru că scena a meritat-o."
    }
  ],
  "tryIt": {
    "title": "Un test rapid",
    "text": "Uită-te la un paragraf și întreabă-te: e un moment care schimbă ceva? Dacă da, arată-l. Dacă doar ne duce de la un moment la altul, spune-l, pe scurt. Dacă nu ești sigur, încearcă-le pe amândouă și citește-le cu voce tare.",
    "minutes": 10
  },
  "related": [
    "show-and-tell",
    "writing-dialogue"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "Când e bine să spui și când o scenă face treaba mai bine.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'keeping-the-work-yours', 'en', $json${
  "title": "Keeping the work yours",
  "summary": "What {{productName}} may do with a story, and what it never can.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 6,
  "minutes": 2,
  "intro": "Before you publish, it helps to know where you stand. The short version: the story stays yours.",
  "steps": [
    {
      "heading": "What {{productName}} may do",
      "body": "- **Show it to readers**, where you choose: everyone, only people with the link, or nobody yet.\n- **Make a preview** of it when you share a link, so the link shows the title and the opening lines.\n- **Hide it or cut out one passage** if it breaks the law or the [community guidelines](/legal/guidelines). A moderator leaves \"[Removed by the moderation team]\" where the passage was, and tells you why. You can appeal."
    },
    {
      "heading": "What {{productName}} never can",
      "body": "- **Change your words.** Staff never edit a writer's text, not even if you ask. You make every change yourself.\n- **Sell, print or translate it**, or give it to anyone else. If that ever comes up, you are asked first, separately and in writing, and you can say no.\n- **Claim it.** You keep the copyright and your rights as an author: to be named the way you choose and to have the work kept whole."
    },
    {
      "heading": "What you can always do",
      "body": "- **Change who can read it** in Story settings, at any time.\n- **Take it with you**: download every story as a file whenever you like.\n- **Delete it.** A deleted story stays in Recently deleted for 30 days, then it is gone for good.\n\nThe full answers are on [Writers' rights](/help/writers-rights), and the [terms](/legal/terms) say it in legal words."
    }
  ],
  "tryIt": {
    "title": "Check who can read it",
    "text": "Open Story settings for your story and choose who can read it now: everyone, only people with the link, or nobody yet. You can change it again at any time.",
    "minutes": 5
  },
  "related": [
    "giving-and-getting-feedback"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "What {{productName}} may do with a story, and what it never can.",
    "hidden": false
  }
}$json$::jsonb);

select pg_temp.seed_guide_version('guide', 'keeping-the-work-yours', 'ro', $json${
  "title": "Opera rămâne a ta",
  "summary": "Ce poate face {{productName}} cu o poveste și ce nu poate niciodată.",
  "subtitle": "",
  "area": "start",
  "level": "first_steps",
  "order": 6,
  "minutes": 2,
  "intro": "Înainte să publici, e bine să știi unde te afli. Pe scurt: povestea rămâne a ta.",
  "steps": [
    {
      "heading": "Ce poate face {{productName}}",
      "body": "- **O arată cititorilor**, unde alegi tu: tuturor, doar celor care au linkul sau nimănui deocamdată.\n- **Face o previzualizare** când trimiți un link, ca linkul să arate titlul și primele rânduri.\n- **O ascunde sau taie un singur pasaj** dacă încalcă legea sau [regulile comunității](/legal/guidelines). Un moderator lasă „[Eliminat de echipa de moderare]” în locul pasajului și îți spune de ce. Poți contesta decizia."
    },
    {
      "heading": "Ce nu poate face {{productName}} niciodată",
      "body": "- **Să-ți schimbe cuvintele.** Echipa nu editează niciodată textul unui scriitor, nici dacă o rogi. Fiecare schimbare o faci tu.\n- **Să o vândă, să o tipărească sau să o traducă** ori să o dea altcuiva. Dacă se pune vreodată problema, ești întrebat întâi, separat și în scris, și poți spune nu.\n- **Să și-o însușească.** Păstrezi drepturile de autor și drepturile morale: să fii numit cum alegi și ca opera să rămână întreagă."
    },
    {
      "heading": "Ce poți face oricând",
      "body": "- **Schimbi cine o poate citi**, din Setările poveștii, oricând.\n- **O iei cu tine**: descarci fiecare poveste ca fișier oricând vrei.\n- **O ștergi.** O poveste ștearsă stă 30 de zile în Șterse recent, apoi dispare definitiv.\n\nRăspunsurile complete sunt în [Drepturile scriitorilor](/help/writers-rights), iar [termenii](/legal/terms) le spun în limbaj juridic."
    }
  ],
  "tryIt": {
    "title": "Verifică cine o poate citi",
    "text": "Deschide Setările poveștii și alege cine o poate citi acum: tuturor, doar celor care au linkul sau nimănui deocamdată. Poți schimba oricând.",
    "minutes": 5
  },
  "related": [
    "giving-and-getting-feedback"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-01",
  "search": {
    "title": "",
    "description": "Ce poate face {{productName}} cu o poveste și ce nu poate niciodată.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 4. The first-story help pages are taken down ---------- */

-- A published removal from today hides each page (admin_remove_cms_entry() does the same); its
-- earlier versions stay, so staff can still restore one. clock_timestamp() makes the removal the
-- latest version even within this transaction.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, is_removal, show_from,
   published_at)
select 'help_page', moved.entry_key, null, moved.language_code, '{}'::jsonb, 'published', true,
  public.romania_today(), clock_timestamp()
from (values
  ('first-story-1-first-chapter', 'en'), ('first-story-1-first-chapter', 'ro'),
  ('first-story-2-show-then-tell', 'en'), ('first-story-2-show-then-tell', 'ro'),
  ('first-story-3-keeping-it-yours', 'en'), ('first-story-3-keeping-it-yours', 'ro')
) as moved (entry_key, language_code)
where exists (
  select 1 from public.cms_live_versions('help_page') as live
  where live.entry_key = moved.entry_key and live.language_code = moved.language_code
);
