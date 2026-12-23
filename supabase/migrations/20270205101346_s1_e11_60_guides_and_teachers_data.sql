/*
 * Migration: one new writing guide, two guides with a new text and lines on public pages that are
 * corrected (S1-E11-60, S1-E11-64, S1-E11-65, S1-E11-63, S1-E11-87 and S1-E14-18; the weekly
 * guides, Robert, 28 Nov 2026).
 *
 * Why a migration: guides and landing pages live only in the CMS (CLAUDE.md rule 4). Adding them
 * here puts them on every database at once, and staff can still edit, unpublish or restore them.
 * What it does:
 *   1. "Keeping a character consistent", a new guide in Characters (order 4), from 25 Dec 2026.
 *   2. "Writing dialogue" gets a new text at the same address, from 1 Jan 2027.
 *   3. "How to start a story" gets a new text at the same address, from 8 Jan 2027.
 *   4. A guide may link to the forums and the Writers' hub; Publish refused those addresses.
 *   5. The teachers page (/c/teachers) says only what the Privacy notice says about students' data,
 *      in English and Romanian. It promised a data agreement that does not exist yet.
 *   6. Ten lines on /c/apps, /c/read, /c/about, /c/together, /c/teachers and /c/plans say what is
 *      true today, in both languages (S1-E11-87).
 *   7. The Help page "Warnings, limits and appeals" says how long nobody may open another account
 *      after a ban (S1-E14-18).
 * How a later day works: each version is published now with its own "show from" day. Every reader
 * of guides (published_guides(), sitemap_guide_entries(), website_content()) goes through
 * cms_live_versions(), which leaves a version out until that day begins in Romania.
 * The guides are in English only, as before. None of the three has a Romanian text.
 * What stays: a text that staff changed. Running the file twice adds nothing the second time.
 */

/* ---------- 1. Links to the forums and the Writers' hub ---------- */

/*
 * cms_link_problems: links to our own pages that don't exist, in one Markdown field. The same as
 * in 20270205100906_guides1_guide_content_kind.sql, plus three public addresses it did not know:
 * /hub, /forums and /forums/<forum>. Without them Publish refuses a guide that sends a writer to
 * the First chapters forum.
 * Input: the Markdown, the country (null for a shared page) and the field's name.
 * Returns: field:broken_link:<address> for each. Who calls it: cms_content_problems() and the
 * guide checks, so the Publish button and the steps below.
 */
create or replace function public.cms_link_problems(markdown text, market text, field_name text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $_$
  select coalesce(array_agg(field_name || ':broken_link:' || links.address), array[]::text[])
  from (
    select (regexp_matches(coalesce(markdown, ''), '\]\((/[^)\s]*)\)', 'g'))[1] as address
  ) as links
  where case
    -- A help page must exist as a shared page or in the same country, live or drafted.
    when links.address ~ '^/help/[a-z0-9-]+$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'help_page'
        and (versions.market_code is null or versions.market_code = market)
        and versions.entry_key = substring(links.address from '^/help/([a-z0-9-]+)$')
    )
    -- A landing page must exist and not be archived (CONTESTS-13a2c).
    when links.address ~ '^/c/[a-z0-9-]+/?$' then not exists (
      select 1 from public.landing_pages as pages
      where pages.slug = substring(links.address from '^/c/([a-z0-9-]+)')
        and pages.archived_at is null
    )
    -- A guide must exist, live or drafted (GUIDES-1).
    when links.address ~ '^/guides/[a-z0-9-]+/[a-z0-9-]+/?$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'guide'
        and versions.entry_key = substring(links.address from '^/guides/[a-z0-9-]+/([a-z0-9-]+)')
    )
    -- Otherwise the path must start with one of the app's public addresses.
    else links.address !~ '^/(help|guides(/[a-z0-9-]+)?|legal(/[a-z-]+)?|discover|hub|forums(/[a-z0-9-]+)?|sign-up|sign-in|contact|report|write|settings|moderator-mail|my-reports|s/[a-z0-9-]+|u/[A-Za-z0-9._-]+)?/?(#[a-z0-9-]+)?$'
  end;
$_$;

/* ---------- 2. The two steps the guides use ---------- */

/*
 * pg_temp.seed_guide_from: publishes the first version of a guide from a given day, unless the
 * entry already has a version in that language. The same idea as in guides6 to guides9.
 * Inputs: the guide's address, the language, the first day it shows and the content.
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create or replace function pg_temp.seed_guide_from(guide_key text, guide_language text,
  first_day date, guide_content jsonb)
returns void
language plpgsql
as $$
declare
  new_version public.cms_versions;
  content_problems text[];
begin
  -- Step 1: an entry that exists already keeps its text, whoever wrote it.
  if exists (
    select 1 from public.cms_versions as existing
    where existing.content_kind = 'guide' and existing.entry_key = guide_key
      and existing.language_code = guide_language
  ) then
    return;
  end if;
  -- Step 2: publish from the given day.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values ('guide', guide_key, null, guide_language, guide_content, 'published',
    first_day, clock_timestamp())
  returning * into new_version;
  -- Step 3: the same checks as the Publish button; a problem undoes the whole migration.
  content_problems := public.cms_content_problems(new_version);
  if cardinality(content_problems) > 0 then
    raise exception 'The guide % has problems: %', guide_key, content_problems
      using errcode = 'check_violation';
  end if;
end;
$$;

/*
 * pg_temp.schedule_guide_text: gives a live guide a new text from a given day. Until then the old
 * text shows. The places staff picked for the guide ("picks") stay as they are on the live version.
 * Inputs: the guide's address, the language, the first day of the new text and the content.
 * Does nothing when the guide is not live, when staff wrote or changed any version of it, or when
 * the new text is there already.
 * On a database built after that day (a fresh local or CI one), the earlier text starts on the day
 * the database is built, so the new text starts then too and is the one that shows.
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create or replace function pg_temp.schedule_guide_text(guide_key text, guide_language text,
  first_day date, guide_content jsonb)
returns void
language plpgsql
as $$
declare
  live_version public.cms_versions;
  new_version public.cms_versions;
  content_problems text[];
begin
  -- Step 1: the version readers see today.
  select live.* into live_version
  from public.cms_live_versions('guide') as live
  where live.entry_key = guide_key and live.language_code = guide_language;
  if not found then
    return;
  end if;
  -- Step 2: stop when staff worked on this guide, or when the new text is there already.
  if exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = 'guide' and versions.entry_key = guide_key
      and versions.language_code = guide_language
      and (versions.user_id is not null
           or versions.content -> 'steps' = guide_content -> 'steps')
  ) then
    return;
  end if;
  -- Step 3: publish the new text from the given day, with the live version's picks.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values ('guide', guide_key, live_version.market_code, guide_language,
    guide_content || jsonb_build_object('picks',
      coalesce(live_version.content -> 'picks', '[]'::jsonb)),
    'published', greatest(first_day, live_version.show_from), clock_timestamp())
  returning * into new_version;
  -- Step 4: the same checks as the Publish button; a problem undoes the whole migration.
  content_problems := public.cms_content_problems(new_version);
  if cardinality(content_problems) > 0 then
    raise exception 'The guide % has problems: %', guide_key, content_problems
      using errcode = 'check_violation';
  end if;
end;
$$;

/* ---------- 3. Keeping a character consistent, from 25 December 2026 (S1-E11-60) ---------- */

select pg_temp.seed_guide_from('keeping-a-character-consistent', 'en', date '2026-12-25', $json${
  "title": "Keeping a character consistent",
  "summary": "Catch the details that drift, keep one page for each person and tell a slip from a real change.",
  "subtitle": "Dr Watson's wound moves from his shoulder to his leg. See how characters drift, how to catch it and when a change is the best scene in the book.",
  "area": "characters",
  "level": "going_further",
  "order": 4,
  "minutes": 9,
  "intro": "A reader believes in a character because that person stays the same when the writer isn't looking. The eyes keep their color. The little sister stays little. Someone who hates the sea doesn't stroll into it because the plot needs them wet.\n\nCharacters drift because a story takes weeks to write and an afternoon to read. You forgot chapter two a month ago. Your reader finished it an hour ago.\n\nThis guide shows a famous slip, then four slips in one short scene. One of the four turns out to be the best thing in the story.",
  "steps": [
    {
      "heading": "Watch it happen: Dr Watson's bullet",
      "body": "Dr Watson tells the Sherlock Holmes stories. He is a former army doctor, and he was shot in Afghanistan. Here is what his writer, Arthur Conan Doyle, tells us about that, in the order the stories came out.\n\n- **\"There I was struck on the shoulder by a Jezail bullet, which shattered the bone and grazed the subclavian artery.\"** ([*A Study in Scarlet*](/s/a-study-in-scarlet-183b4p), 1887.) One bullet, one place and a doctor's word for the artery. It is so exact that we believe it.\n- **\"... but sat nursing my wounded leg. I had a Jezail bullet through it some time before ...\"** (*The Sign of the Four*, 1890.) The same kind of bullet, now in a leg. A reader who remembers the shoulder stops reading the story and starts checking the writer.\n- **\"... it ached wearily at every change of the weather.\"** (The same sentence.) This is the good part. The wound does something. Readers remember a detail that has an effect, so you have to remember it too.\n- **\"Or should you rather that I sent James off to bed?\"** (*The Man with the Twisted Lip*, 1891.) Watson's wife is talking about Watson. His name is John.\n\nReaders forgave Doyle, because the thing that matters never moved: how his people behave. So a character is made of two kinds of thing.\n\n- **Facts:** eyes, age, name, family, scars. A reader checks them. They must match.\n- **Behavior:** what this person always does, never does and can't say. A reader feels it. It may change only when something changes it."
    },
    {
      "heading": "Find the slips",
      "body": "Ines is 16. Her brother Teo is 13. These two pieces come from the same story, eight chapters apart. Read both and count what has changed.\n\n**Chapter 2**\n\n> Ines sat on the harbor wall with her back to the water. She always did.\n>\n> She had Gran's gray eyes and three years on Teo, and she mentioned the three years a lot.\n>\n> \"Go on, then,\" said Teo. \"Jump in.\"\n>\n> \"Shut up.\"\n\n**Chapter 10, first draft**\n\n> Ines dived off the harbor wall. The salt stung her brown eyes. When she climbed out, her big brother Teo was holding a towel for her.\n>\n> \"Thank you, Teo,\" said Ines. \"I am extremely grateful.\"\n\nThere are four, and they are four different kinds.\n\n- **Gray eyes are now brown.** A fact. Fix it. Nobody's eyes change.\n- **Teo was younger and is now her big brother.** A family tie. Fix it. It also breaks every joke about the three years.\n- **\"Shut up\" is now \"I am extremely grateful\".** A voice. Fix it, unless she is being sarcastic. Then make sure we can hear that.\n- **She never faced the water and now she dives in.** A fear. Stop. This one might not be a mistake."
    },
    {
      "heading": "Ask if it is a slip or a change",
      "body": "Readers don't mind people changing. That is what most stories are for. They mind when it happens while nobody was looking. So ask one question: **did the reader see what caused it?**\n\nIf nothing happened between chapter 2 and chapter 10, the dive is a slip. If something happened, it may be the scene the whole story was walking toward. Then the first draft wasted it, because Ines goes in as if it were easy.\n\nHere is chapter 10 again. The facts match chapter 2. The fear is still there, so going in costs her something.\n\n> Ines stood on the harbor wall and turned around to face the water. Her teeth were going.\n>\n> \"You don't have to,\" said Teo.\n>\n> \"Shut up.\"\n>\n> She went in feet first, holding her nose like a little kid. She came up red-eyed and swearing. Teo was already there with the towel. He was thirteen and he looked about forty.\n\nThat is my version, and yours could go another way. She might stop on the edge and climb back down. Look at what each line does here.\n\n- **\"Turned around to face the water.\"** It answers \"with her back to the water\" from chapter 2. A reader who remembers gets a small shock.\n- **\"Shut up.\"** The same two words. In chapter 2 they meant \"never\". Here they mean \"I'm doing it\". Her voice stayed the same, so we can hear that she has changed.\n- **\"Holding her nose.\"** She is still scared. A fear that vanishes was never a fear.\n- **\"He was thirteen and he looked about forty.\"** The age is right, and it does a job. He has been frightened for her."
    },
    {
      "heading": "Keep one page for each person",
      "body": "People who check books for a living don't trust their memory. A copy editor at Random House keeps running notes while she reads, with dates, ages and what people look like. You can do the same with six lines. If three are enough for you, or a drawing with arrows, use that instead.\n\nWrite each thing down **after** it appears in the story, with the chapter number. The list holds only what a reader already knows, because that is all a reader can catch you on. Here is the page for Ines.\n\n- **What people see:** gray eyes, like Gran's (ch. 2)\n- **Who they belong to:** Teo, brother, three years younger. Gran (ch. 2)\n- **Always and never:** sits with her back to the sea (ch. 2)\n- **How they talk:** short. \"Shut up\" can mean anything (ch. 2, 10)\n- **What they know, and since when:** nothing secret yet\n- **What changed them:** went in the water with Teo watching (ch. 10)\n\nThe last two lines are the ones writers leave out. They also catch the slips that are hardest to see."
    },
    {
      "heading": "Put the page where the story is",
      "body": "A notebook works. What matters is that the page exists before chapter ten does.\n\nEvery story on {{productName}} also has a private plan called Story Atlas, so the page can sit with the story. Open Write, press the story's title, then press **Open the plan**. Open Characters and press **New character**. The six lines have a place there.\n\n- **What people see:** Appearance, Distinguishing marks\n- **Who they belong to:** Relationships. Add it once and it shows on both people's pages\n- **Always and never:** Values and code, Fear or wound\n- **How they talk:** Voice and mannerisms\n- **What they know:** Secrets\n- **What changed them:** Arc\n\nWhile you write a chapter, press the name of everyone in it under Characters present. Each character's page then lists the chapters they appear in, so you know which ones to reread. Keep the page open in a second tab while you write. Readers see none of it unless you turn it on."
    },
    {
      "heading": "Watch for four slips that are hard to see",
      "body": "**Someone knows a thing nobody told them.**\n\n> \"I'm sorry about your dad,\" said Priya.\n\nIf Priya wasn't there and nobody called her, the reader wonders who told her. Let her find out in front of us.\n\n> Priya looked at the hook by the door. \"Where's your dad's coat?\"\n\n**An injury gets better overnight.** In chapter 5 he hears his wrist crack. In chapter 6 he pulls himself up over a wall. Keep the wall and make the wrist cost him something.\n\n> He went over the wall with one hand. It took three tries, and the third one made a noise that a dog heard.\n\n**The ages stop adding up.** A girl is nine in chapter 1. Two summers later she is still nine. Write down the year a person was born instead of their age, and put a season on each chapter. Then you can always work it out.\n\n**The person is too much the same.**\n\n> Ines, who hated the sea, looked at the sea with hatred.\n\nHere the writer is reading the page aloud. Say a trait once, then let it cause things.\n\n> Ines took the long way to school. It was twelve minutes longer and there were no boats on it."
    },
    {
      "heading": "Fix a story you have already started",
      "body": "Reading from the first page to the last hides slips, because the story carries you along. Read by person instead.\n\n1. Pick the character who appears most.\n2. Search for their name and read only the parts they are in, in order.\n3. Fill in the six lines as you go, with chapter numbers.\n4. When two lines disagree, mark it **slip** or **change**.\n5. Fix a slip in the later chapter, unless the later version is better. Then change the earlier one.\n6. For each change, find the moment that caused it. If there isn't one, you have just found a scene to write.\n\nThe last point is why this is worth an evening. You came to check eye colors and you leave with a missing chapter."
    },
    {
      "heading": "Check your own character",
      "body": "Each \"no\" shows you what to work on.\n\n- Do the eyes, hair, scars and name match in every chapter?\n- Do the ages work if you count the seasons?\n- For everything this person knows, can you point to where they learned it?\n- Does an injury or a bad day still matter in the next chapter?\n- With the name covered, can you tell who is talking?\n- For every change, did the reader see the cause?\n\nThen ask a reader. Post the first two chapters and put one question under the second: \"What do you know about her so far?\" If the answers match your page, the character is holding. If two readers disagree, you have found the line to fix."
    },
    {
      "heading": "Compare your ferry scene with this one",
      "body": "Do the exercise below first, then come back. This is one possible answer.\n\n> The seats by the window were empty. Ines took one on the aisle.\n>\n> \"It's forty minutes,\" said Teo.\n>\n> \"I can count.\"\n>\n> He put his bag on the window seat so that nobody else would sit there. Past the harbor wall the floor tilted, and Ines took hold of his sleeve, the way he used to hold hers on the school bus.\n>\n> \"Forty minutes,\" she said.\n>\n> \"Thirty-six.\"\n\nOne swim hasn't cured her, so she sits away from the water. She is still short with him. What changed is who holds whose sleeve. She used to look after him because she is older. Since the harbor, it goes both ways. The scene never says so."
    }
  ],
  "example": {
    "title": "The Adventures of Sherlock Holmes",
    "author": "Arthur Conan Doyle",
    "text": "\"You see, but you do not observe. The distinction is clear.\" Holmes says this to Watson in the first story of the book. He is sharp, a little rude and very sure of himself, and he sounds like that in story after story. Cover his name and you still know who is talking. That is why readers can forgive a bullet that moves.",
    "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
  },
  "tryIt": {
    "title": "The ferry",
    "text": "It is chapter 11. Ines and Teo have to take a ferry. It takes forty minutes and there is no other way across. Use the six lines about Ines from step 4. Write no more than ten lines. Keep one fact, one habit and her voice. Show that chapter 10 changed something, but nobody may say what. When you finish, compare it with the version in step 9.",
    "minutes": 20
  },
  "related": [
    "making-characters-people-care-about",
    "writing-dialogue",
    "goals-conflict-and-stakes"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-23",
  "search": {
    "title": "How to keep a character consistent: find the slips and fix them",
    "description": "Dr Watson's wound moves from his shoulder to his leg. See how characters drift, how to catch it and when a change is the best scene in the book.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 4. Writing dialogue, new text from 1 January 2027 (S1-E11-64) ---------- */

select pg_temp.schedule_guide_text('writing-dialogue', 'en', date '2027-01-01', $json${
  "title": "How to write dialogue",
  "summary": "See a famous conversation taken apart line by line, then fix a flat scene in three passes.",
  "subtitle": "People rarely say what they mean. See how Jane Austen uses that, fix a flat scene in three passes and get the punctuation right.",
  "area": "scenes-and-structure",
  "level": "first_steps",
  "order": 1,
  "minutes": 11,
  "intro": "To write good dialogue, put two people together who want different things, and let neither of them say so plainly. Each line is an attempt to get something. The other person helps, refuses, dodges or changes the subject. By the last line, something between them has moved.\n\nThat is why copying real speech doesn't work. Real speech is full of \"hi, how are you\", because nobody in it needs anything yet. In a story, somebody always does.\n\nThis guide shows how that works in a famous scene, then uses the same method to fix a weak one. Austen had her way of doing it. Borrow what you like from it, and after a few scenes you will have your own.",
  "steps": [
    {
      "heading": "Watch it work: a wife, a husband and a rich neighbor",
      "body": "This is the first conversation in [*Pride and Prejudice*](/s/pride-and-prejudice-6jefuv) by Jane Austen. A rich young man called Bingley has rented the big house nearby. Mrs. Bennet has five daughters to marry off, so she wants her husband to go and introduce himself. She doesn't say that.\n\n- **\"My dear Mr. Bennet,\" said his lady to him one day, \"have you heard that Netherfield Park is let at last?\"** \"Let\" means rented. She already knows the answer. The question is bait: she wants him to ask for more.\n- **Mr. Bennet replied that he had not.** He doesn't bite. Austen doesn't even give him quotation marks, so the reply feels as flat as he means it to.\n- **\"But it is,\" returned she; \"for Mrs. Long has just been here, and she told me all about it.\"** Second try. \"All about it\" invites him to ask what \"it\" is.\n- **Mr. Bennet made no answer.** Silence counts as a line. This one is a refusal.\n- **\"Do not you want to know who has taken it?\" cried his wife, impatiently.** He has pushed her into asking directly. She has lost a little ground.\n- **\"*You* want to tell me, and I have no objection to hearing it.\"** He says out loud what she has been hiding, and he enjoys it. That is the joke, and it also shows you the marriage.\n\nIt takes her a whole page to reach what she wanted from the start: \"therefore you must visit him as soon as he comes.\" He answers, \"I see no occasion for that.\""
    },
    {
      "heading": "See what the scene did",
      "body": "Dialogue has three jobs in a story, and this scene does them at the same time.\n\n- **It shows what each person wants.** You know, although neither of them explains it.\n- **It shows who these two are to each other.** Nobody describes the marriage. You worked it out from who asks, who dodges and who goes quiet.\n- **It moves something.** At the start she is hinting. By the end she has asked him outright, and he has said no.\n\nIf a conversation in your story does none of the three, a reader can skip it. If it does one, look for a second.\n\nNow the best part. At the start of the next chapter, Austen tells us that Mr. Bennet \"had always intended to visit him\". He was going to say yes the whole time. He kept the argument going because he was having fun. Read his lines again and every one of them changes."
    },
    {
      "heading": "Answer four questions before you write",
      "body": "Most flat dialogue is flat because the writer started typing before knowing what the people wanted. Two minutes of notes will usually fix that. If you would rather write first and find out later, do that, and use the questions when the scene goes flat.\n\n1. What does the first person want from the other one?\n2. Why won't they say it straight?\n3. What does the second person want instead?\n4. What is different by the last line?\n\nFor Austen's scene, the notes look like this.\n\n1. Mrs. Bennet wants her husband to visit Bingley.\n2. She knows he will make fun of her.\n3. Mr. Bennet wants to be amused.\n4. She has had to ask him outright, and he has said no.\n\nThe second question matters most. The reason a person can't say something is usually more interesting than the thing itself.\n\nLook at the third one too. People in a conversation rarely answer the question they were asked. They answer the thing they are worried about.\n\nKeep the notes next to the chapter. On {{productName}} they fit under **Plan for this chapter**, which only you can see."
    },
    {
      "heading": "Fix a weak scene, pass 1: cut what they both know",
      "body": "Maya has found out that Dan has applied to a university far away and hasn't told her. They have been friends since they were six. Here is a first draft. Most of us have written something like it.\n\n> \"Hi, Dan,\" said Maya.\n>\n> \"Hi, Maya. How are you?\" asked Dan.\n>\n> \"I'm fine. As you know, we have been best friends since we were six, and we always said we would go to university together.\"\n>\n> \"Yes, we did say that,\" Dan agreed.\n>\n> \"But I have found out that you applied to Glasgow without telling me, and I am really hurt!\" Maya exclaimed angrily.\n>\n> \"I'm sorry,\" said Dan guiltily. \"I was scared you would be upset.\"\n\nEverything is clear, and there is nothing left for a reader to do. We are told the history, the news, both feelings and the reason. Then he apologizes and it is over.\n\nStart with the history. Maya and Dan know how long they have been friends. That line is there for the reader, and readers notice. The greetings can go too, because nobody wants anything yet. Start at the first line that costs somebody something.\n\n> \"You applied to Glasgow without telling me. I'm really hurt!\" Maya exclaimed angrily.\n>\n> \"I'm sorry,\" said Dan guiltily. \"I was scared you would be upset.\"\n\nIt is shorter. It still hands over every feeling with a label on it."
    },
    {
      "heading": "Pass 2: hide the thing that hurts",
      "body": "Go back to the four questions. Maya wants Dan to admit it. She won't accuse him, because then he could say sorry and she would have to forgive him. Dan wants to get through the afternoon without this conversation.\n\nSo Maya comes at it sideways, with a question about something small.\n\n> \"How many trains is it to Glasgow?\" said Maya.\n>\n> \"What?\"\n>\n> \"From here. I looked. It's three.\"\n>\n> \"Two,\" said Dan. \"If you get the early one.\"\n\nDan has just given himself away. He knows about the early train, so he has already planned the journey. He never admits anything. He corrects her, and that is the confession.\n\nTo do this in your own scene, write down the sentence your character can't say. Then ban it. Let them talk about the nearest small, practical thing: the train, the dishes, who has the charger. The real subject will show through."
    },
    {
      "heading": "Pass 3: put them somewhere and give them something to hold",
      "body": "So far they are two voices in a white room. A place and an object give them something to do while they avoid each other. Pick an object that can carry some of the feeling.\n\n> Dan came back with two teas and put one in front of her.\n>\n> \"How many trains is it to Glasgow?\" said Maya.\n>\n> \"What?\"\n>\n> \"From here. I looked. It's three.\"\n>\n> \"Two,\" he said. \"If you get the early one.\"\n>\n> She took the lid off her tea and put it back on.\n>\n> \"I was going to tell you.\"\n>\n> \"When?\"\n>\n> He pushed the sugar across the table. She hadn't taken sugar since she was thirteen.\n\nNobody says hurt, guilty, sorry or friend. You know about every one of them anyway. The sugar does two jobs: he is trying to be kind, and he hasn't noticed that she has changed as well.\n\nThe lid is a pause you can see. When you want a silence, give someone's hands a job instead of writing \"there was a long silence\". One action is enough. If somebody sips, sighs and looks out of the window between every line, the reader starts watching the hands and stops listening."
    },
    {
      "heading": "Make each person sound like themselves",
      "body": "Cover the names in one of your scenes. If you can't tell who is talking, the voices are too alike.\n\nAccents and catchphrases are the quick fix, and they wear out fast. Ask how each person behaves when a question makes them uncomfortable. Here are three answers to \"Are you coming tonight?\"\n\n- **Someone nervous:** \"Is it a lot of people? Only I've got a thing early. Not early early.\"\n- **Someone proud:** \"I was going to be in town anyway.\"\n- **Someone who has decided:** \"No.\"\n\nNone of them needed a tag to tell you how they feel.\n\nTo test a voice, copy one character's lines from the whole story onto a page, without anyone else's. Read them aloud from top to bottom. You will hear the line that belongs to somebody else, because you will trip over it.\n\nWhen you find what a person does, write it down so that they still do it in chapter ten. In Story Atlas it fits under **Voice and mannerisms** on the character's page."
    },
    {
      "heading": "Watch for three mistakes",
      "body": "**They tell each other things they both know.**\n\n> \"As you know, Mom, Dad left us two years ago.\"\n\nGive the fact to somebody who will argue about it. People do repeat things they both know when they are fighting over them.\n\n> \"Two years, Mom. You can take his coat off the hook.\"\n\nThe reader gets the same information, plus a coat that has hung there for two years.\n\n**The tags do the acting.**\n\n> \"I'm not going,\" she snapped furiously.\n\nIf the line is strong, the reader hears the snap. If it isn't, \"furiously\" won't save it. Use \"said\", because readers hardly see it, or drop the tag and use an action.\n\n> \"I'm not going.\" She sat down on the suitcase.\n\n**Nobody ever says anything straight.** Once you learn to hide things, it is tempting to hide everything, and then the reader gets lost. A plain line hits hardest after a long silence. The box below shows one that Austen saves for the middle of her book. Keep yours for the moment when a person can't hold it in any more."
    },
    {
      "heading": "How to format and punctuate dialogue",
      "body": "- **A tag follows the speech.** Use a comma inside the quotation marks and a small letter after them: \"I'm fine,\" she said.\n- **An action follows the speech.** Use a period, because the action is a new sentence: \"I'm fine.\" She shut the door.\n- **The speech is a question.** Keep the question mark and still use a small letter: \"Are you fine?\" she said.\n- **The tag sits in the middle of a sentence.** Use two commas: \"I'm fine,\" she said, \"but I'm not coming.\"\n- **The tag sits between two sentences.** Use a period after the tag: \"I'm fine,\" she said. \"Go without me.\"\n- **Somebody interrupts.** End with a dash: \"I only wanted to—\"\n- **Somebody trails off.** End with three dots: \"I only wanted to...\"\n- **Somebody else speaks.** Start a new paragraph, even if the line is one word long.\n\nThe mistake editors see most is a comma before an action: \"I'm fine,\" she shut the door. Nobody can shut a door as a way of speaking. If you can't replace the word with \"said\", use a period.\n\nAmerican books mostly use double quotation marks, and many British ones use single. Other languages have their own marks. Pick one style and keep it for the whole story."
    },
    {
      "heading": "Check your scene, then compare it with this one",
      "body": "Do the exercise below first. Then read your scene aloud. Each \"no\" shows you which line to work on.\n\n- Can you say what each person wants, in one short sentence each?\n- Does at least one of them avoid saying it?\n- Is every fact news to somebody, or something they are fighting about?\n- With the names covered, can you tell who is talking?\n- Do you know where they are and what is in their hands?\n- Is something different by the last line?\n- Have you cut every opening line that the scene can live without?\n\nHere is one possible answer to the exercise.\n\n> \"You could have mailed it.\"\n>\n> \"It would have gotten lost.\"\n>\n> \"I had a new one made anyway. It sticks.\"\n>\n> \"You have to lift the door. Lift it and then turn.\"\n>\n> \"I know how my own door works.\"\n>\n> \"Right.\" He held the key out. She didn't take it.\n>\n> \"Is that what you were doing? The whole time? Lifting it?\"\n>\n> \"Since about March.\"\n\nHe wants to be useful one last time. She wants him gone quickly. What changes is that she finds out he had been quietly dealing with something broken, and she never knew. The scene doesn't say who they were to each other. Most readers will guess.\n\nNow post yours and ask one question under it: \"What do you think the key was for?\" If readers can answer, the hidden part is coming through. If they can't, give them one more clue and ask again."
    }
  ],
  "example": {
    "title": "Pride and Prejudice",
    "author": "Jane Austen",
    "text": "\"In vain have I struggled. It will not do. My feelings will not be repressed. You must allow me to tell you how ardently I admire and love you.\" Darcy says this to Elizabeth in chapter 34. Until then he has been stiff and rude, so nobody in the book expects it, and she least of all. The line is completely plain. It works because he has held it back for half the book.",
    "link": "/s/pride-and-prejudice-6jefuv"
  },
  "tryIt": {
    "title": "The key",
    "text": "Somebody has come to give back a key. The other person opens the door. Decide whose key it was and why it is coming back, but don't put the reason in the scene. Answer the four questions from step 3, one line each. Then write no more than 12 lines of speech. Nobody may name a feeling. Stop when something has changed, even if it is small. When you finish, compare it with the version in step 10.",
    "minutes": 20
  },
  "related": [
    "show-and-tell",
    "making-characters-people-care-about",
    "keeping-a-character-consistent"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2028-01-01",
  "search": {
    "title": "How to write dialogue: examples, punctuation, an exercise",
    "description": "How to write dialogue that sounds real: a Jane Austen scene explained line by line, a flat scene fixed in three passes, punctuation rules and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 5. How to start a story, new text from 8 January 2027 (S1-E11-65) ---------- */

select pg_temp.schedule_guide_text('how-to-start-a-story', 'en', date '2027-01-08', $json${
  "title": "How to start a story",
  "summary": "Take a famous opening apart, then watch a weak one get fixed step by step.",
  "subtitle": "Find the right moment to begin, take the opening of Jane Eyre apart and fix a weak first page step by step.",
  "area": "start",
  "level": "first_steps",
  "order": 1,
  "minutes": 13,
  "intro": "Start a story just before somebody has to make a choice. Something is different today, a person wants something, and in a minute they will have to act. Everything that happened earlier can wait until the reader is curious enough to ask.\n\nStarting feels hard because most of us try to explain the whole world before anything is allowed to happen in it. You don't have to. Readers are happy to be a little lost, as long as they are with somebody.\n\nThere are as many ways to begin as there are stories, and you will see a few that disagree with each other. Try them on one page of your own and keep the one that makes you want to write the next page.",
  "steps": [
    {
      "heading": "Take a famous opening apart: Jane Eyre",
      "body": "Most advice says never to start with the weather. Charlotte Brontë starts [*Jane Eyre*](/s/jane-eyre-dyogyg) with rain. Jane is ten and lives with an aunt who doesn't want her. Watch what the rain is for.\n\n- **\"There was no possibility of taking a walk that day.\"** The weather shuts a door. Nobody can go out, so everybody is stuck in one house together.\n- **\"I was glad of it: I never liked long walks, especially on chilly afternoons.\"** Now there is a person in the rain, and she has an opinion. You are listening to somebody.\n- **\"Me, she had dispensed from joining the group.\"** The aunt sits by the fire with her own three children. Jane is told to stay away. The first word of the sentence is \"me\", and she is outside it.\n- **\"What does Bessie say I have done?\"** Her first spoken line. She asks for the reason, and that is exactly what a child in this house mustn't do.\n- **\"I feared nothing but interruption, and that came too soon. The breakfast-room door opened.\"** Jane has hidden behind a curtain with a book. She has the one thing she wanted, for about a page.\n\nHer cousin comes in, he hits her, and for the first time she hits back. That gets her sent away, and the rest of the book follows from it.\n\nSo the story starts on an ordinary wet afternoon, a few minutes before the day stops being ordinary. The rain isn't decoration. It locks the room."
    },
    {
      "heading": "Find the moment just before a choice",
      "body": "Before you look for a good first sentence, look for the right minute. Start by saying who the story is about and what happens, in one or two sentences. When you start a new story on {{productName}}, the box for the blurb asks the same thing: who is it about, and what happens? It is worth answering before chapter one, because it shows you quickly whether you have a story yet or only a place and a mood.\n\n> Ada, 15, repairs watches in her mother's shop. One Saturday a boy brings in the watch her grandfather was buried with.\n\nThen write down what happens as a plain list, in order, and include what happened before page one.\n\n1. Her grandfather teaches her to repair watches.\n2. He dies in March and is buried with his own watch on.\n3. Ada starts working on Saturdays in her mother's repair shop.\n4. A boy brings in a watch to be fixed. It is her grandfather's.\n5. She has to decide what to say to him.\n6. She finds out how he got it.\n\nNow ask three questions about each line.\n\n- Is something different from yesterday?\n- Does somebody have to do something about it?\n- Would the story still make sense if it began here?\n\nLine 2 is sad and important, and nothing in it asks Ada to act. Line 6 is too late, because we would miss the shock. Line 4 answers yes three times, and line 5 is waiting right behind it.\n\nYou can keep the list on paper, or as events on the timeline in your Story Atlas, the private plan that comes with every story on {{productName}}. Open Storyline, then Timeline, and give each event a number, such as 1 to 6 for the list above. The numbers keep the order, so you can start the book at line 4 and still see lines 1 to 3 before it.\n\nIf two lines both work, write a few sentences of each. You will feel which one wants to keep going."
    },
    {
      "heading": "Draw who is tied to whom",
      "body": "An opening gets its pressure from people, so look at them before you write it. Take a page, write the names and draw a line between any two who mean something to each other. Then write on the line what it is.\n\n- Her grandfather **taught** Ada.\n- Ada's mother **is the daughter of** the grandfather.\n- Ada **is hiding the watch from** her mother (soon).\n- The boy and the grandfather: **no line**.\n\nLook at the last one. The boy has the watch, so there must be a line, and nobody in the shop knows what it is. That gap is the story. If your own map has a gap like that, try opening as close to it as you can.\n\nIn the Story Atlas, this drawing is the relationship map. Add your characters, start with Ada and her grandfather, then choose \"Add a relationship\" and pick a kind, such as parent, friend or enemy. If none of them fits, pick \"Custom\" and write your own words, like \"owes a debt to\". Anybody without a line is listed under the map as not on it yet, and that is where the boy with the watch would be. Family, love and conflict have different lines, so you also notice if everybody in your story gets along a little too well.\n\nThen open each person's page and, under \"Inside\", fill in two boxes: \"What they want\" and \"Secrets\". Ada wants to go home. The boy wants the watch fixed today, and he won't say why today. You have two people who can't both get their way, and you haven't written a sentence yet.\n\nSome writers never plan any of this. They write the scene first and meet the people in it. If that's you, draw the map afterward and see what you made."
    },
    {
      "heading": "Openings to avoid, and why",
      "body": "Your first idea for an opening is often the one everybody has. Write several quickly, two lines each, and cross out the ones that don't earn their place. Here are seven for Ada, with the reason six of them went.\n\n- **She wakes up and gets dressed.** Nothing has happened yet, and it could be any girl in any story.\n- **A description of the street and the shop.** Nobody is there to care about it.\n- **A dream about her grandfather.** The reader starts to worry, then finds out it wasn't real and trusts you a little less.\n- **How the family came to own the shop.** Interesting later, when we want to know. We don't know these people yet.\n- **\"Give it back!\" with no names.** Loud, but we can't tell who is shouting or whose side to be on.\n- **The funeral.** A strong scene. It belongs further in, when we know what the watch means.\n- **The boy puts the watch on the counter.** Kept. She has to do something in the next ten seconds.\n\nAny of the first six can work in the right hands. *Jane Eyre* has just shown you one starting with rain. What makes the difference is whether something in the opening presses on somebody.\n\nDon't throw the others away. The funeral and the family history will be useful by chapter three. Put a line about each one under Ideas in your plan, and they will be there when you need them."
    },
    {
      "heading": "Fix a weak opening: cut the warm-up, then add a want",
      "body": "Here is a first draft. It isn't bad. It is a writer getting ready to write.\n\n> Ada woke up at seven. It was a cold gray Saturday. She looked in the mirror at her long brown hair. She was fifteen and she lived above a repair shop with her mother. Her grandfather, who had taught her everything about watches, had died in March and been buried with his favorite watch, and she missed him very much.\n>\n> She had breakfast and went down to the shop. It was a normal day until a boy came in.\n\nThe last sentence gives it away. When you read \"it was a normal day until\", the story starts after \"until\". So cut to the boy.\n\n> A boy came in and put a watch on the counter. It was her grandfather's watch. Ada was shocked, because he had been buried with it in March.\n\nSomething is happening by the second sentence. The lines you cut weren't wasted, because you had to write them to know her.\n\nOne thing is missing. Readers will follow a person who wants something, even before they know who that person is. It can be small. On her page in the plan, Ada wants to go home. So put that in.\n\n> It was four minutes to one, and Ada had already turned the sign around when the boy put a watch on the counter.\n>\n> \"It's stopped,\" he said.\n>\n> \"We're closed.\"\n>\n> \"The door says one.\"\n\nWe don't have her age, her hair or her grandfather. We do know that she bends the rules a bit and that this boy is stubborn. It also sets a trap: she is trying to get rid of the one person she will soon want to stop from leaving."
    },
    {
      "heading": "Fix it again: let the strange thing in slowly",
      "body": "The first draft had one surprising fact and gave it away with a label on it: \"shocked\". If you say it at once, it is over at once. Let your character get there a step at a time, and let the reader arrive with her.\n\n> She picked it up so that he would go away. It was heavy, and somebody had taken care of it. There was a scratch next to the six.\n>\n> Ada knew that scratch. She had made it when she was nine, with a screwdriver she wasn't supposed to have.\n>\n> \"Where did you get this?\"\n>\n> \"Can you fix it or not?\"\n>\n> The last time she saw that watch, it was on her grandfather's wrist, and the man from the funeral home was asking her mother if he could close the lid.\n\nLook at the order: heavy, looked after, a scratch, *her* scratch, the wrist, the lid. Each step makes the next one worse. The word \"shocked\" has gone, and nobody will miss it.\n\nAll the facts from the first draft that matter are here. We know there was a grandfather, that he let her near his tools and that he is dead. We got them while something was happening, so they never felt like information.\n\nAnother writer would open with the lid and work backward. That is a different story, and it could be a good one."
    },
    {
      "heading": "Write the first line last",
      "body": "The first line feels hard because you are asking it to introduce a story you haven't met yet. So put any line there and move on. When the draft is finished, you will know what the story is about, and you can come back and choose.\n\nThen write five and listen to them. Here are three for Ada.\n\n- **\"It was four minutes to one, and Ada had already turned the sign around.\"** Quiet. It promises a story about people.\n- **\"The watch had stopped at ten past two, which was strange, because it had been underground since March.\"** It promises a mystery, and maybe a ghost.\n- **\"My grandfather was buried with three things, and one of them is on my counter.\"** Now Ada is telling it herself, and she sounds angry.\n\nNone of them is the correct one. Each opens a different book, so pick the one you want to write. A first line is a promise, and the only bad one is a promise the story doesn't keep. If the first page is a ghost story and the rest is about homework, the reader feels cheated, however good the homework is."
    },
    {
      "heading": "Three more ways to start a story",
      "body": "Good openings don't look alike. Here are three from books that people still read.\n\n- **A fact that can't be right.** \"Marley was dead: to begin with.\" That is [*A Christmas Carol*](/s/a-christmas-carol-classic) by Charles Dickens. \"To begin with\" is the clever part. What could come after dead?\n- **A person nobody likes.** \"When Mary Lennox was sent to Misselthwaite Manor to live with her uncle everybody said she was the most disagreeable-looking child ever seen. It was true, too.\" That is [*The Secret Garden*](/s/the-secret-garden-ajflvk) by Frances Hodgson Burnett. A child is sent away, and the writer refuses to be polite about her.\n- **A door closing.** \"There was no possibility of taking a walk that day.\" You know this one now.\n\nOne is a joke about death, one is gossip and one is a wet afternoon. What they share is that each leaves you with something you want to know.\n\nTake a book you love, copy its first paragraph by hand and write next to each sentence what it makes you wonder. Ten minutes of that teaches more than a list of rules, and you choose the teacher."
    },
    {
      "heading": "Check your opening",
      "body": "Do the exercise below first. Then read your page aloud and see which of these you can answer.\n\n- What is different about today?\n- What does somebody want in the first few lines, even if it is small?\n- What is in the way?\n- Which sentence would make a stranger read the next one? Mark it. If it is the fourth, try starting there.\n- Is there a fact the reader could find out later?\n- Does the rest of the story keep the promise of the first page?\n\nA \"no\" isn't a mistake. If you know why you did it, leave it in.\n\nOn {{productName}}, nobody sees your story until you publish a chapter, so a bad opening can stay as long as you need it. If you cut something and want it back, History in the editor keeps earlier versions for 90 days. A line you already know you love is safer under Ideas. When you are ready to let somebody in, post the first page in the [First chapters forum](/forums/first-chapters) and ask one question under it: \"What do you think happens next?\" If people guess, they are curious. If nobody has a guess, the story may start a little further down."
    },
    {
      "heading": "Compare your coat with this one",
      "body": "This is one possible answer to the exercise. Yours will be different, and that is the point of it.\n\nThe openings that went were Sam at the party (nothing has gone wrong yet) and Sam at home emptying the pockets (safe, and he has all night). This one stayed, because he has about two minutes.\n\n> The coat was the right color and the wrong weight.\n>\n> Sam noticed on the bus, when he put his hands in the pockets to warm them. In the left one there were keys, and they weren't his. In the right one there was a photograph, folded twice.\n>\n> He unfolded it under the light by the door.\n>\n> It was a picture of his house. Somebody had taken it from across the street, in summer, and drawn a small circle around his bedroom window.\n>\n> \"Next stop?\" said the driver.\n>\n> Sam looked at the bell. He looked at the four other people on the bus.\n>\n> \"No,\" he said. \"Keep going.\"\n\nThe first sentence is almost nothing, a coat that feels wrong. Then one thing at a time: keys, a photograph, his house, the circle. It ends on a choice. We don't know who the coat belongs to. On the map, Sam and that person have no line between them yet."
    }
  ],
  "example": {
    "title": "Jane Eyre",
    "author": "Charlotte Brontë",
    "text": "\"I was glad of it: I never liked long walks, especially on chilly afternoons.\" This is the start of the second paragraph. The first one was only about weather. With \"I was glad\", a person steps into it, and she doesn't feel what you expected. If your own opening has a view or a storm in it, try adding one line that says how somebody feels about it, and make it a surprise.",
    "link": "/s/jane-eyre-dyogyg"
  },
  "tryIt": {
    "title": "The wrong coat",
    "text": "Somebody comes home from a party in a coat that isn't theirs. There is something in the pocket. Write three openings, two or three lines each, and start each one at a different minute of the evening. Before you choose, draw the map: who owns the coat, and what are they to the person wearing it? Cross out two openings and write down why. Then keep going with the one that is left, up to about 150 words, and stop when the person has to decide something. When you finish, compare it with the version in step 10.",
    "minutes": 20
  },
  "related": [
    "finding-a-story-idea",
    "your-first-chapter",
    "goals-conflict-and-stakes"
  ],
  "author": "robert",
  "picks": [
    "guides_home"
  ],
  "reviewBy": "2028-01-08",
  "search": {
    "title": "How to start a story: examples and a weak opening fixed",
    "description": "How to start a story: where to begin, the opening of Jane Eyre explained line by line, a weak first page fixed step by step and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 6. Lines on public pages (S1-E11-63, S1-E11-87) ---------- */

/*
 * pg_temp.page_word_swaps: the exact words to change, by page, block and language. A temporary
 * table, gone when the migration's session ends. The block "search" is the page's text for search
 * engines. The words about data are the General Counsel's, checked against the Privacy notice,
 * sections 2, 3 and 5. A pair in double quotes swaps a whole value, a quote at the end only the
 * end of one.
 */
create temporary table page_word_swaps (
  page_slug text, block_id text, language_code text, old_words text, new_words text
);

insert into page_word_swaps values
  -- The two lines beside the page's title.
  ('teachers', 'teachers-hero', 'en', 'Pupils’ data stays in the EU. | Ireland, under a data agreement.',
    'Students’ data is stored in the EU. | In Ireland.'),
  ('teachers', 'teachers-hero', 'ro', 'Datele elevilor rămân în UE. | Irlanda, cu un acord de prelucrare a datelor.',
    'Datele elevilor sunt stocate în UE. | În Irlanda.'),
  ('teachers', 'teachers-hero', 'en', 'No real names stored. | Pupils’ data is never sold.',
    'We never ask for real names. | Students’ data is never sold.'),
  ('teachers', 'teachers-hero', 'ro', 'Nu păstrăm nume reale. | Datele elevilor nu se vând niciodată.',
    'Nu cerem niciodată nume reale. | Datele elevilor nu se vând niciodată.'),
  -- The box about data in the facts table. Its Romanian title stays.
  ('teachers', 'teachers-facts', 'en', '"Pupils’ data"', '"Students’ data"'),
  ('teachers', 'teachers-facts', 'en', 'We store no real names. An account holds a username, an email and a date of birth. Kept in the EU (Ireland), under a data agreement.',
    'We never ask for real names. An account holds a username, an email and a date of birth. Students’ data is stored in the EU, in Ireland.'),
  ('teachers', 'teachers-facts', 'ro', 'Nu păstrăm nume reale. Un cont are un nume de utilizator, un email și data nașterii. Datele stau în UE (Irlanda), cu un acord de prelucrare a datelor.',
    'Nu cerem niciodată nume reale. Un cont are un nume de utilizator, un email și data nașterii. Datele elevilor sunt stocate în UE, în Irlanda.'),
  -- The question and its answer.
  ('teachers', 'teachers-questions', 'en', '"Where is pupils’ data kept?"', '"Where is students’ data stored?"'),
  ('teachers', 'teachers-questions', 'en', 'Pupils’ data stays in the EU, on servers in Ireland, under a data processing agreement.',
    'Students’ data is stored in the EU, in Ireland.'),
  ('teachers', 'teachers-questions', 'ro', '"Unde sunt păstrate datele elevilor?"', '"Unde sunt stocate datele elevilor?"'),
  ('teachers', 'teachers-questions', 'ro', 'Datele elevilor rămân în UE, pe servere din Irlanda, cu un acord de prelucrare a datelor.',
    'Datele elevilor sunt stocate în UE, în Irlanda.'),
  -- The website is open already (S1-E11-87, to the end of this list).
  ('apps', 'apps-hero', 'en', 'For now we’re a website. Apps for phones, tablets and computers come after the web launch.',
    '{{productName}} is a website today. Apps for phones, tablets and computers come next.'),
  ('apps', 'apps-hero', 'ro', 'Deocamdată suntem un site. Aplicațiile pentru telefon, tabletă și calculator vin după lansarea site-ului.',
    'Astăzi, {{productName}} e un site. Urmează aplicațiile pentru telefon, tabletă și calculator.'),
  -- A visitor reads classics whole, but only the start of a member's chapter (get_chapter()).
  ('read', 'search', 'en', 'First chapters need no account.',
    'Classics need no account.'),
  ('read', 'search', 'ro', 'Primele capitole nu cer cont.',
    'Clasicii nu cer cont.'),
  -- Nobody can promise "safe", and we know a member's age, not a visitor's.
  ('read', 'read-questions', 'en', '"Is it safe for younger readers?"',
    '"How does {{productName}} protect younger readers?"'),
  ('read', 'read-questions', 'ro', '"E sigur pentru cititorii mai tineri?"',
    '"Cum îi protejează {{productName}} pe cititorii mai tineri?"'),
  ('read', 'read-questions', 'en', 'Yes. A story rated above a reader’s age never shows to that reader.',
    'A story rated above a member’s age stays hidden from that account.'),
  ('read', 'read-questions', 'ro', 'Da. O poveste clasificată peste vârsta cititorului nu i se arată niciodată.',
    'O poveste clasificată peste vârsta unui membru rămâne ascunsă pentru acel cont.'),
  ('about', 'about-goals', 'en', 'A free, safe place to read and write,',
    'A free place to read and write,'),
  ('about', 'about-goals', 'ro', 'Un loc gratuit și sigur pentru citit și scris,',
    'Un loc gratuit pentru citit și scris,'),
  -- Every classic names its source; the word-for-word check of every live classic is not done.
  ('read', 'read-classics', 'en', '{{classicsCount}} classics, each checked word for word against its source.',
    '{{classicsCount}} classics, with the source named on every one.'),
  ('read', 'read-classics', 'ro', '{{classicsCount}} clasici, fiecare verificat cuvânt cu cuvânt cu sursa.',
    '{{classicsCount}} de clasici, fiecare cu sursa indicată.'),
  -- The rule for 16 and 17 is in the Privacy notice and the Community guidelines.
  ('together', 'together-questions', 'en', 'Adults can never message under-16s."',
    'Adults can never message under-16s. At 16 and 17, messages from adults stay off until you turn them on."'),
  ('together', 'together-questions', 'ro', 'Adulții nu le pot scrie niciodată celor sub 16 ani."',
    'Adulții nu le pot scrie niciodată celor sub 16 ani. La 16 și 17 ani, mesajele de la adulți sunt oprite până le pornești tu."'),
  -- The old line could read as if data is sold without a license. The section shows four weeks.
  ('teachers', 'teachers-questions', 'en', 'pays for a class space licence. The licence keeps ads out of class and pupils’ data unsold.',
    'pays for a class space license. The license keeps ads out of class. Students’ data is never sold.'),
  ('teachers', 'teachers-questions', 'ro', 'Licența ține reclamele departe de clasă, iar datele elevilor nu se vând.',
    'Licența ține reclamele departe de clasă. Datele elevilor nu se vând niciodată.'),
  ('teachers', 'teachers-term', 'en', '"A term with {{productName}}"',
    '"The first four weeks"'),
  ('teachers', 'teachers-term', 'ro', '"Un semestru cu {{productName}}"',
    '"Primele patru săptămâni"'),
  -- The year was missing.
  ('plans', 'plans-hero', 'en', 'Join by 31 January: Pro',
    'Join by 31 January 2027: Pro'),
  ('plans', 'plans-hero', 'ro', 'până pe 31 ianuarie: Pro',
    'până pe 31 ianuarie 2027: Pro');

/*
 * pg_temp.page_new_words: one page's content with the words above swapped.
 * Inputs: the page's slug and a version's content. Returns: the content; the same when nothing
 *   matched, so words staff changed are never touched.
 * It swaps inside one block's text in one language, written out as JSON. That is safe because no
 * pair holds a line break or a backslash, and both sides of a pair have the same quotes.
 */
create or replace function pg_temp.page_new_words(wanted_slug text, page_content jsonb)
returns jsonb
language plpgsql
as $$
declare
  swap record;
  block_place integer;
  words_path text[];
begin
  for swap in select * from page_word_swaps where page_word_swaps.page_slug = wanted_slug loop
    -- Step 1: where the block sits in this version; staff may have moved or removed it.
    select blocks.place::integer - 1 into block_place
    from jsonb_array_elements(page_content -> 'blocks') with ordinality as blocks (block, place)
    where blocks.block ->> 'id' = swap.block_id;
    words_path := case when swap.block_id = 'search' then array['search', swap.language_code]
                       else array['blocks', block_place::text, swap.language_code] end;
    continue when page_content #> words_path is null;
    -- Step 2: swap the words, only where the block still has them.
    page_content := jsonb_set(page_content, words_path,
      replace((page_content #> words_path)::text, swap.old_words, swap.new_words)::jsonb);
  end loop;
  return page_content;
end;
$$;

/*
 * pg_temp.publish_page_words: gives one page its new words.
 * It publishes a new version from today when the live one changes, so the earlier version stays in
 * the page's history, and swaps the same words inside drafts and scheduled versions. Nothing
 * happens when the page doesn't exist or already has the new words.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create or replace function pg_temp.publish_page_words(wanted_slug text)
returns void
language plpgsql
as $$
declare
  page public.landing_pages;
  live_content jsonb;
  new_content jsonb;
  content_problems text[];
begin
  -- Step 1: the page and its live version.
  select * into page from public.landing_pages where landing_pages.slug = wanted_slug;
  if not found then
    return;
  end if;
  live_content := (public.landing_page_live_version(page.id)).content;
  -- Step 2: drafts and scheduled versions keep staff's work and get the same words.
  update public.landing_page_versions as versions
  set content = pg_temp.page_new_words(wanted_slug, versions.content)
  where versions.page_id = page.id
    and (versions.status = 'draft'
         or (versions.status = 'published' and versions.show_from > public.romania_today()))
    and versions.content <> pg_temp.page_new_words(wanted_slug, versions.content);
  -- Step 3: a new live version, only when its words changed and it passes Publish's checks.
  if live_content is null then
    return;
  end if;
  new_content := pg_temp.page_new_words(wanted_slug, live_content);
  if new_content = live_content then
    return;
  end if;
  content_problems := public.landing_page_problems(page.page_type, new_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The page % has problems: %', wanted_slug, content_problems
      using errcode = 'check_violation';
  end if;
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (page.id, new_content, 'published', public.romania_today(), clock_timestamp());
end;
$$;

select pg_temp.publish_page_words(pages.slug)
from (select distinct page_word_swaps.page_slug as slug from page_word_swaps) as pages;

/* ---------- 7. Another account after a ban, on the Help page (S1-E14-18) ---------- */

-- The live page in each language, with one sentence longer. Text that staff changed stays: only
-- the exact old sentence is swapped. The words are the General Counsel's (23 Dec 2026).
with help_swaps (language_code, old_words, new_words) as (
  values
    ('en', 'You may not open another one.', 'You may not open another one while the ban lasts.'),
    ('ro', 'Nu ai voie să deschizi alt cont.', 'Nu ai voie să deschizi alt cont cât timp durează interdicția.')
)
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{body}',
    to_jsonb(replace(live.content ->> 'body', help_swaps.old_words, help_swaps.new_words))),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('help_page') as live
join help_swaps on help_swaps.language_code = live.language_code
where live.entry_key = 'warnings-limits-and-appeals'
  and strpos(live.content ->> 'body', help_swaps.old_words) > 0;

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_page_words(text);
drop function pg_temp.page_new_words(text, jsonb);
drop table page_word_swaps;
drop function pg_temp.schedule_guide_text(text, text, date, jsonb);
drop function pg_temp.seed_guide_from(text, text, date, jsonb);
