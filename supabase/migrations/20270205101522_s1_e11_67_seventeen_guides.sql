/*
 * Migration: new texts for seventeen writing guides, one each Friday from 15 January to 14 May 2027
 * (S1-E11-67, S1-E11-68 and S1-E11-70 to S1-E11-84; the weekly guides, Robert, 28 Nov 2026 and
 * 23 Dec 2026: "very basic, they don't say anything").
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: each guide keeps its address and its place on the home page, and gets a longer text
 * with a passage taken apart, an exercise and a sample answer. The list of guides and days:
 *   S1-E11-67  2027-01-15  writing-your-first-poem
 *   S1-E11-68  2027-01-22  making-characters-people-care-about
 *   S1-E11-70  2027-02-05  your-first-chapter
 *   S1-E11-71  2027-02-12  story-structure-in-three-parts
 *   S1-E11-72  2027-02-19  beating-writers-block
 *   S1-E11-73  2027-02-26  finding-a-story-idea
 *   S1-E11-74  2027-03-05  endings-that-land
 *   S1-E11-75  2027-03-12  writing-in-chapters
 *   S1-E11-76  2027-03-19  hooks-at-the-end-of-a-chapter
 *   S1-E11-77  2027-03-26  point-of-view
 *   S1-E11-78  2027-04-02  writing-villains
 *   S1-E11-79  2027-04-09  goals-conflict-and-stakes
 *   S1-E11-80  2027-04-16  planning-without-a-plan
 *   S1-E11-81  2027-04-23  editing-your-own-draft
 *   S1-E11-82  2027-04-30  giving-and-getting-feedback
 *   S1-E11-83  2027-05-07  keeping-a-writing-habit
 *   S1-E11-84  2027-05-14  keeping-the-work-yours
 * "Show and tell" (S1-E11-69) is not here: it goes with two forwards, which can't wait for a day.
 * How a later day works: each version is published now with its own "show from" day. Every reader
 * of guides (published_guides(), sitemap_guide_entries(), website_content()) goes through
 * cms_live_versions(), which leaves a version out until that day begins in Romania.
 * The texts are English only. The other languages keep the text they have.
 * What stays: a text that staff changed. Running the file twice adds nothing the second time.
 * Guarded by supabase/tests/database/690-seventeen-guides.test.sql.
 */

/* ---------- 1. The step every guide uses ---------- */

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

/* ---------- 2. The seventeen texts, in the order of their days ---------- */

-- S1-E11-67: "How to write your first poem", from 15 January 2027.
select pg_temp.schedule_guide_text('writing-your-first-poem', 'en', date '2027-01-15', $json${
  "title": "How to write your first poem",
  "summary": "Follow one short poem from the first notes to the last cut, then write your own.",
  "subtitle": "Follow one short poem from the first notes to the last cut. With line breaks, rhyme, simple forms and an exercise.",
  "area": "poems-plays-non-fiction",
  "level": "first_steps",
  "order": 1,
  "minutes": 12,
  "intro": "To write a poem, look closely at one small thing, write down what you notice and cut the words that explain. What is left should make a reader see or feel something. It doesn't have to rhyme, and it doesn't have to be long or sound old.\n\nWhat makes it a poem is that you choose where each line ends. In a story, the edge of the page decides. In a poem, you do, and that small choice changes how people hear the words.\n\nThere is no official way to make a poem. In this guide you will see one being written, with the bad lines left in, so you can take what helps and do the rest your way.",
  "steps": [
    {
      "heading": "Watch a poem work: a spider and a big question",
      "body": "Walt Whitman once wrote a poem about a spider. It is ten lines long, and this is how each half begins.\n\n> A noiseless patient spider,  \n> I mark'd where on a little promontory it stood isolated,\n\nA promontory is a piece of land that sticks out over the sea, so this one is tiny. The spider stands on its edge and throws out thread, again and again, into empty air. Then the poem turns.\n\n> And you O my soul where you stand,  \n> Surrounded, detached, in measureless oceans of space,\n\nNow look at what he did.\n\n- **He looked first.** Half the poem is only a spider. He doesn't tell you it means anything until you can see it.\n- **He chose a small thing.** A person who feels alone in the universe is hard to picture. A spider on an edge is easy.\n- **He repeated a word.** The spider sends out \"filament, filament, filament\". You can hear it try three times.\n- **He never rhymed.** It still sounds like a poem, because the lines rise and fall like somebody thinking aloud.\n\nHe does explain the comparison in the end. Many poets would stop at the spider and trust you with the rest. You will see both ways here, so you can choose."
    },
    {
      "heading": "What to write a poem about: something small",
      "body": "\"Love\" and \"loneliness\" are too big to look at. Take an object, and take one that somebody has used. It will bring the feeling with it.\n\nThe poem we will make in this guide is about a mug. It belongs to a sister who moved away. Before any poetry, here are the notes.\n\n- blue, with a chip in the rim\n- a brown line inside, where the tea used to stop\n- the handle faces left, because she is left-handed\n- everybody else's handle faces right\n- my mother washes it with the others, and nobody has used it since September\n- I turned it around this morning, and then I turned it back\n\nThe first two are what anybody would see. The rest are what only somebody in that kitchen would know, and those are the ones worth keeping. The sister is invented, by the way, and so is the \"I\" who turns the mug. The person speaking in a poem doesn't have to be you.\n\nWhen you make your own list, don't stop at five. The good notes tend to come after you think you have finished."
    },
    {
      "heading": "Break one plain sentence three ways",
      "body": "Take the best note and write it as an ordinary sentence. \"My sister's mug is still on the shelf with the handle facing left.\" Then try cutting it into lines.\n\n> My sister's mug is still on the shelf  \n> with the handle facing left.\n\nThis is calm. Each line is a finished piece, so you rest at the end of it.\n\n> My sister's mug  \n> is still  \n> on the shelf\n\nNow \"still\" stands alone, and it means two things. The mug hasn't gone, and it isn't moving.\n\n> the handle facing  \n> left.\n\nHere you wait for the last word, and when it comes, it means two things as well. It is a direction, and it is what the sister did.\n\nNot one word changed. That is what a line break can do: the eye stops for a moment at the end of a line, so the word there gets heard. Short lines slow the reader down and can feel tense. Long ones, like Whitman's, have room to roll.\n\nYou may like the first version best. Say all three aloud before you decide."
    },
    {
      "heading": "Write a first draft that says too much",
      "body": "Now write the whole thing quickly, and let it be bad. Like this.\n\n> My sister moved away in September  \n> and I miss her so much it hurts.  \n> Her blue mug is on the shelf  \n> like a lonely boat on a silent sea.  \n> The handle is facing left  \n> because she is left-handed.  \n> My mother washes it with the others.  \n> Nobody uses it and the house is sad.  \n> This morning I turned it around  \n> and then I turned it back  \n> because I want her to come home.\n\nEverything is in there, and that is what a first draft is for. You can't cut a poem you haven't written.\n\nIf you want to write it on {{productName}}, start a new story, choose Poetry and then \"Create and write poem one\". Enter gives you a new line and Enter twice gives you a new stanza, which is a group of lines with a space around it. The lines stay exactly where you break them, on a phone too."
    },
    {
      "heading": "Cut the lines that explain",
      "body": "Read the draft again and ask of each line: does it show me something, or does it tell me how to feel about it?\n\n- **\"I miss her so much it hurts\"** and **\"the house is sad.\"** Cut. The mug already says so, and it says it better.\n- **\"like a lonely boat on a silent sea.\"** Cut. It sounds like a poem, which is the trouble with it. No one in that kitchen was thinking of boats.\n- **\"because she is left-handed.\"** This is a fact the reader needs, but it is a slow line. It can go in the title.\n- **\"because I want her to come home.\"** Cut. This is the hardest one to lose, because it is true. But look at the line before it. A person turns a mug around and then turns it back. You know why.\n- **\"blue.\"** Nice, but it does nothing here. Out.\n\nA poem can say its feeling straight out, and some great ones do. If you keep such a line, let it be one, and make sure it is the one you would say aloud to somebody."
    },
    {
      "heading": "Read it aloud and fix the sound",
      "body": "Here is what was left, with the best line breaks from step 3.\n\n> **Left-Handed**\n>\n> My sister's mug  \n> is still on the shelf,  \n> the handle facing  \n> left.\n>\n> My mother washes it  \n> with the others.  \n> Nobody has used it  \n> since September.\n>\n> This morning  \n> I turned it around.\n>\n> Then I turned it back.\n\nRead it aloud and listen for three things.\n\n- **Where you trip.** An earlier version said \"It hasn't been used by anybody since September\", and the mouth got stuck. Shorter was easier to say.\n- **Sounds that answer each other.** \"Sister\", \"still\" and \"shelf\" all start with an s, and \"turned it\" comes back once more at the end. You don't have to plan this. When you hear it, keep it.\n- **Where the silence is.** The space before the last line is the longest wait in the poem. Something happens in it, and the poem doesn't say what.\n\nThe draft had 72 words and this has 36. If yours gets longer when you revise it, that is fine too. Whitman kept adding to his book for most of his life."
    },
    {
      "heading": "Does a poem have to rhyme?",
      "body": "No. Whitman's spider doesn't, and neither does the mug. Rhyme is one of the tools for making words sound as if they belong together, and it is a strong one. William Blake used it like a drum.\n\n> Tiger, tiger, burning bright  \n> In the forests of the night,\n\nThe trouble starts when the rhyme decides what you say. Watch it happen to the mug.\n\n> My sister's mug is on the shelf,  \n> I sometimes drink from it myself.\n\nIt is neat, and it isn't true. Nobody drinks from that mug, and that was the whole poem. \"Shelf\" wanted \"myself\", and it got its way.\n\nIf you love rhyme, use it, and give yourself more words to choose from. End a line on a word with many partners, like \"night\", instead of one with few. Try a near rhyme, such as \"shelf\" and \"left\". And if the rhyme makes you say something you don't mean, change the line before it."
    },
    {
      "heading": "Try a form, or make up your own",
      "body": "Some people freeze when they can do anything. A form gives you a small box to push against. Here are four that suit a first poem.\n\n- **Free verse:** no set rhyme or length. You decide where each line ends. The mug is free verse.\n- **Couplets:** two lines at a time, often rhymed. Good for a joke or a story.\n- **Haiku:** three short lines about one moment. In English, people often count 5, 7 and 5 syllables, and many poets don't count at all.\n- **A list poem:** every line starts the same way. \"The things my father keeps in the car.\" It almost writes itself, until the last line, which should surprise you.\n\nYou can create a poem in one of these and then break its rules halfway through. Readers notice when a pattern stops, so stop it at the place that matters most."
    },
    {
      "heading": "Find the first line, the last line and the title",
      "body": "**The first line** can be plain. \"My sister's mug\" isn't clever, and it puts something in your hand right away. If your poem takes three lines to warm up, try starting at the fourth.\n\n**The last line** is where most first poems go wrong, because we want to be sure that the reader understood. Cover your last line with a finger. Is the poem better without it? The draft about the mug went on one line too long, and many first drafts do. An ending that is an action or a picture tends to stay longer than one that is a lesson.\n\n**The title** is a free extra line. It can hold a fact, so that the poem doesn't have to. \"Left-Handed\" explains the handle before you have met the mug. \"Sadness\" would have told you the answer.\n\nGive the poem a day, then read it once more. In the poem layout, the panel \"This poem\" shows how many lines, stanzas and words you have, which is a quick way to see what a cut did."
    },
    {
      "heading": "Check your poem, then compare it with this one",
      "body": "Do the exercise first. Then ask:\n\n- Can I see the object without being told how to feel?\n- Is there a detail that only somebody who was there would know?\n- Does each line end on a word that deserves it?\n- Which line is there only because it sounds like poetry?\n- Does it stop in time?\n\nAnd one more, which matters most: does it sound like me?\n\nThis is one answer to the exercise, about a key.\n\n> **Spare Key**\n>\n> It lives under the third pot.  \n> My mother knows. The neighbor knows.  \n> The cat has seen us lift the pot.\n>\n> When my father forgets his own  \n> he rings the bell  \n> and waits\n>\n> for one of us to come.\n\nThe feeling isn't named anywhere. He knows where the key is, and he rings. If you smiled at him a little, the poem did its job.\n\nYours can be louder, longer or funnier than this. It can rhyme from top to bottom. Keep it, date it and write another one tomorrow about something else in the same room."
    }
  ],
  "example": {
    "title": "Leaves of Grass",
    "author": "Walt Whitman",
    "text": "\"Till the gossamer thread you fling catch somewhere, O my soul.\" This is the last line of the spider poem. Gossamer is the thin thread a spider makes. Whitman doesn't say whether it ever catches. Read the line aloud and notice where your voice goes at the end. Then try leaving your own poem in the middle of something.",
    "link": "/s/leaves-of-grass-0hyos9"
  },
  "tryIt": {
    "title": "One object, no feelings named",
    "text": "Pick an object near you that somebody has used. Write ten notes about it, and make the last three things that only you would know. Turn the best note into a plain sentence and break it into lines in three different ways. Then write a poem of 6 to 12 lines. Don't name the feeling. When you finish, cover the last line and see if the poem is better without it. Then compare it with the one in step 10.",
    "minutes": 20
  },
  "related": [
    "show-and-tell",
    "editing-your-own-draft",
    "finding-a-story-idea"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2028-01-15",
  "search": {
    "title": "How to write a poem for beginners: one poem, step by step",
    "description": "How to write a poem step by step: choose an object, break the lines, cut what explains. With rhyme, simple forms, one finished poem and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-68: "How to create a character people care about", from 22 January 2027.
select pg_temp.schedule_guide_text('making-characters-people-care-about', 'en', date '2027-01-22', $json${
  "title": "How to create a character people care about",
  "summary": "Give somebody a want, a fear and a good quality that gets them into trouble.",
  "subtitle": "Take Anne of Green Gables apart, then build one character from a flat list to a scene, with a want, a need and a secret.",
  "area": "characters",
  "level": "first_steps",
  "order": 1,
  "minutes": 13,
  "intro": "To create a character people care about, give them something they want, something they are afraid of and a reason they can't simply ask for help. Hair color and favorite food can come later. A reader starts to care when a person wants something and we can see what it might cost them.\n\nThey don't have to be nice. We follow liars, cowards and terrible show-offs through whole books, as long as we understand why they do what they do.\n\nBelow, one character goes from a dull list to a scene. Borrow whichever parts help yours. People on the page, like people off it, don't get built in the same order every time.",
  "steps": [
    {
      "heading": "Take a famous character apart: Anne Shirley",
      "body": "In [*Anne of Green Gables*](/s/anne-of-green-gables-agiggc) by L. M. Montgomery, a shy farmer named Matthew drives to the station to collect an orphan boy, who is going to help on the farm. A girl of eleven is waiting there instead. She doesn't know there has been a mistake. Look at what she says in her first minutes.\n\n- **\"I was beginning to be afraid you weren't coming for me.\"** She tells a stranger her fear almost at once.\n- **\"I'd go down the track to that big wild cherry-tree at the bend, and climb up into it to stay all night.\"** She had a plan for being forgotten. It is a lovely plan and a sad one, because a child only makes it if she expects to need it.\n- **\"I've got all my worldly goods in it, but it isn't heavy.\"** She is talking about her bag. She sounds cheerful, and we work out the sad part ourselves.\n- **\"I've never belonged to anybody—not really.\"** There it is, the thing she wants.\n\nNobody has told us that Anne is brave, lonely or full of imagination. We worked it out, and people hold on to what they work out for themselves.\n\nThen look at Matthew. He knows the farm asked for a boy, and he can't bring himself to say so. Now we want something too. We want him not to tell her."
    },
    {
      "heading": "Start with what they want",
      "body": "Here is how many of us make a first character.\n\n> Milo is 16. He is tall, with brown eyes. He is kind, a bit shy and loves music. He delivers bread by bike before school.\n\nYou could pass him in the street and forget him. Every word may be true, and none of it makes him do anything. So give him a want, and make it something you could film.\n\n- *Milo wants to be happy.* We can't see it, so we can't tell when he gets it.\n- *Milo wants to be a musician.* Better, but nothing has to happen today.\n- *Milo wants to buy back the guitar in the window of the secondhand shop before Friday.* Now he has a place to go, a price to pay and a clock.\n\nWhen you have a want, ask why it has to be now, and why it has to be him. The answers usually bring the story with them. Why Friday? Because his brother comes home on Friday. Why Milo? Because it is his brother's guitar, and Milo is the one who sold it.\n\nA quiet want works as well. Somebody can spend a whole story trying to get through one dinner without being asked a question."
    },
    {
      "heading": "Want and need: the two don't match",
      "body": "What a character wants is the thing they would tell you. What they need is the thing they would rather not hear. A lot of stories live in the space between the two.\n\n- **Milo wants** the guitar back in its case before his brother opens the door.\n- **Milo needs** to tell his brother what he did.\n- **He is afraid** that his brother will never trust him with anything again.\n\nNotice what the fear does. It explains why he runs around town for a week when one honest sentence would do. If you know what somebody is afraid of, you know which door they will keep walking past.\n\nThe ending is in there as well. Milo can get the guitar and never say a word, or lose it and tell the truth, or do both. Each of those is a different story, and you can choose.\n\nIf you write on {{productName}}, each character has a page in the Story Atlas, the private plan that comes with every story. Open the group \"Inside\" and you will find \"What they want\", \"What they need\" and \"Fear or wound\" one under the other. Fill in the first two and compare them. If they say the same thing, your character may get what they want too easily, and that is worth knowing before chapter ten. Three lines in a notebook do the same job.\n\nSome characters never find out what they need. That can be the saddest version, or the funniest."
    },
    {
      "heading": "Character flaws: a good quality that gets them into trouble",
      "body": "You may have heard that a character needs a flaw. It is good advice, but it often gives us a nice person with a bad habit stuck on, like \"clumsy\". Try it from the other end. Take the best thing about them and ask when it goes wrong.\n\nMilo can't say no to people. Watch it help him, then cost him.\n\n- An old customer asks him to carry her shopping up four floors. He does it, and she tells the whole street what a good boy he is.\n- The baker asks him to take a second round. He does, and he earns a little more for the guitar.\n- A friend asks to borrow some money, only until next week. It is the guitar money, and it is Wednesday.\n\nIt is the same quality each time. We liked it in him, so we can't really be angry when it ruins everything. We just want to shout at the page.\n\nYou can do this with almost anything. A loyal friend lies for the wrong person. A careful one checks the map while the last bus leaves. Anne's imagination makes her good company, and it also has her so busy dreaming that things burn in the oven.\n\nIt works for difficult people too. Take the worst thing about them and find the day it saves somebody."
    },
    {
      "heading": "From flat to alive: one paragraph, rewritten",
      "body": "Now put him in a scene. This version tells us everything.\n\n> Milo stopped outside the shop. He felt guilty because he had sold his brother's guitar. He was a kind boy, but he was afraid of what his brother would say. He went in and asked the owner how much it cost.\n\nWe have the facts and no reason to lean in. So take out what he feels, and let him do something that a person with that feeling would do.\n\n> Milo leaned his bike where the owner couldn't see the bakery's name on it.\n>\n> The guitar was still in the window. Somebody had cleaned it. The sticker his brother had put on the back, the one with the whale, was gone.\n>\n> \"How much is that one?\" he asked, as if there were several.\n>\n> \"You should know,\" said the owner. \"You were here when I bought it.\"\n\nHe hides the bike. He looks for the sticker. He pretends to be a stranger. We can tell he is ashamed, and nobody used the word.\n\nThe details were chosen as well. Brown eyes would fit anybody. The whale sticker could only belong to this guitar and these two brothers. When you describe somebody, look for the thing that wouldn't fit anyone else in the story.\n\nA plain \"he was ashamed\" is sometimes exactly right, for example when you need to cross a whole week in one line. You decide which moments deserve the slow version."
    },
    {
      "heading": "Let them say one thing and do another",
      "body": "People aren't consistent, and we recognize them by it. Somebody says \"I'm fine\" and washes the same cup twice. Somebody says they don't care who comes to the party and looks up each time the door opens.\n\nGive your character one of these gaps.\n\n- **What they say:** \"It's only a guitar.\"\n- **What they do:** he takes the long way to school, past the window, every morning.\n\nThe reader sees both and believes the second. You didn't need to explain anything.\n\nA surprise works in the same way, if it has a root. When Anne arrives, Matthew's sister Marilla asks what good a girl would be to them on the farm. Matthew, who hardly ever speaks, answers: \"We might be some good to her.\" Nobody saw it coming, and it is completely him. He has been quiet for so long that we hadn't noticed how much he was thinking.\n\nSo when your character does something unexpected, look back and see if there is a small sign of it earlier. If there isn't, you can go back and put one in. Readers will think you planned it from the start."
    },
    {
      "heading": "How to make a character original",
      "body": "Original characters rarely come from strange hair, a rare name or a tragic past. They come from the second or third answer instead of the first. Take a type everybody knows and ask what we expect. Then change one of those things, and find out why it is so.\n\n- **The strict teacher.** We expect her to hate noise. In fact, she leaves the classroom door open because she can't stand silence. Since when?\n- **The class clown.** We expect him to want attention. In fact, he is funny only when his little sister is in the room. What is he covering up?\n- **The old man who never goes out.** We expect him to be lonely. In fact, he has more visitors than anybody on the street, always after dark. Who are they?\n\nThe question at the end matters more than the twist. A twist with no reason is a costume. With a reason, it is a person.\n\nPeople you know can help. Take the way your uncle folds a newspaper, a friend's habit of answering before you finish and somebody's laugh on a bus. Mix three people into one, change what would point to them, and you have somebody new. It is kinder than putting a real person in your story, and it leaves you free to let them behave badly."
    },
    {
      "heading": "Give the small characters a reason too",
      "body": "The owner of the secondhand shop is only in Milo's story for two pages. She could be a wall that says the price. Give her one want of her own, and the scene wakes up.\n\n- **She wants to sell the guitar today**, because the rent is due. Now Milo has competition.\n- **She wants to know why he sold it.** Now he has to lie, and he is bad at it.\n- **She wants somebody to talk to.** Now he can't get away, and the baker is waiting.\n\nPick one. You don't need to explain it, and the reader may never hear about the rent. You will know, so she will talk like a person who has somewhere else to be.\n\nThis helps most with the people who stand in your main character's way. From where she is standing, a boy sold her a guitar, she paid for it, and now he wants it back. She is right. Two people who are both right will give you a better scene than a hero and somebody rude.\n\nA waiter who brings the soup can just bring the soup. Save this for people who change something."
    },
    {
      "heading": "How much should you know about a character before you write?",
      "body": "Less than most character questionnaires ask. You can answer a hundred questions about somebody's favorite color and childhood pets and still not know what they would do with a wallet they found on the street.\n\nIf you like to plan, these are enough to start:\n\n- What do they want this week?\n- What are they afraid of?\n- What are they good at, and when does it go wrong?\n- What do they hide, and from whom?\n\nIf you don't like to plan, write a page where your character wants something small and somebody says no. You will find out more from that page than from a form. Afterward, write down what you learned, because by chapter six you won't remember whether his brother is older or younger. The guide on [keeping a character consistent](/guides/characters/keeping-a-character-consistent) shows one way to do that.\n\nIn both cases, your character will change your mind at some point. You plan for Milo to confess, and he opens his mouth and tells another lie. Follow him for a page and see. The plan was a guess about somebody you hadn't met yet."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for a character who wants something small and can't say so. Write yours first if you can. This is one way it could go.\n\n> \"You can take the window seat,\" said Edda. \"I don't mind.\"\n>\n> The man thanked her and sat down. He took out a newspaper and opened it across the glass.\n>\n> Edda looked at the back of the newspaper. It was eleven minutes to the bridge. She read an advertisement for garden chairs. She read it again.\n>\n> \"Are you getting off soon?\" she asked.\n>\n> \"End of the line.\"\n>\n> \"Lovely,\" said Edda, and took her camera out of her bag, and put it back.\n\n**What does she want?** To see something from the bridge, and to take a picture of it. She never says so.\n\n**What gets in the way?** Her manners. She offered the seat herself, so the good thing about her is what costs her.\n\n**What do we do as readers?** We want to pull the newspaper out of his hands. That is what caring about a character feels like, and it took about eighty words.\n\nWe don't know what is at the bridge. If you want to know, that is chapter one."
    }
  ],
  "example": {
    "title": "Anne of Green Gables",
    "author": "L. M. Montgomery",
    "text": "Anne never stops talking, and that is part of the skill. Each cheerful speech has one small sad fact inside it, such as a bag that isn't heavy or a night in a tree. Read the ride from the station to the farm in chapter two and look for those facts. Then notice what Matthew doesn't say, and how much you know about him by the time they arrive.",
    "link": "/s/anne-of-green-gables-agiggc"
  },
  "tryIt": {
    "title": "Somebody who can't say it",
    "text": "Choose a person and give them something small to want in the next ten minutes: a seat, an answer, the last piece of cake. Then decide why they can't simply ask for it.\n\nWrite 100 to 150 words. Put one other person in the scene, who wants something else. Don't name a single feeling.\n\nWhen you finish, ask somebody to read it and tell you what your character wanted. If they know, you did it. If they don't, add one thing your character does with their hands.\n\nYou can start it as a new story on {{productName}} and keep it as a draft. If you find that you want to know what happens next, you already have your character.",
    "minutes": 15
  },
  "related": [
    "goals-conflict-and-stakes",
    "writing-dialogue",
    "keeping-a-character-consistent"
  ],
  "author": "robert",
  "picks": [
    "guides_home",
    "hub"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to create a character readers care about, step by step",
    "description": "How to create a character: what they want, what they need, what they fear. See one flat character turned into a scene, then write your own.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-70: "How to write the first chapter of a novel or longer story", from 5 February 2027.
select pg_temp.schedule_guide_text('your-first-chapter', 'en', date '2027-02-05', $json${
  "title": "How to write the first chapter of a novel or longer story",
  "summary": "Decide what to give away, what to save for later and where to stop.",
  "subtitle": "How much to explain, where the past belongs, how long to make it and four ways to end it, with the first chapter of Treasure Island.",
  "area": "start",
  "level": "first_steps",
  "order": 4,
  "minutes": 12,
  "intro": "The first chapter of a longer story has to do three things: give readers somebody to follow, show that something is starting to go wrong and leave one question open. It doesn't have to explain the world, introduce the whole family or reveal the big problem of the book.\n\nThat is good news, because you probably don't know all of that yet. Many writers find out what their first chapter should have been when they reach the last one, and go back and change it.\n\nThis guide is about what to put in, what to hold back and where to stop. For the opening lines themselves, read [How to start a story](/guides/start/how-to-start-a-story) first.",
  "steps": [
    {
      "heading": "Take a first chapter apart: Treasure Island",
      "body": "In the first chapter of [*Treasure Island*](/s/treasure-island-tiquoi) by Robert Louis Stevenson, nobody goes to sea and nobody finds a map. An old sailor comes to stay at a lonely inn. Jim, the boy who lives there, watches him. Here is what Stevenson gives us, and what he keeps.\n\n- **A person to follow.** Jim tells the story himself, and he is frightened and curious at the same time. So are we.\n- **Somebody who doesn't fit.** The sailor pays with gold, asks each day whether any seafaring men have gone by and seems glad when they haven't.\n- **A job with a warning in it.** He pays Jim to keep his \"weather-eye open for a seafaring man with one leg\". He doesn't say why.\n- **A locked box.** \"The great sea-chest none of us had ever seen open.\"\n\nThat makes at least three questions: who is he hiding from, what has one leg to do with it, and what is in the chest? Stevenson answers none of them in this chapter. He doesn't tease us about it either. Jim doesn't know, so Jim can't tell us.\n\nThe word \"treasure\" is there in the first sentence, so we know what kind of book this is. We can wait, because we know there is something to wait for."
    },
    {
      "heading": "What should a first chapter include? Now, soon and later",
      "body": "You know much more about your story than your reader does, and it is tempting to hand it over on page one. Try sorting it instead. Write down what you know, one fact on each line, and ask when a reader would miss it.\n\nHere is a story about Ada, 15, who repairs watches in her mother's shop. One Saturday a boy brings in the watch her grandfather was buried with.\n\n- **Now.** She works in the shop. She knows this watch. It shouldn't be here. Without these, the scene makes no sense.\n- **Soon.** Her grandfather taught her. Her mother doesn't talk about him. Chapter two can carry these, when we start to wonder.\n- **Later.** How the boy got the watch. What her grandfather did before he had the shop. These are the story, so they shouldn't be spent in the first ten minutes.\n\nThe \"later\" pile is where it hurts, because those are the best things you have. That is why they are worth waiting for.\n\nWrite them down so you don't lose them. The Story Atlas, the private plan that comes with every story on {{productName}}, has a page called \"Questions and ideas\". Add each one as a Question, in one line: *How did the boy get the watch?* The page keeps the open ones together, so when you are writing chapter nine you can see what you still owe your readers. A list inside the cover of a notebook works too.\n\nSome writers give away the ending in the first line and make us read to find out how. If yours is a \"how\" story, move that fact from \"later\" to \"now\" and see what happens."
    },
    {
      "heading": "Backstory: one sentence, at the moment it matters",
      "body": "Backstory is everything that happened before page one. Readers do want it, but they want it the way you want to hear about a friend's childhood: after you have become friends.\n\nHere it comes too early.\n\n> The boy put the watch on the counter. Ada's grandfather had opened the shop forty years before, after he came to the city with nothing. He had taught Ada to repair watches when she was six. He died in March, and since then her mother had run the shop alone.\n\nThe boy is still standing there. We have forgotten him, and so has the writer.\n\nNow the same past, in one sentence.\n\n> The boy put the watch on the counter.\n>\n> There was a scratch beside the six. Ada had made it herself, when she was nine, and her grandfather had said that now it was hers as well.\n\nWe learn that he taught her, that he was kind and that she can't be wrong about this watch. We learn it because she is looking at the scratch, and the scratch matters right now.\n\nSo when a piece of the past wants to come in, look for the thing in the scene that would bring it to mind. If there isn't one, the past can probably wait for a scene that has one."
    },
    {
      "heading": "Show what kind of story it will be",
      "body": "Readers decide quickly whether a story is for them, and they do it by feel. A first chapter makes a kind of promise. If chapter one is funny and chapter two is a murder, some readers will feel tricked, even if both chapters are good.\n\nYou can make the promise with something small.\n\n- **A mystery:** one thing is in the wrong place, and somebody sees it.\n- **A love story:** two people notice each other, and it is inconvenient.\n- **A fantasy:** one impossible thing, treated as if it were normal.\n- **A horror story:** something normal, treated as if it weren't.\n- **A story about a family:** a meal, and one thing nobody mentions.\n\nAda's chapter could be any of these. If she smiles at the boy while she lies to him, we expect one book. If the watch starts again when she touches it, we expect another.\n\nYou can surprise people later. It works best when they look back and see that the sign was there."
    },
    {
      "heading": "Bring in people one at a time",
      "body": "Think of a party where someone tells you nine names at the door. You remember one, and it is the person who spilled something.\n\nIn a first chapter, two or three people are usually enough. Let each of them do something before the next one arrives, and give a name only to those we will meet again. \"A man with a wet umbrella\" can stay a man with a wet umbrella.\n\n- **Hard to hold on to:** Ada's mother Ruth, her aunt Lena, her best friend Pim and Pim's brother Sol were all in the shop that morning.\n- **Easier:** \"Is that boy still here?\" her mother called from the back.\n\nThe second line gives us the mother, where she is and that she is listening. She doesn't need a name yet.\n\nIt is the same with places and made-up words. If your story has seven kingdoms, let us stand in one of them, in somebody's kitchen, until we know where the door is.\n\nThere are great books that begin with a crowd. They usually give us one pair of eyes to look at it with."
    },
    {
      "heading": "How long should a first chapter be?",
      "body": "Long enough for one thing to change, and short enough to read in one go. For a story that people read online, often on a phone, 1,500 to 3,000 words is comfortable. Printed novels often run longer. A chapter of 600 words can be perfect if it does its work.\n\nThe number matters less than what is in it. If your chapter feels long, look for the part where nobody wants anything. If it feels thin, the reason is often that everything went smoothly, and somebody could say no.\n\n**Do you need a prologue?** Sometimes. A prologue helps when readers must know something that your main character can't know, such as what was buried in the garden a hundred years ago. If it is there to explain the history of your world, try starting with chapter one and see if anybody asks. You can always put it back.\n\n**Should the big problem be there already?** Only its shadow. In *Treasure Island* the pirates arrive later. In chapter one there is a man who looks down the road too often."
    },
    {
      "heading": "Four ways to end the first chapter",
      "body": "Many first drafts end when everybody goes to bed. That is a natural place for the characters to stop, and for the reader too. Try ending a little earlier, while something is still in the air. Here are four endings for Ada.\n\n- **On a decision.** \"It'll be ready on Monday,\" said Ada, and she wrote a name on the ticket that wasn't hers.\n- **On something new.** She opened the back of the watch. The scratch was there. Under it was a second name.\n- **On a line that changes what we thought.** \"I don't want it fixed,\" said the boy. \"I want you to tell me whose it is.\"\n- **On a quiet that isn't quiet.** Her mother locked the door, turned off the lights and didn't ask about the watch.\n\nStevenson uses the last kind. A doctor has just told the old sailor, in front of everyone, that he is being watched. Then the chapter closes with \"the captain held his peace that evening, and for many evenings to come\". Nothing happens, and we don't believe for a second that it is over.\n\nWrite two or three of these for your own chapter, a line or two each. The right one usually makes you want to go on typing.\n\nYou don't need a cliff. A question the reader cares about will do."
    },
    {
      "heading": "First chapter checklist: read it the way a stranger would",
      "body": "Leave the chapter for a day if you can. Then read it once from start to finish without changing anything, and answer these afterward.\n\n- Who am I following, and what do they want today?\n- What is different at the end from how it was at the beginning?\n- Which question do I take with me into chapter two?\n- Where did I start to skim?\n- What did I explain that I could have trusted them to guess?\n\nOne honest \"I don't know\" is worth more than five small corrections, because it shows you where to work.\n\nReading it in a different shape helps you see it fresh. In the editor on {{productName}}, \"Preview\" shows the chapter as readers will see it. Printing it does the same.\n\nThen let it go. You will know your characters better by chapter five, and you can come back and change the first one. When you publish chapter by chapter, readers don't need a perfect beginning. They need a second chapter."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for three endings to one first chapter. Write yours first if you can. In this one, Nadia's band plays its first concert on Saturday, and the drummer hasn't answered his phone since Tuesday.\n\n**On a decision**\n\n> Nadia looked at the poster again. Four names. She took out a pen, and under the last one she wrote *and guest*.\n\n**On something new**\n\n> His mother opened the door before Nadia could knock. \"Thank goodness,\" she said. \"Is he with you?\"\n\n**On a line that changes what we thought**\n\n> \"He's not sick,\" said Jo. \"I told him it was next Saturday.\"\n\nEach of them leads to another second chapter. After the first, we want to know who the guest is. After the second, we are worried about the drummer. After the third, we are looking at Jo.\n\nThe third one costs the most, because Jo now has to have a reason, and the writer has to find it. That is also why it might be the best one. To choose, write half a page of chapter two for each and keep the one that surprises you."
    }
  ],
  "example": {
    "title": "Treasure Island",
    "author": "Robert Louis Stevenson",
    "text": "Read the first chapter with a pencil and write down each question it puts in your head. Then read on, and next to each question write the number of the chapter that answers it. You will see how long a reader is willing to wait, and that Stevenson pays what he owes.",
    "link": "/s/treasure-island-tiquoi"
  },
  "tryIt": {
    "title": "One chapter, three endings",
    "text": "Take a first chapter you have written, or one you have in your head. Write three different endings for it, one to three lines each:\n\n- one where somebody decides something\n- one where something new comes in\n- one where a single sentence changes what we thought\n\nUnder each, write the question that a reader would take into chapter two. Choose the one whose answer you don't know yet, if you are brave.\n\nYou can write the chapter as a draft on {{productName}}. Only you see it until you publish.",
    "minutes": 15
  },
  "related": [
    "how-to-start-a-story",
    "hooks-at-the-end-of-a-chapter",
    "writing-in-chapters"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to write a first chapter: what to tell and what to save",
    "description": "How to write the first chapter of a novel or a longer story: what to give away, where backstory goes, how long it should be and four ways to end it.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-71: "Three-act structure: how to write a storyline in three parts", from 12 February 2027.
select pg_temp.schedule_guide_text('story-structure-in-three-parts', 'en', date '2027-02-12', $json${
  "title": "Three-act structure: how to write a storyline in three parts",
  "summary": "Five sentences, two turning points and a way to repair a slow middle.",
  "subtitle": "How The Wizard of Oz is built, one story planned in five sentences and a slow middle repaired step by step.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 4,
  "minutes": 13,
  "intro": "Three-act structure divides a story into a beginning, a middle and an end. In act one, something breaks a person's normal life. In act two, they try to put it right and it gets harder. In act three, they face the hardest part, and we find out how it ends.\n\nYou already know this shape. It is how people tell you about a terrible journey over dinner. Nobody taught them.\n\nWriters mostly use it in two ways: before they start, to see whether there is enough story, and when they are stuck, to find out where it went slack. If neither is your problem today, keep writing and come back when it is.",
  "steps": [
    {
      "heading": "See the three acts in The Wonderful Wizard of Oz",
      "body": "[*The Wonderful Wizard of Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) by L. Frank Baum makes the parts easy to see, because Dorothy wants the same thing from start to finish. She wants to go home.\n\n- **Act one.** Dorothy lives on a gray farm in Kansas. A cyclone picks up the house and drops her in a strange country.\n- **First turn.** She is told that the Wizard may be able to send her home. She puts on the silver shoes and sets off to find him.\n- **Act two.** She meets friends and dangers on the road. She reaches the Wizard, and he won't help for free. \"Kill the Wicked Witch of the West,\" he says.\n- **Second turn.** She does it, almost by accident, and comes back for her reward. The Wizard is an ordinary man with no magic at all.\n- **Act three.** She has done everything she was asked and she is still not home. She has to find another way, and it turns out that she has been wearing it since act one.\n\nThe two turns do most of the work. After each one, going back to the old plan isn't possible. If you only plan two things in your story, plan those."
    },
    {
      "heading": "The parts don't have to be equal",
      "body": "You will often read that act one is a quarter of the story, act two is half and act three is the last quarter. It is a fair guide for a film. Now count the chapters in Oz.\n\nThe book has 24. Dorothy sets off in chapter three. The Witch is gone by chapter twelve, and the truth about the Wizard comes out in chapter fifteen. That leaves nine more chapters, with a balloon, a new journey and a country made of china.\n\nBy the usual numbers, the ending is far too long. Children have asked for it at bedtime for more than a hundred years.\n\nSo use the numbers as a question. If your act one takes up half the book, ask what readers are waiting for. If you have a good answer, leave it. If you notice that you have been getting ready, you know what to cut."
    },
    {
      "heading": "How to write a storyline in five sentences",
      "body": "Here is a story about Milo, 16, who delivers bread by bike. It takes one sentence for each act and one for each turn.\n\n1. **Act one:** Milo secretly sold his brother's guitar, and one morning he sees it in a shop window.\n2. **First turn:** His brother calls to say that he is coming home on Friday, so Milo decides to buy it back.\n3. **Act two:** He takes on more and more work to get the money, and he can't tell anyone why.\n4. **Second turn:** On Thursday he has the money, and the guitar is gone from the window.\n5. **Act three:** His brother walks in, and Milo has nothing in his hands except the truth.\n\nRead your five sentences and look for these.\n\n- **Does sentence two make somebody act?** If it only brings news, ask what they do about it.\n- **Is sentence four worse than sentence two?** It should cost more.\n- **Does sentence five answer sentence one?** We started with a secret, so the ending has to do something about the secret.\n\nIt takes ten minutes, and it is much easier to throw away a sentence than a hundred pages."
    },
    {
      "heading": "Act one: break something",
      "body": "Act one shows us a life and then breaks it. Writers call this break the inciting incident. The life matters, because we can't miss what we haven't seen. It doesn't need to be long, though. A page of Milo on his bike, waving to people who like him, is enough to know what he could lose.\n\nThe break can be small. A letter, a new boy in class, a price in a window. It only has to be something this person can't ignore.\n\nThen comes the part that many first drafts skip: the person decides. A cyclone happened to Dorothy, but she chose the road. If things only happen to your character, readers begin to feel like passengers.\n\nA useful check is to finish this sentence: *After this, it is no longer possible to...* For Milo, it is no longer possible to hope that nobody will ever find out. That is the end of act one."
    },
    {
      "heading": "Act two: swap \"and then\" for \"so\" and \"but\"",
      "body": "The middle is where most stories get tired, and there is a simple way to see why. Tell it out loud and listen to the little words between the events.\n\n> Milo takes an extra round, **and then** he helps at the market, **and then** he washes the baker's van.\n\nThese could go in any order. You could lose one and nobody would notice. Now connect them.\n\n> Milo takes an extra round, **so** he is late for school, **but** his teacher only asks if things are all right at home, **so** now he has lied to her too. **But** she calls his mother.\n\nEach thing causes the next, and he is in more trouble at the end of the line than at the beginning. That is all that \"rising action\" means.\n\nTry it with your own middle. Write one short line for each scene and put *so*, *but* or *and then* between them. A few \"and thens\" are fine, and sometimes a quiet scene is exactly what we need. Four in a row usually show you the place where readers put the book down."
    },
    {
      "heading": "Fix a slow middle",
      "body": "Suppose you have connected everything and the middle still drags. Often the story is asking the same question for too long. *Will he get the money?* is a good question for three chapters. By the sixth, we want a new one.\n\nSo let something happen around the middle that can't be undone, and that changes the question. This is the midpoint.\n\n- **Before:** On Wednesday Milo is still 40 short. He finds one more job.\n- **After:** On Wednesday Milo goes past the shop and the window is empty. The owner says that a young man bought the guitar an hour ago. He knew about the sticker on the back.\n\nHis brother is already in town. He has the guitar, he knows, and he hasn't said a word. The question is no longer *will he get the money?* It is *what is his brother waiting for?* Everything we have read so far looks different.\n\nThis change also moved the plan. The empty window came one day earlier, and the second turn is now the moment when Milo sees his brother across the street. That is normal. A plan is there to be moved.\n\nTo find your own, list what your character is sure of. Then make one of those things untrue."
    },
    {
      "heading": "Act three: make them pay for the answer",
      "body": "By act three, the easy ways are used up. What is left is the thing your character has been avoiding since the beginning. For Milo it is one honest sentence.\n\nTwo things help an ending.\n\n- **It costs something.** If his brother says \"I knew all along, don't worry\" before Milo has opened his mouth, Milo gets off for free, and so does the story.\n- **It grows out of what we have seen.** The silver shoes work because Dorothy has worn them for the whole book. If a stranger had come in at the end with a magic carpet, we would feel cheated.\n\nSo when you know your ending, go back and leave something of it in act one. It can be tiny. If the brothers are going to talk on the stairs, let us see the stairs early.\n\nAfter the hardest moment, which is called the climax, you can stop quite soon. Baum gives us a last chapter of a few lines. Aunt Em is watering the cabbages, she looks up, and Dorothy is home."
    },
    {
      "heading": "Lay your chapters out and look at the shape",
      "body": "Until now you have worked with sentences. When you have chapters, or a list of them, put each on a card and lay the cards out in three columns. You see things that you can't see in a long document.\n\n- One column with two cards next to a column with fourteen.\n- Three cards in a row with the same people in the same room.\n- A turn that you were sure you had written, and no card for it.\n\nOn {{productName}} you can do this in the Story Atlas, the private plan that comes with every story. Open Storyline, which starts on the Board, and choose \"Add act\" three times. Your chapters wait under \"No act\", and you move each card to its place. You can give the acts names, and it helps to name them after what happens: \"He hides it\", \"He runs\", \"He tells\". If you can't find a name for act two, that may be the reason it feels slow.\n\nMoving a chapter there also changes its place in the story, so if a chapter is already published, you are asked first. A table and some paper cards work well too, as long as nobody opens a window."
    },
    {
      "heading": "When three acts don't fit",
      "body": "Plenty of good stories have another shape, and some writers never think about shape at all.\n\n- **Episodes.** Each chapter is its own small adventure, and we come back for the people. Many stories published chapter by chapter work this way.\n- **A circle.** Somebody ends where they started, and the place looks different because they have changed.\n- **Four parts with a twist in the third.** This is an old form in China and Japan: introduce, develop, turn, bring together. The third part shows something that seems unrelated, and the fourth lets us see the link. It can carry a story with hardly any fighting in it.\n- **The same event, told by several people.** The movement comes from what each of them knows.\n\nIf you write without a plan, let the first draft find its own way. Afterward, write the five sentences about what you have made. You may discover three acts that you never planned, or see exactly where one is missing.\n\nWhen a story works, nobody counts its acts."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for five sentences. Write yours first if you can. This is one way it could go, for a woman named Edda who takes the bus to the end of the line.\n\n1. **Act one:** Every Sunday Edda takes the bus over the old bridge to photograph the house where she grew up.\n2. **First turn:** One Sunday there is a sign on the fence: the house will be torn down in a week. She gets off the bus for the first time in years.\n3. **Act two:** She tries to save it, but the office is closed, the neighbors want the new road, and her sister, whom she has to call, is glad to see it go.\n4. **Second turn:** Her sister tells her why.\n5. **Act three:** Edda goes to the house on the last morning, without her camera.\n\nSentence two makes her act, so act two can begin. Sentence four is only five words long and it changes everything before it, because now we wonder whether the house should be saved. Sentence five answers sentence one: she always took pictures, and today she doesn't.\n\nWe still don't know what the sister said. The writer has to, before chapter one."
    }
  ],
  "example": {
    "title": "The Wonderful Wizard of Oz",
    "author": "L. Frank Baum",
    "text": "Read chapters one to three and stop when Dorothy takes the road. That is act one, and it takes about twenty minutes. Write down what has changed since the first page and what can't be changed back. Then jump to chapter fifteen, where the Wizard is found out, and do the same.",
    "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
  },
  "tryIt": {
    "title": "Five sentences",
    "text": "Write your story in five sentences: act one, first turn, act two, second turn, act three. If you don't have a story yet, borrow a person from the bus.\n\nThen check three things. Does the first turn make somebody do something? Is the second turn worse than the first? Does the last sentence answer the first one?\n\nIf one sentence is hard to write, you have found the part that needs you most. Leave a gap there and write the scene before it.\n\nYou can start the story on {{productName}} and use the five sentences to name your acts.",
    "minutes": 15
  },
  "related": [
    "goals-conflict-and-stakes",
    "planning-without-a-plan",
    "endings-that-land"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "Three-act structure: how to write a storyline in three parts",
    "description": "What three-act structure is, with The Wizard of Oz as an example. Write a storyline in five sentences, then fix a slow middle step by step.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-72: "How to overcome writer's block", from 19 February 2027.
select pg_temp.schedule_guide_text('beating-writers-block', 'en', date '2027-02-19', $json${
  "title": "How to overcome writer's block",
  "summary": "Find out which kind of stuck you are, then take the smallest step that fits it.",
  "subtitle": "Four kinds of stuck, how Mary Shelley got out of hers, a scene restarted step by step and a ten-minute way back in.",
  "area": "start",
  "level": "first_steps",
  "order": 7,
  "minutes": 12,
  "intro": "Writer's block is when you want to write and can't, even though you have the time. It usually has a cause you can find: you don't know what happens next, the next step is too big, you are judging each sentence as it comes, or you are tired.\n\nThe cure for one of these can make another worse. \"Just keep writing\" is good advice for somebody who judges too early, and bad advice for somebody who needs sleep. So the first job is to find out which one you have.\n\nIt happens to people who have written thirty books. It says nothing about whether you are a writer.",
  "steps": [
    {
      "heading": "What causes writer's block? Find your kind of stuck",
      "body": "Open the page where you stopped and finish this sentence out loud: *I can't go on because...* Say the first thing that comes. Then look for it here.\n\n- **\"I don't know what she does next.\"** You are missing information. Go to *Ask the story a question*.\n- **\"There is so much to do.\"** The step is too big. Go to *Make the next step tiny*.\n- **\"It's bad.\"** You are writing and judging at the same time. Go to *Write a bad version on purpose*.\n- **\"I've written it four times and it still doesn't work.\"** The problem may be earlier. Go to *Walk back to where it went wrong*.\n- **\"I just can't.\"** You may be empty. Go to *When you are tired*.\n\nYou may have two at once. Start with the one that sounds most like you, and leave the others for tomorrow.\n\nIf none of them fits, write down your own ending to the sentence. A problem with a name is already smaller than a white page."
    },
    {
      "heading": "How Mary Shelley got unstuck",
      "body": "In the summer of 1816, Mary Shelley was 18 and staying near a lake in Switzerland. It rained for days, and somebody suggested that each of them should write a ghost story. The others began. She couldn't think of anything. Years later she wrote about it in her introduction to [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Have you thought of a story?* I was asked each morning, and each morning I was forced to reply with a mortifying negative.\n\nThen she listened to a long conversation about science and whether life could be made. That night, half asleep, she saw a student kneeling beside the thing he had put together, and she was terrified. In the morning she had her idea.\n\n> What terrified me will terrify others; and I need only describe the spectre which had haunted my midnight pillow.\n\nTwo things in this are useful to the rest of us.\n\n- **She wasn't empty, she was waiting for the wrong thing.** She had been trying to invent *a story*. What came was one picture and one strong feeling. That was enough to begin.\n- **She didn't begin at the beginning.** The words she wrote that day were \"It was on a dreary night of November\". In the finished novel they come well into the book, when the creature opens its eyes. She wrote the part she could see, and built the road to it afterward."
    },
    {
      "heading": "Ask the story a question",
      "body": "When you don't know what happens next, pushing harder rarely helps, because the answer isn't in the sentence. It is in something you haven't decided yet. So stop writing the scene and interview it.\n\nHere, Milo is outside a shop where his brother's guitar is for sale. He sold it, and his brother doesn't know. The writer has been stuck on this line for a week.\n\n> Milo went in.\n\nTry these four questions.\n\n- **What does the other person want?** The owner wants to sell it today, because the rent is due.\n- **What does Milo expect to happen, and what happens instead?** He expects not to be recognized. She knows him at once.\n- **What is he hoping nobody asks?** Why he sold it.\n- **What if somebody said no?** She won't hold it for him, not even until tomorrow.\n\nNow there is a scene, and it came from the shop owner, whom we hadn't thought about at all.\n\n> \"Oh, it's you,\" said the owner. \"Did you bring the case this time?\"\n\nThe missing piece is often in the person you have been neglecting. If you ask your main character and get no answer, ask somebody else in the room."
    },
    {
      "heading": "Make the next step tiny",
      "body": "\"Finish chapter six\" is not a thing you can do this evening. \"Get Milo from the door to the counter\" is.\n\nTake the big thing and cut it until you reach a piece that makes you think: well, I could do *that*.\n\n- Finish chapter six.\n- Write the scene in the shop.\n- Write what the owner says when she sees him.\n- Write her first line.\n\nWrite the last one. You are allowed to stop there. Most days you won't, because the second line is much easier than the first.\n\nOn {{productName}}, each chapter has a plan next to it that only you see. Under \"Scenes\", choose \"Add scene\" and give the next scene a title. \"Owner knows him\" is enough. Add two more if you can see them, and don't go further than you can see. Then turn on \"Focus mode\", which puts the rest of the page away, and write only the first one. A sticky note on the edge of a laptop has the same effect, and so does closing the door.\n\nIt also helps to stop while you still know what comes next, even in the middle of a sentence. Tomorrow you start by finishing it."
    },
    {
      "heading": "Write a bad version on purpose",
      "body": "Writing and judging use different moods. If you do both at once, the judge wins, because it is always easier to see what is wrong with a sentence than to make the next one. Writers call this judge the inner critic.\n\nSo give the judge the evening off. Write the version you would never show anyone, and leave brackets where you don't know something.\n\n> Milo goes in. The shop smells of [something old]. The owner says a [mean but funny thing]. He pretends to look at [other thing], he's bad at pretending. She says a price and it's [way too much]. HE SHOULD LEAVE HERE BUT HE DOESN'T, why??\n\nThis isn't good, and it is a whole scene. It has a beginning, a joke, a price and a problem, and the question in capitals is the best thing in it. The next day it could become this.\n\n> The shop smelled of candles and wet dogs.\n>\n> \"You again,\" said the owner. \"Are you buying today, or only breathing on the glass?\"\n>\n> Milo picked up a lamp and studied it. It had no plug.\n\nThe brackets kept him moving past everything he didn't know. Each one took a minute to fill in later, and any of them could have cost him the evening.\n\nNobody sees a draft until you decide to publish it. You are allowed to be terrible in private. Everybody is."
    },
    {
      "heading": "Find the rule you are obeying",
      "body": "In 1980 a teacher named Mike Rose published a study of ten university students. Half of them often got blocked when they wrote, and half didn't. The blocked students weren't worse writers. They were following stricter rules, such as \"the first paragraph must be perfect before I go on\". The others had rules too, and broke them when they got in the way.\n\nHave a look at what you believe you *must* do. Some common ones:\n\n- I must write in order.\n- I must write every day.\n- I must know the ending first.\n- I must have a quiet room and two free hours.\n- The first line must be great.\n\nEach of these has helped somebody. If one of them is standing between you and the page, break it for one evening and see what happens. Write the ending first, or ten minutes on the bus.\n\nThat goes for writing guides as well, including this one."
    },
    {
      "heading": "Walk back to where it went wrong",
      "body": "Sometimes you are stuck because part of you has noticed something. The scene won't work, and the reason is two chapters earlier.\n\nRead backward from the place where you stopped, one scene at a time, and ask: *was I still interested here?* When you reach a scene where the answer is yes, look at the one right after it. Something there is usually a bit false. Common ones are these.\n\n- **Somebody did what the plot needed** and not what they would do.\n- **A problem went away too easily,** so there is nothing left to push against.\n- **A secret came out too early,** and everybody is now just polite.\n\nMilo's scene might be stuck because, one chapter before, he told his best friend everything. The friend forgave him, and the pressure was gone. If the friend finds only half of it, the shop scene has something to do.\n\nYou don't need to rewrite everything today. Write one line at the top of the page, *in this version, his friend only knows half*, and go on from where you were as if you had already fixed it. Keep the old scene in a folder. Things from that folder have a way of turning up in chapter twelve."
    },
    {
      "heading": "When you are tired",
      "body": "Writing uses up what you have seen, heard and thought about. After an exam week, a new baby in the house or forty pages in a month, there may simply be nothing in the cupboard. Some people call it creative burnout. Then the most useful thing you can do for your story is something else.\n\n- Read something that has nothing to do with it.\n- Walk without headphones and listen to how people talk.\n- Do something with your hands: cook, draw, fix a bike.\n- Sleep. It solves more plots than coffee does.\n\nPut a date on it if you are worried about not coming back. \"I'll open it on Sunday and read one page\" is a plan.\n\nMary Shelley's idea came after an evening of listening. She wrote that invention doesn't come out of nothing, but \"out of chaos\", from materials that are already there.\n\nIf it isn't only writing, and nothing has felt good for a couple of weeks, please tell somebody you trust or a doctor. That matters more than a chapter."
    },
    {
      "heading": "A ten-minute way back in",
      "body": "This is for the evening when you have an hour, a cup of tea and no idea. You can change any part of it.\n\n1. **Two minutes.** Read the last page you wrote. Don't correct it.\n2. **One minute.** Write one line for yourself: *next, somebody wants...*\n3. **Six minutes.** Set a timer and write that, badly, with brackets where you need them. If you get lost, write \"what I mean is\" and carry on.\n4. **One minute.** Stop. Underline one thing you like, even if it is a single word. Write one line about what comes next.\n\nThen choose. If you want to go on, go on. If you don't, you have written today, and you know where to start tomorrow.\n\nSome evenings the six minutes will be useless and the underlined word will be \"lamp\". That counts. Then on some other evening you look up, the tea is cold and it is almost midnight."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to write the worst version of a scene. Do yours first if you can. This one is about two sisters at a train station.\n\n> They stand there. It is SAD. She says something like don't go but not that because that's boring. The other one is annoying about the sandwiches. There's a bird or something. The train comes [sound]. I don't know how to end this. She still has the sandwiches.\n\n**Which line is worth keeping?** \"She still has the sandwiches.\" It was written by accident, by somebody who was trying to stop.\n\n**What came of it the next day:**\n\n> \"You'll be hungry by the second stop,\" said Mira. \"I made three. One is cheese.\"\n>\n> \"Mira.\"\n>\n> \"I know you say you don't like cheese.\"\n>\n> The doors closed. Mira waved until there was no train to wave at, and then she looked down. She was still holding the bag.\n\nNo one says \"don't go\". The bird is gone too. You can't choose which part of a bad draft will turn out to be the good one, and that is the reason for writing all of it."
    }
  ],
  "example": {
    "title": "Frankenstein",
    "author": "Mary Shelley",
    "text": "Read the introduction that Mary Shelley wrote for the 1831 edition, if your copy has it. It is a few pages long, and it is one of the best descriptions of being stuck. Then find the \"dreary night of November\" in the novel and see how much of the book she had to invent to get there.",
    "link": "/s/frankenstein-jlu2oj"
  },
  "tryIt": {
    "title": "The worst possible version",
    "text": "Take the scene you are stuck on. If you have none, use two people at a train station, and one of them is leaving.\n\nSet a timer for ten minutes and write the worst version you can. Don't stop and don't delete. This is called freewriting. Use brackets for anything you don't know.\n\nWhen the timer rings, underline one line worth keeping. Tomorrow, write the scene again from that line only.\n\nYou can do it in a draft on {{productName}}, where nobody sees it until you publish.",
    "minutes": 10
  },
  "related": [
    "finding-a-story-idea",
    "planning-without-a-plan",
    "keeping-a-writing-habit"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to overcome writer's block: find the cause, then fix it",
    "description": "What writer's block is, what causes it and how to overcome it. Find your kind of stuck, see a scene restarted and try a ten-minute way back in.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-73: "How to come up with a story idea", from 26 February 2027.
select pg_temp.schedule_guide_text('finding-a-story-idea', 'en', date '2027-02-26', $json${
  "title": "How to come up with a story idea",
  "summary": "Small, ordinary starting points, and how to turn one of them into a story.",
  "subtitle": "How Treasure Island began with a painted map, seven ways to find an idea today and a quick test to see if it is a story yet.",
  "area": "start",
  "level": "first_steps",
  "order": 2,
  "minutes": 12,
  "intro": "To come up with a story idea, take something ordinary that you noticed today, change one thing about it and ask who would have a problem because of it. A full bus is not an idea. A full bus where everybody gets off at the same empty stop is one.\n\nIdeas rarely arrive finished. They come as a picture, a sentence somebody said or a feeling you had in a hallway, and most of them look too small to be worth anything. The people who seem to be full of ideas have usually learned to pick up the small ones.\n\nTry two or three of the ways below. You need one idea that makes you curious, and you can leave the rest for somebody else.",
  "steps": [
    {
      "heading": "Where one famous idea came from: a painted map",
      "body": "One rainy holiday in Scotland, Robert Louis Stevenson was keeping a schoolboy company. The boy liked to paint, so Stevenson painted too. \"I made the map of an island,\" he wrote later, and he liked its shape so much that he gave it a name: Treasure Island.\n\nHe wasn't trying to write a book. But as he looked at the map, people began to appear between the painted trees, fighting and hunting for treasure.\n\n> The next thing I knew I had some papers before me and was writing out a list of chapters. How often have I done so, and the thing gone no further!\n\nThat last sentence is good to remember. He was a professional, and most of his ideas went nowhere. This one became [*Treasure Island*](/s/treasure-island-tiquoi).\n\nThe pirate Long John Silver began with something he knew as well. Stevenson took a friend he admired, removed the kindness and the good manners, and kept the strength, the courage and the charm.\n\nSo there was a map, a bored boy and a friend with something taken away. None of these is an idea for a novel. He played with them until they were."
    },
    {
      "heading": "Ask \"what if\", then ask \"who minds?\"",
      "body": "\"What if\" is the best-known way to find an idea, and it works. The trouble is that it often stops too soon.\n\n> What if all the clocks in a town stopped?\n\nIt is a nice thought, and nothing happens in it. Nobody is there. So ask a second question: who minds? Look for the person who would mind the most.\n\n- **The baker** would burn the bread.\n- **A boy** who has promised to meet somebody at noon would miss her.\n- **The woman who stopped them** would be very quiet at dinner.\n\nNow there are three stories, and they aren't alike. The third one is the strangest, because she wanted it to happen. Why?\n\nStart with things so normal that you no longer see them, and change only one.\n\n- What if the new neighbor already knew your name?\n- What if your grandmother's recipe had a phone number on the back?\n- What if the school photograph had one child too many?\n\nWrite ten, quickly. The first five are usually from films you have seen. From about the seventh, they start to be yours."
    },
    {
      "heading": "Turn around what everybody knows",
      "body": "Pick a person, a place or a job, and write down what everybody expects. Then turn one of those things around and explain it.\n\n**A lighthouse.** Everybody knows that it stands by the sea, that it is lonely and that it helps ships.\n\n- It stands in the middle of a forest. Who built it there, and what was supposed to come?\n- It isn't lonely. Eleven people live in it, and they all want the top room.\n- It doesn't help ships. Somebody has changed the light by a few seconds.\n\nThe explanation is where the story is. \"A lighthouse in a forest\" is a picture for a wall. \"A lighthouse in a forest, because the people who built it had been told that the sea was coming\" has people in it, and a long wait.\n\nYou can do this with a birthday, a school bus, a doctor or a wedding. It also works on old stories. What does everybody know about the wolf?"
    },
    {
      "heading": "Collect things that people say",
      "body": "People say extraordinary things in line at the pharmacy. They don't notice, because they know what they mean. You don't know, and that is your luck.\n\n- \"I told him it was a wedding, and he brought the dog anyway.\"\n- \"We don't use that door.\"\n- \"She's fine, she only does it on Thursdays.\"\n\nYou don't need the real explanation. It is probably dull. Make up your own.\n\nMishearing is even better. If you hear \"the last snow in the building\" when somebody said \"the last one in the building\", keep yours.\n\nFor this you need somewhere to put them, because they are gone in an hour. Use a note on your phone or a small notebook, and write one line a day: a sentence, a smell, a strange sign, a face. Don't ask yourself whether it is any good. Once a month, read the whole list and mark the lines that still make you curious.\n\nChange what would point to a real person. A sentence belongs to everybody, and somebody's trouble doesn't."
    },
    {
      "heading": "Begin with a feeling and give it to somebody else",
      "body": "You haven't been a detective or a queen, but you know what it is like to walk into a room where everybody stops talking. That is worth more than research.\n\nThink of a moment that still makes you warm in the face, or proud, or furious. Write down only the feeling and what it was about. Then change the rest.\n\n- **What happened to you:** you waved at somebody who was waving at the person behind you.\n- **The feeling:** you believed, for one second, that you had been chosen.\n- **Give it away:** a soldier comes off a ship. A woman he has never seen runs toward him with open arms and calls him by another name. He doesn't correct her.\n\nNobody will know where that came from, and it will feel true, because the second in the middle is yours.\n\nThis is also a safe way to write about something that is close to you. You can put it on another continent and in another century, and still say what you wanted to say."
    },
    {
      "heading": "Put two things together that don't belong",
      "body": "One idea is often too thin. Two will rub against each other. Take a place and an event, or a person and a problem, that you have never seen in the same story.\n\n- A talent show, and a town where nobody is allowed to sing.\n- A moving company, and a ghost who is on the list of furniture.\n- A quiet librarian, and a very loud inheritance: eleven roosters.\n\nIf you have a list from the step before, close your eyes and put your finger on two lines. *We don't use that door* and *the school photograph has one child too many* are already whispering to each other.\n\nDon't worry if the result is silly. Silly ideas become serious when somebody in the story takes them seriously. The eleven roosters are funny to us. To the librarian, who has a neighbor with a new baby and a landlord who said no pets, they are the worst week of her life."
    },
    {
      "heading": "Borrow the shape of a story you love",
      "body": "\"But it's been done.\" It has. Two people who can't stand each other fall in love, a stranger comes to town, a promise turns out to be harder to keep than to make. These shapes are older than books, and nobody owns them.\n\nWhat belongs to a writer is how they filled the shape: their sentences, their characters, their world. Leave those with them and take only the bones.\n\n1. Write down a story you love in one sentence without any names. *A girl isn't allowed to go to a party. Somebody helps her, but only until midnight.*\n2. Change who it is about. *A night nurse isn't invited to her daughter's wedding.*\n3. Change what stands in the way. *She can get there, but her shift starts at midnight.*\n\nYou may still see Cinderella if you look for her. The nurse has her own reasons, though, and a different midnight. Writers call this a retelling.\n\nIf what you want is to write more about characters somebody else made, that is fan fiction. It is a good way to practice, and it is fair to say so."
    },
    {
      "heading": "When nothing comes: use a prompt",
      "body": "Some days you look around and see a table. On those days, let somebody else ask the question. A writing prompt takes away the hardest part, which is having every possibility at once.\n\nSay the prompt is: *Somebody returns a thing they borrowed twenty years ago.* Don't use the first answer. Write down three.\n\n1. A book goes back to a library. Most people will think of this one.\n2. A neighbor brings back a ladder, and there is somebody else living in the house.\n3. A woman returns a name. She has been using her sister's since they were both nineteen.\n\nThe third has the most in it, and you wouldn't have reached it without the ladder.\n\nThere is a new prompt every week on the [Writers' hub](/hub) on {{productName}}. \"Write from this prompt\" opens a new story with it, and \"Another prompt\" shows an earlier one if this week's leaves you cold. You need an account to see it, and a pencil works anywhere.\n\nYou may walk away from a prompt halfway through. If the woman with her sister's name has nothing left to do with borrowing by page two, the prompt has done its job."
    },
    {
      "heading": "Is it a story yet? Four questions",
      "body": "An idea can be beautiful and still not go anywhere. Before you start chapter one, or when you have five ideas and can't choose, ask these.\n\n- **Who is it about?** One person, even if you don't have a name.\n- **What do they want?** Something you could see them get.\n- **What makes it hard?** A person, a rule, a secret or the weather.\n- **Why today?** What is different from last week?\n\nHere is the lighthouse again.\n\n> There is a lighthouse in the middle of a forest.\n\nThat answers none of them. Now with answers:\n\n> Oda, 12, is the last person who still lights the lamp in the forest lighthouse. Her family has done it for two hundred years, and everybody laughs at them. This morning there is salt on the window.\n\nA short answer like this is called a premise. If you can answer three, start writing. The fourth often comes on page two. If you can answer only one, put the idea back on the list. It isn't bad, it is waiting for its second half.\n\nWhen two ideas are equally good, take the one you keep thinking about in the shower. You will be spending a lot of time together."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for ten \"what if\" lines and one short paragraph. Write yours first if you can. Here are the last four of somebody's ten.\n\n- What if the lost and found office had something of yours that you never lost?\n- What if one house on the street had no shadow?\n- What if your dentist hummed a song that only your family knows?\n- What if the last bus had a passenger who was always already on it?\n\n**The one that was chosen:** the lost and found office.\n\n**Who minds?** Somebody who is careful and never loses anything.\n\n> Ivo has never lost a thing in his life. He has a list. So when the lost and found office calls about a blue coat with his name sewn inside, he goes only to tell them that they are wrong. The coat is a child's size. It is still wet.\n\nThere is a person, and he wants something small: to be right. The wet coat makes that hard. We don't know why today, and that is the first thing the writer will have to find out.\n\nSome of the other three are good as well. They go back on the list."
    }
  ],
  "example": {
    "title": "The Time Machine",
    "author": "H. G. Wells",
    "text": "The whole book grows from one \"what if\": what if a man could travel to the far future and see how it turned out? Read the first chapter and look for the second question, who minds? Wells puts a few sensible men in comfortable chairs after dinner, and none of them quite believes him.",
    "link": "/s/the-time-machine-weil3p"
  },
  "tryIt": {
    "title": "Ten lines and one person",
    "text": "Look around the room you are in. Write ten lines that begin with \"what if\", each about something you can see or hear. Don't stop to judge them. If you slow down at six, keep going, because the odd ones come after that.\n\nCircle the line that you would like somebody else to finish for you. Then write three or four sentences about the person who would mind the most.\n\nIf you want to know what they do next, start a new story on {{productName}} and put those sentences in the box that asks who it is about.",
    "minutes": 10
  },
  "related": [
    "how-to-start-a-story",
    "making-characters-people-care-about",
    "beating-writers-block"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to come up with a story idea: seven ways to try today",
    "description": "How to come up with story ideas: ask what if, turn around what everybody knows, use a writing prompt and test whether your idea is a story yet.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-74: "How to end a story", from 5 March 2027.
select pg_temp.schedule_guide_text('endings-that-land', 'en', date '2027-03-05', $json${
  "title": "How to end a story",
  "summary": "Five kinds of ending, one story ended five ways and where to put the last line.",
  "subtitle": "Five kinds of ending with a classic for each, the same story ended five times, and how to know when to stop.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 5,
  "minutes": 13,
  "intro": "To end a story, go back to the question it asked at the beginning and answer it, through something your main character does. Then stop sooner than you think. The answer can be yes, no or \"not the way you hoped\".\n\nEndings feel hard because everything you wrote before is standing behind them, waiting. It helps to know that the ending is usually already in the story. You look for it more than you invent it.\n\nTo show how endings work, this guide gives away the end of seven old books. If you are in the middle of one of them, skip that paragraph and come back.",
  "steps": [
    {
      "heading": "Five kinds of story endings, with a classic for each",
      "body": "- **Closed: the question is answered.** In [*A Christmas Carol*](/s/a-christmas-carol-classic) we wonder whether Scrooge can change. He does, and we see him do it, with a turkey.\n- **Open: we have to answer it ourselves.** In [*The Time Machine*](/s/the-time-machine-weil3p) the traveler sets off once more. His friend waits three years, and \"he has never returned\". We are left with two dried flowers from the future.\n- **Full circle: back where we started.** [*The Wonderful Wizard of Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) ends on the same gray farm. The farm hasn't changed. Dorothy runs toward it.\n- **A twist: we understood it wrong.** In \"The Gift of the Magi\", in [*The Four Million*](/s/the-four-million-0nuze4) by O. Henry, a young wife sells her hair to buy her husband a chain for his watch. He has sold the watch to buy combs for her hair.\n- **Bittersweet: something is won and something is lost.** At the end of [*Anne of Green Gables*](/s/anne-of-green-gables-agiggc), Anne gives up her place at college to stay with Marilla, who is losing her sight. She is at peace, and we are happy for her with a lump in our throats.\n\nMany endings are two of these at once. The names are only useful if they give you an idea for your own."
    },
    {
      "heading": "Find the question your story asked",
      "body": "Go back to your first chapter and look for the moment when a reader starts to wonder. Write that down as one question. Then write down the smaller ones that came later.\n\nHere is Milo, 16. He secretly sold his brother's guitar, and he is trying to buy it back before his brother comes home.\n\n- **The big question:** will he tell the truth?\n- **Smaller ones:** will he get the guitar? What did his friend do with the money? Why did he sell it in the first place?\n\nYou may be surprised here. The question that seemed to be the big one, *will he get the guitar?*, turned out to be a smaller one. If we ended with Milo holding the guitar, readers would say: yes, and?\n\nThe big question must have an answer, even in an open ending, where the answer is that nobody can know. The smaller ones can be answered on the way, some of them long before the end.\n\nIf you write on {{productName}}, you can save each one while you are writing. The Story Atlas, the private plan of your story, has a page called \"Questions and ideas\". Add them as a Question, check each one off when a chapter has answered it, and before the last chapter look at what is still under \"Open\". Some of those need an answer. Others you may leave open because you want to. It is good to know which."
    },
    {
      "heading": "Let your main character cause the ending",
      "body": "Here is Milo's ending in a first draft.\n\n> The door opened. \"I know about the guitar,\" said his brother. \"The owner told me. It's all right, I'm not angry. I never liked it much.\"\n>\n> Milo was so relieved that he cried.\n\nEverything is solved, and Milo hasn't done anything. He has been afraid of one sentence for a whole story, and somebody else said it for him.\n\nSo give the sentence back to him.\n\n> The door opened. His brother put down his bag and looked at the empty stand in the corner.\n>\n> \"It's being repaired,\" Milo had practiced. It was a good sentence. It would last at least until Sunday.\n>\n> \"I sold it,\" he said.\n\nThe result could be the same. His brother may still forgive him. But now it is something Milo earned, and it cost him the good sentence.\n\nReaders feel cheated when luck arrives on the last page: a lost letter, a rich aunt, somebody who wakes up. Writers call this a deus ex machina, Latin for \"a god from a machine\". Bad luck at the end feels just as strange. If you need something to come from outside, let us see it much earlier, so that it feels like a debt being paid.\n\nThere are sad and beautiful stories where a person can't change anything. Even there, we usually watch them choose how to face it."
    },
    {
      "heading": "One story, five endings",
      "body": "If you don't know how your story ends, write several endings, two or three lines each. It is quicker than thinking about it. Here is Milo five times.\n\n- **Closed.** His brother doesn't speak to him for a week. On the eighth day he puts his shoes next to Milo's again.\n- **Open.** \"I sold it,\" said Milo. His brother picked up his bag. Then he put it down again, and Milo couldn't tell what that meant.\n- **Full circle.** At six in the morning Milo leans his bike against the shop window. Somebody has put a drum in it.\n- **A twist.** \"I know,\" said his brother. \"I asked her to put it in the window. I wanted to see how long you'd take.\"\n- **Bittersweet.** They play together that night, his brother on a borrowed guitar. In the morning there is a note. He has taken the earlier train.\n\nRead your own aloud and notice what your body does. One of them will make you go quiet, or annoy you because it is right.\n\nIt isn't always the happy one. It isn't always the sad one either. A sad ending isn't more serious, and a happy one isn't childish. The question is whether these people, after everything we have seen them do, would end up here."
    },
    {
      "heading": "A twist ending has to be fair",
      "body": "A good twist surprises us for a second and then feels as if it had been there the whole time. We want to go back and look.\n\nThe twist above only works if we have already seen a few odd things.\n\n- The owner cleaned the guitar and put it in the middle of the window.\n- She never said a price until he asked.\n- She once said, \"He's got patience, your brother\", and we thought nothing of it.\n\nEach of those looked like something else when we read it. That is how you hide a clue: give it another job. If a clue is only a clue, people notice it.\n\nTo test your twist, tell it to a friend in this form: *You think that..., but in fact..., and you could have known because...* If the third part is empty, go back and plant two or three small things. This is called foreshadowing.\n\nAnd if the twist takes something away from the story, for example \"it was all a dream\", ask what the reader gets in return. We have given you our evening."
    },
    {
      "heading": "Open endings: leave a door open, on purpose",
      "body": "An open ending isn't an ending that is missing. The reader should know what the question is, and have enough to answer it in more than one way.\n\nCharles Dickens wrote two endings for [*Great Expectations*](/s/great-expectations-c617c7). In the first, Pip and Estella meet for a moment on a street, and part for good. A friend thought this was too sad, so Dickens wrote another. Now they leave a ruined garden hand in hand, and Pip says: \"I saw no shadow of another parting from her.\" It sounds happy. But he only says what he *saw*, and Pip has been wrong about her all his life. People still argue about it.\n\nThe door is open, and we know exactly which room we are looking into.\n\nIf your readers finish and say \"I wonder if she went\", that is an open ending. If they say \"I think a page is missing\", something else is open. Ask one of them to tell you what the last scene was about, and you will hear which it is."
    },
    {
      "heading": "Bring something back from the beginning",
      "body": "A picture from the first pages can come back at the end and mean something new. It gives readers the feeling of a circle closing, without anybody explaining it.\n\nLook at your first chapter and make a list of the things in it. For Milo:\n\n- a bike\n- a bag of warm bread\n- an empty guitar stand\n- a brother's shoes by the door\n\nNow ask which of them would look different after what has happened.\n\n> **At the beginning:** Milo had moved the empty stand behind the curtain, where nobody would ask about it.\n>\n> **At the end:** Milo took the stand out from behind the curtain and put it back in the corner. It was still empty. It looked better there.\n\nNo one has said that he has stopped hiding. We saw it.\n\nIt works best with one thing. If the bike, the bread and the shoes come back as well, readers start to see the writer arranging the furniture. And if nothing in your beginning is any use, you are allowed to go back and put something there. Nobody will know in which order you did it."
    },
    {
      "heading": "Know when to stop",
      "body": "After the hardest moment, most stories need a little time to land. Somebody makes tea. We see what the new normal looks like. Writers call this the falling action, and the last bit of it the resolution. It is often shorter than we expect.\n\nMany first drafts go past the ending and keep walking. Here is a last page.\n\n> Milo put the stand back in the corner. It was still empty. It looked better there.\n>\n> He had learned that honesty was the most important thing. From that day on he never lied to his brother again, and they were closer than ever.\n\nCover the second paragraph with your hand. The story is over, and it is better. The first paragraph trusts us. The second one takes us by the arm and explains the picture.\n\nTry this with your own: take away the last paragraph, then the one before it, and stop when it starts to hurt. Put that one back.\n\nLong stories can take longer to say goodbye, especially if readers have lived with your people for forty chapters. Then we do want to know who got the dog. A short last chapter set later, sometimes years later, is called an epilogue."
    },
    {
      "heading": "How to write the last line",
      "body": "A last line has one job, which is to be the place where we stop. It doesn't need to be wise. Here are some ways it can sound.\n\n- **Somebody speaks.** Dorothy ends with: \"I'm so glad to be at home again!\"\n- **Something small happens.** He put his shoes next to Milo's.\n- **We look away.** *Frankenstein* closes on the creature, carried off by the sea, \"lost in darkness and distance\".\n- **We look ahead.** Outside, the first delivery bikes were already on the road.\n\nRead your last three lines aloud. Where does your voice go down by itself? That is often the real last line, and what comes after it can go.\n\nIf you write your story chapter by chapter, tell readers that this is the last one. They will read it differently, and they will want to say something to you at the end.\n\nThen leave it alone for a week before you change it. On the day you finish, every ending looks either perfect or terrible."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to end a story in two ways. Write yours first if you can. In this one, Ivo has been called by the lost and found office about a child's coat with his name in it, and he is sure that he has never lost anything.\n\n**He gets what he wants.**\n\n> \"You see?\" said Ivo. \"It's a child's. It can't be mine.\" The clerk crossed out his name. He was right, and he walked home without a coat, in the rain.\n\n**He doesn't.**\n\n> Ivo put his hand in the pocket. There was a tram ticket, and a shell. He stood there for some time. \"I'm sorry I'm late,\" he said.\n\n**Which question do they answer?** At the beginning he believes he has never lost anything. In the first he goes on believing it, and we know better. In the second he remembers.\n\n**Which is truer?** Both could be. The first is colder and a bit funny. The second changes everything we thought about his careful lists. If the story has been gentle with him so far, the second will feel right. If it has been laughing at him, the first will.\n\nThe tram ticket and the shell now have to appear somewhere earlier. That is Monday's work."
    }
  ],
  "example": {
    "title": "Anne of Green Gables",
    "author": "L. M. Montgomery",
    "text": "Read the last chapter, \"The Bend in the Road\". Anne loses something she worked for, and she chooses it herself. Look at the final page: the window, the wind in the cherry trees, the light at her friend's house. You have seen each of them before. Notice how little is explained, and what you feel anyway.",
    "link": "/s/anne-of-green-gables-agiggc"
  },
  "tryIt": {
    "title": "Two endings",
    "text": "Take a story of your own, finished or not. Write down the question it asks at the beginning.\n\nThen write two endings, three or four lines each. In one, your main character gets what they want. In the other, they don't. In both, let them do something, even if it is only one sentence or one step.\n\nRead them aloud. Keep the one that feels truer, which may not be the one that feels nicer. Save the other one. You can keep both as drafts on {{productName}} until you are sure.",
    "minutes": 15
  },
  "related": [
    "story-structure-in-three-parts",
    "hooks-at-the-end-of-a-chapter",
    "editing-your-own-draft"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to end a story: five kinds of endings, with examples",
    "description": "How to end a story: five kinds of story endings with a classic example for each, how to write a fair twist and how to know when to stop.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-75: "How to write a chapter: length, shape and where to cut", from 12 March 2027.
select pg_temp.schedule_guide_text('writing-in-chapters', 'en', date '2027-03-12', $json${
  "title": "How to write a chapter: length, shape and where to cut",
  "summary": "Chapter lengths from famous books, one change for each chapter and a rhythm you can keep.",
  "subtitle": "How long a chapter should be, how four famous chapters are built, where to cut a scene and how to publish week by week.",
  "area": "serial-writing",
  "level": "first_steps",
  "order": 1,
  "minutes": 12,
  "intro": "A chapter is a piece of story in which one thing changes. For a story that people read online, 1,500 to 3,000 words is a comfortable length. It begins close to the change, and it ends when the change has happened and a new question is open.\n\nChapters also give readers a place to rest, and a reason to come back. If you publish one at a time, each chapter has to be worth the wait on its own, even if it is only a small step in a long story.\n\nBelow are real chapter lengths from books you know, a look inside four chapters by Charles Dickens and a way to find the right place to cut your own.",
  "steps": [
    {
      "heading": "How long should a chapter be?",
      "body": "We counted the words in four classics. The first number is the length of a typical chapter, and then come the shortest and the longest.\n\n- [*Treasure Island*](/s/treasure-island-tiquoi): about 2,000 words. From 1,500 to 2,900.\n- [*The Wonderful Wizard of Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): about 1,500 words. From 900 to 3,700, and then a last chapter that is shorter than this step.\n- [*Anne of Green Gables*](/s/anne-of-green-gables-agiggc): about 2,500 words. From 1,200 to 5,300.\n- [*Great Expectations*](/s/great-expectations-c617c7): about 2,900 words. From 800 to 5,700.\n\nTwo things stand out. The typical chapter is shorter than most people guess. And in each book the longest chapter is about twice as long as the shortest, or much more, because the writer stopped when the chapter was finished.\n\nSo choose a length that you can write in the time you have, and treat it as a habit. Readers get used to it as well. If your chapters are usually ten minutes long, one that takes two minutes will feel like a door slamming. That can be very useful, once.\n\nIn the editor on {{productName}}, \"Plan for this chapter\" has a box for a word target. Put in your usual number, and you can see how many words you have against it. It is there to tell you where you are. If the chapter is finished at 1,100, it is finished.\n\n**How many chapters should a book have?** As many as it has changes. The four books above have 34, 24, 38 and 59."
    },
    {
      "heading": "Look inside four chapters: Great Expectations",
      "body": "Dickens published *Great Expectations* in a weekly magazine, so readers had to wait seven days to go on. Look at what the first four chapters do.\n\n1. **Pip, a small boy, meets an escaped prisoner in a graveyard.** The man tells him to bring a file and some food, or something terrible will happen. *New question: will he do it?*\n2. **Pip goes home to his sister, who is frightening too.** At dawn he steals the food. *New question: will he be caught?*\n3. **He takes it to the prisoner.** He sees how hungry the man is and feels sorry for him. As Pip leaves, he can still hear the file. *New question: who is this man?*\n4. **Christmas dinner.** The guests are about to eat the pie that Pip has stolen. He runs for the door, and there are soldiers outside, holding handcuffs. *New question: are they for him?*\n\nEach chapter answers the question before it and opens a new one. Each happens in one place, more or less, and has its own mood. And in each, Pip is a little deeper in trouble than he was.\n\nIt is one long story, and you could also tell somebody chapter four on its own at dinner. That is a good sign in a chapter."
    },
    {
      "heading": "Give each chapter one change",
      "body": "To see whether a chapter does something, finish two sentences about it.\n\n- At the start, she still...\n- At the end, she no longer...\n\nHere they are for a chapter in which Ada, who repairs watches, shows her mother the watch that was buried with her grandfather.\n\n- **At the start,** Ada still thinks that her mother doesn't know.\n- **At the end,** she no longer does.\n\nIf you can't finish the second sentence, nothing has changed yet. You may have a lovely description of the shop, which could move into a chapter where something happens. Or the change is there and hiding, because you were being polite. Let her mother say the thing.\n\nThe change can be tiny. Somebody trusts a person a little less. Somebody finds out that the last bus has gone. Somebody laughs for the first time since March.\n\nIf you have three changes in one chapter, you probably have three chapters. That is good news."
    },
    {
      "heading": "Plan a few chapters ahead, one line each",
      "body": "You don't need to know the whole book. Knowing the next three or four chapters is enough to stop you from walking in circles. Write one line for each: what changes, and what we ask next.\n\n1. The boy leaves the watch with Ada. *How did he get it?*\n2. Ada shows it to her mother, who already knew it was gone. *Since when?*\n3. The boy comes back, and Ada follows him. *Where does he live?*\n4. He lives in the house where her grandfather was born. *Who else lives there?*\n\nRead only the questions, from top to bottom. They should pull you along. If two of them are the same question, one chapter may be standing still.\n\nSome writers would hate this list. They like to find out what happens at the same moment as the reader. If you are one of them, write the line after the chapter, not before. In ten chapters you will be glad to have it, because by then nobody can remember what was in chapter three, including the person who wrote it."
    },
    {
      "heading": "Start the chapter late",
      "body": "Between chapters, time can pass for free. You don't have to show the journey, the night or the breakfast.\n\n**The chapter before ended with:** Ada put the watch in her pocket and went upstairs to find her mother.\n\n**A slow start:**\n\n> The stairs were old and narrow. Ada went up slowly, thinking about what to say. The kitchen door was open. Her mother was at the table, reading the newspaper. \"Hello,\" said Ada. \"Hello,\" said her mother.\n\n**A later start:**\n\n> \"Put it away,\" said her mother, without looking up from the newspaper. \"Before I have to see it.\"\n\nWe skipped the stairs, and we got a question for free. How does she know?\n\nTry deleting your first paragraph, and then your second. Stop when something would really be missing. Then make sure that a reader can tell, within a few lines, who is there, where they are and roughly when. One detail for each is plenty.\n\nA slow opening is fine when slowness is the point. If your character is afraid of what is at the top of the stairs, give us every step."
    },
    {
      "heading": "Find the place to cut",
      "body": "If a chapter has grown too long, you can often make two. Look for the moment when one question has been answered and the next one has just appeared.\n\nHere is a long scene in short lines.\n\n1. Ada puts the watch on the table.\n2. Her mother tells her to put it away.\n3. They argue.\n4. Her mother says that the grave was opened in April.\n5. Ada asks who knows.\n6. Her mother gives her a letter.\n7. Ada reads it. It is from the boy's grandmother.\n\nWhere would you stop? After line 3, we have only had an argument. After line 7, everything has been told and we could go to bed. After line 4, one question is answered (she knew) and a much bigger one is open. And after line 6 there is a letter that nobody has read yet.\n\nBoth 4 and 6 are good. Line 4 is a shock. A chapter that stops on a shock like this ends on a cliffhanger. Line 6 is quieter and gives us something to hold. Choose the one that fits what the next chapter begins with.\n\nThe second half now needs its own small shape. It begins with an unread letter, so it already has one."
    },
    {
      "heading": "Pacing: change the mood from one chapter to the next",
      "body": "Five frightening chapters in a row are less frightening than two. We get used to anything. After a chapter with a lot of noise, a quiet one gives readers time to feel what happened, and the next noise is louder.\n\nPut one word next to each chapter in your list and read them.\n\n- *chase, chase, argument, chase* can be tiring.\n- *chase, soup, argument, silence* has air in it.\n\nQuiet chapters need a change too. In the soup chapter, somebody could notice that one of them isn't eating.\n\nYou can also change the length, the place, the time of day or who is telling us. If each chapter begins with waking up and ends with going to sleep, move one of them to the middle of the night.\n\nNone of this has to be planned. When you have five or six chapters, look back at them and see what the pattern is. You may like it exactly as it is."
    },
    {
      "heading": "Help readers who have been away for a week",
      "body": "Somebody who reads your chapter on Friday has had a whole week since the last one. They have forgotten the name of the aunt.\n\nA summary at the top is one way: *Previously, Ada discovered...* It works, and some readers like it. You can also slip the reminder into the scene, where it does a second job.\n\n> Ada turned the watch over. The scratch was still beside the six, where she had put it herself, and that was still impossible.\n\nIn one line we remember the watch, that it was her grandfather's and that it shouldn't be here. We also see that she has been checking.\n\nA few other things help.\n\n- Use a name early, and say who it is: \"her aunt Lena\", once.\n- Begin with the thing that we were worried about last time.\n- Keep new people for the second half of the chapter.\n\nSomebody else will find your story in a year and read twelve chapters in one evening. For them, short reminders inside the scene are easier to live with than a summary on top of each chapter."
    },
    {
      "heading": "How often should you publish a chapter?",
      "body": "Choose a rhythm you can keep. A story published in parts is called a serial, and readers come back to one more easily when they know when to come. Once a week is common. Every second Sunday is just as good if you can keep it, and much better than daily for eight days followed by nothing until spring.\n\nBefore you publish chapter one, try to have two or three more finished. Then a cold, an exam or a bad week doesn't show. On {{productName}} you can schedule a chapter for a day and time that you choose, so it goes out while you are doing something else.\n\nIf you need a break, tell people. \"Back on the 14th\" is kinder than silence, and most readers will wait for a story they like.\n\nAnd you don't owe anyone a weekly chapter. If a rhythm makes you dread your own story, slow down, or finish the whole thing first and publish it afterward. Plenty of good books were written by people who told nobody until the end."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to split one scene into two chapters. Do yours first if you can. In this scene, Nadia goes to the drummer's house because he hasn't answered his phone, and their first concert is on Saturday.\n\n**The scene in lines:** she rings the bell. His mother opens and asks if he is with her. Nadia lies and says yes. In his room, the drumsticks are gone. Under the bed is a train ticket for the wrong town. She calls Jo.\n\n**The cut:** after the lie.\n\n> \"Thank goodness,\" said his mother. \"Is he with you?\"\n>\n> \"Yes,\" said Nadia.\n\n**Why there?** One question is answered: he isn't at home. A bigger one is open, and Nadia has made it worse herself. If we had stopped at the train ticket, we would have had a clue. Here we have a clue and a guilty conscience.\n\n**How the next chapter starts:**\n\n> His room smelled of oranges. \"He asked me to pick up his jacket,\" Nadia called down the stairs. It was the third thing she had made up in five minutes, and she was getting better at it.\n\nThe walk up the stairs is gone. Nobody will miss it."
    }
  ],
  "example": {
    "title": "Great Expectations",
    "author": "Charles Dickens",
    "text": "Read chapters one to four, which take about forty-five minutes. After each one, close the book and say in one sentence what has changed, and in one question what you want to know. Then compare the last lines of chapter one and chapter four. One lets Pip run home. The other catches him at the door.",
    "link": "/s/great-expectations-c617c7"
  },
  "tryIt": {
    "title": "One scene, two chapters",
    "text": "Take a scene you have written. If you don't have one, use two people who are waiting for a third.\n\nWrite down what happens in five to eight short lines. Mark each line that answers a question, and each line that opens one. Cut where the two meet.\n\nThen write the last three lines of the first chapter and the first three lines of the second. Skip whatever happens in between.\n\nIf you have the scene in a draft on {{productName}}, make the second half a new chapter and read them both in Preview.",
    "minutes": 15
  },
  "related": [
    "hooks-at-the-end-of-a-chapter",
    "your-first-chapter",
    "keeping-a-writing-habit"
  ],
  "author": "robert",
  "picks": [
    "guides_home"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How long should a chapter be, and how do you write one?",
    "description": "How long a chapter should be, with word counts from four classics, how to give each one a change, where to cut and how to publish every week.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-76: "How to end a chapter: hooks and cliffhangers", from 19 March 2027.
select pg_temp.schedule_guide_text('hooks-at-the-end-of-a-chapter', 'en', date '2027-03-19', $json${
  "title": "How to end a chapter: hooks and cliffhangers",
  "summary": "Seven real last lines, what each one makes us ask and how to write one of your own.",
  "subtitle": "Last lines from Treasure Island, Dracula, Great Expectations and Anne of Green Gables, and one chapter ended six ways.",
  "area": "serial-writing",
  "level": "going_further",
  "order": 2,
  "minutes": 12,
  "intro": "A hook at the end of a chapter is anything that makes a reader want the next one. A cliffhanger is the loudest kind: the chapter stops in the middle of danger or shock, before we know how it turns out. There are quieter hooks, and most good stories use more of those.\n\nTo write one, find the question that your reader is asking in the last scene, and stop before you answer it.\n\nIt isn't a trick, as long as you mean it. You are telling the reader that something is about to happen, and then you have to make it happen.",
  "steps": [
    {
      "heading": "Seven chapter endings from famous books",
      "body": "These are real last lines. They give away small parts of each story.\n\n- **An arrival.** Pip runs for the door and finds soldiers with handcuffs. \"Here you are, look sharp, come on!\" ([*Great Expectations*](/s/great-expectations-c617c7), chapter 4)\n- **A secret overheard.** \"From these dozen words I understood that the lives of all the honest men aboard depended upon me alone.\" ([*Treasure Island*](/s/treasure-island-tiquoi), chapter 10)\n- **A loss.** \"The seven hundred thousand pounds were gone!\" (*Treasure Island*, chapter 32)\n- **A thing understood.** \"The castle is a veritable prison, and I am a prisoner!\" ([*Dracula*](/s/dracula-8yjv39), chapter 2)\n- **A promise.** \"We sail tomorrow!\" (*Treasure Island*, chapter 7)\n- **A sound.** \"I stopped in the mist to listen, and the file was still going.\" (*Great Expectations*, chapter 3)\n- **A feeling.** \"A lonely, heart-hungry, friendless child cried herself to sleep.\" ([*Anne of Green Gables*](/s/anne-of-green-gables-agiggc), chapter 3)\n\nOnly two or three of these are cliffhangers. Nobody is in danger when Anne cries herself to sleep, and we still can't leave her there."
    },
    {
      "heading": "Why a hook works",
      "body": "People don't like to leave something unfinished. If a friend says \"you'll never guess who I saw\" and then goes to the bathroom, you will wait outside the door. In a story, that waiting is called suspense.\n\nFor that to happen, two things have to be true.\n\n- **We know enough to care.** \"Suddenly a shot rang out\" does nothing if we don't know who could be hit.\n- **We know what the question is.** A strange fog is a mood. A strange fog on the morning when the boat has to leave is a question.\n\nHere is a hook that has neither.\n\n> And then he saw something that would change everything.\n\nThe writer is holding a hand over the good part and telling us that it is good. Take the hand away.\n\n> The envelope had been opened, and closed again with a sticker of a whale.\n\nWe know that sticker, if we have met it before. Now we have something to think about until Friday."
    },
    {
      "heading": "One chapter, six hooks",
      "body": "In this chapter, Milo learns that the guitar he wants to buy back has been sold, and that the buyer knew about the sticker on it. Only his brother knows about the sticker. Here are six places to stop.\n\n- **A shock.** \"He knew about the whale,\" said the owner.\n- **A choice.** There were two trains home from the city, and Milo could still meet the second one. Or he could be out.\n- **An arrival.** When he turned into his street, the light in his brother's room was on.\n- **A promise.** \"He said to tell you he'd wait,\" said the owner. \"He didn't say where.\"\n- **A small thing that is wrong.** The spare key wasn't under the pot.\n- **A feeling.** He delivered the last of the bread. At every door he said good morning, and at every door they said what a good boy he was.\n\nThey all come from the same events. What changes is the question we take with us. After the choice, we ask what he will do. After the spare key, we ask who is inside. After the bread, we ask how long he can stand it.\n\nFor your own chapter, write three. The first is usually the shock. The one you nearly didn't write down may be better."
    },
    {
      "heading": "Stop one step earlier",
      "body": "You may already have a hook. It is hiding a few lines before the end, with a tidy little finish on top of it.\n\n> \"He knew about the whale,\" said the owner.\n>\n> Milo thanked her and walked out. He was very surprised. He rode home, had dinner and went to bed, but he couldn't sleep for a long time. He wondered what would happen tomorrow.\n\nEverything after the first line lets the air out. We go to bed with him, and we can sleep even if he can't.\n\nTry this. Put your finger on the last sentence and move up, one sentence at a time. At each one, ask: *if it stopped here, what would I want to know?* Stop at the place where the answer is clearest.\n\nA plan of the chapter shows you the same thing from further away. In the editor on {{productName}}, \"Plan for this chapter\" has a list of \"Scenes\". Write yours down, for example *the shop*, *the owner tells him*, *the light in the window*, *his brother*. End the chapter before the last scene, and open the next chapter with it. You haven't lost anything. You have only moved the door."
    },
    {
      "heading": "Answer the question soon, and let the answer cost something",
      "body": "A hook is a small debt. If the next chapter begins with \"it was only the cat\", you have paid with false money, and next time the reader won't lend you any.\n\nLook at what Dickens does with the soldiers. Pip thinks that they have come for him. On the next page we learn why they are there: they need the blacksmith to repair the handcuffs. So it isn't about Pip at all, and we breathe out. Then we hear who they are looking for. It is the man Pip has fed, and now Pip has to walk with the soldiers to find him.\n\nThe answer was *no, but it's worse*. That is one of the best answers there is. Here are the others.\n\n- **Yes.** The light is on because his brother is home.\n- **Yes, and...** He is home, and he isn't alone.\n- **No, but...** It is only his mother, but she is holding the empty guitar case.\n\nA plain *no* closes the subject. If you find one at the start of your next chapter, see if you can add a *but*."
    },
    {
      "heading": "Use cliffhangers sparingly",
      "body": "If each chapter ends with somebody hanging from something, readers stop worrying. They have learned that you always pull people up again.\n\nMix them. After a loud ending, try a quiet one, and let a chapter close properly now and then. Readers of a long story like to be put down gently sometimes, especially after something sad.\n\nMake a list of how your last five chapters ended, one word each.\n\n- *shock, shock, shock, arrival, shock* gets tiring.\n- *promise, shock, feeling, small thing, choice* keeps us guessing about the way you end chapters, too.\n\nWhat happens in between matters more. A chapter that bores us for ten pages and then ends on a scream doesn't bring anybody back. A chapter that we loved can end with two people doing the dishes.\n\nSome great books hardly use hooks at all. People read on because they like the company."
    },
    {
      "heading": "Hooks when you publish week by week",
      "body": "If your chapters come out one at a time, your last line has to last for days. A few things change.\n\n- **Choose a question that people can talk about.** \"Who has the spare key?\" makes readers guess in the comments. \"Will he fall?\" doesn't, because we all know that he won't.\n- **Don't stop in the middle of a sentence.** It is funny once, and only in a book where you can turn the page.\n- **Say when the next one comes,** if you know. Waiting is easier with a date.\n- **Take care with the last chapter before a break.** If you are going to be away for a month, close something. Leave the big question open and give us an answer to a smaller one.\n\nAnd be fair about fear. If a chapter ends with somebody in real danger, think about who is reading it at eleven at night. The right rating and content labels help people choose, and then you can be as frightening as your story needs."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for three last lines for one chapter. Write yours first if you can. In this one, Ada has shown her mother the watch that was buried with her grandfather. Her mother has just said that the grave was opened in April.\n\n**A reveal**\n\n> \"Who told you?\" asked Ada.\n>\n> \"Nobody told me,\" said her mother. \"I was there.\"\n\n**A choice**\n\n> Her mother held out a letter. \"You can read it,\" she said, \"or you can go on liking him.\"\n\n**A quiet change**\n\n> Her mother went back to her newspaper. After a while Ada saw that she was holding it upside down.\n\n**Which one?** The first is the strongest shock, and the writer now needs a very good reason for a mother to be in a graveyard in April. The second gives Ada something to do, so the next chapter begins by itself. The third is the smallest, and it could follow either of the others.\n\nThe writer took the second and used the newspaper earlier in the scene. A line that you don't use at the end often finds a good place somewhere else."
    }
  ],
  "example": {
    "title": "Dracula",
    "author": "Bram Stoker",
    "text": "Read the first two chapters with a pencil. Chapter one ends in front of a dark castle, and chapter two ends with the discovery that every door is locked. Write down the question at each stop. Then look at how much of chapter two is polite conversation, and why it still makes you want to look behind you.",
    "link": "/s/dracula-8yjv39"
  },
  "tryIt": {
    "title": "Three last lines",
    "text": "Take a chapter you have written, or one you are about to write. Write three last lines for it:\n\n- a reveal: one new fact that changes what we thought\n- a choice: somebody has to decide, and we stop before they do\n- a quiet change: something small that isn't as it was\n\nUnder each, write the question that a reader would take away. Then write the first line of the next chapter for the one you like best. If that line comes easily, you have found your hook.\n\nKeep the other two with the chapter's plan on {{productName}}. They may fit a later chapter.",
    "minutes": 10
  },
  "related": [
    "writing-in-chapters",
    "your-first-chapter",
    "endings-that-land"
  ],
  "author": "robert",
  "picks": [
    "home"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to end a chapter: hooks and cliffhangers, with examples",
    "description": "How to end a chapter with a hook or a cliffhanger: seven last lines from famous books, one chapter ended six ways and an exercise to try.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-77: "Point of view: how to choose who tells the story", from 26 March 2027.
select pg_temp.schedule_guide_text('point-of-view', 'en', date '2027-03-26', $json${
  "title": "Point of view: how to choose who tells the story",
  "summary": "One short scene told in first person, second person, close third and by a narrator who knows everything.",
  "subtitle": "The same scene told four ways, what each point of view can and can't do, and how to change it without losing readers.",
  "area": "scenes-and-structure",
  "level": "going_further",
  "order": 3,
  "minutes": 13,
  "intro": "Point of view, or POV, is whose eyes we see the story through. In first person, a character tells it: *I opened the door.* In second person, the reader is the character: *you open the door*. In third person, a narrator tells it: *she opened the door*. That narrator can stay close to one person or know everything about everybody.\n\nThe choice decides what readers can know, what you can hide and how near we stand. The same argument in a kitchen becomes two different stories, depending on whose side of the table we sit.\n\nThe quickest way to choose is to write one short scene more than once. Here is one, told four ways.",
  "steps": [
    {
      "heading": "First person point of view: \"I\"",
      "body": "Milo, 16, is in a shop where his brother's guitar is for sale. He sold it himself, and he doesn't want the owner to know him. Here he tells it.\n\n> I picked up a lamp, because people who are only looking pick up lamps. She watched me do it. I think I was quite convincing until I noticed that it had no plug.\n>\n> \"How much is the guitar?\" I said. \"Just out of interest.\"\n\n**What you get.** A voice. We hear how he thinks, and we like him because he isn't as clever as he hopes.\n\n**What you give up.** Everything that he doesn't see or know. We can't find out what the owner thinks unless she shows it. And if he describes his own brown eyes, it sounds odd, because nobody thinks about their eyes while holding a lamp.\n\n**What you can play with.** He can be wrong, and he can lie to us. A narrator we can't quite believe is called an unreliable narrator. When Milo says \"just out of interest\", we already know that we should be careful with him.\n\nTry first person when the way somebody tells the story is half of the pleasure."
    },
    {
      "heading": "Third person limited: \"he\" or \"she\", from one head",
      "body": "Now a narrator tells it, but stays right behind Milo. This is third person limited, which many writers call close third.\n\n> Milo picked up a lamp. That was what people did when they were only looking. The owner went on reading, or she went on holding her newspaper. It had no plug, he noticed. The lamp.\n>\n> \"How much is the guitar?\" he said. \"Just out of interest.\"\n\nRead the second sentence again. Nobody says \"Milo thought\". The narrator has simply borrowed his way of thinking for a moment. This is called free indirect style, and it is what makes close third feel almost as near as \"I\".\n\n**What you get.** You are near one person, and you can still use words that he wouldn't use.\n\n**What you give up.** Other people's thoughts. If Milo can't know it, we can't either.\n\n**Small slips to look for.** *Milo went red* is one: he can feel his face get hot, but he can't see the color. *Behind him, the owner smiled* is another. He has his back to her.\n\nMany novels today use close third. If you don't know what to choose, begin here. It forgives a lot."
    },
    {
      "heading": "Third person omniscient: a narrator who knows everything",
      "body": "This one stands above the shop and sees both of them. It is called an omniscient narrator, and omniscient means \"all-knowing\".\n\n> The boy with the lamp believed that he looked like a customer. The owner believed that he was about to steal something. They were both honest people, and in the next ten minutes they would tell each other four lies.\n\n**What you get.** You can go anywhere, tell us what will happen on Friday and be funny about it. We know more than the people in the scene, and we watch them walk toward it.\n\n**What you give up.** Some closeness. We look at Milo more than we feel with him.\n\nJane Austen does this in [*Pride and Prejudice*](/s/pride-and-prejudice-6jefuv). Elizabeth is busy watching her sister and Mr. Bingley, and the narrator tells us that she \"was far from suspecting that she was herself becoming an object of some interest in the eyes of his friend\". For a long time after that, we know something that Elizabeth doesn't.\n\nThis narrator needs a voice of its own. If it knows everything and sounds like nobody, it can feel like a report. If you enjoy talking to your reader, you may love it."
    },
    {
      "heading": "Second person: \"you\"",
      "body": "In second person, the reader is put in the shop.\n\n> You pick up a lamp. You have never wanted a lamp in your life. She is watching you over the newspaper, and you hear yourself ask what the guitar costs, just out of interest.\n\n**What you get.** It is immediate and a little uncomfortable, as if somebody were telling you what you did in a dream.\n\n**What you give up.** Patience. Some readers answer back: *no, I don't.* It is easier to enjoy for three pages than for three hundred.\n\nIt works well for a short story, a poem or a chapter that should feel different from the others. It is also the usual voice of games and of stories in which the reader chooses what happens next.\n\nSometimes \"you\" isn't the reader at all. *You left your coat here* is somebody talking to a person who is gone. That is really first person, with the \"I\" standing in the shadow, and it can be very strong."
    },
    {
      "heading": "How to choose a point of view",
      "body": "Ask these, and see whether the answers point the same way.\n\n- **Who has the most to lose?** That person usually gives us the best seat.\n- **Who doesn't know the secret?** If your story has one, and the narrator knows it, you will have to explain why they don't tell us.\n- **Who is present for the important scenes?** If your narrator hears about everything by phone, look for somebody else.\n- **Whose voice would you like to listen to for a year?**\n\nFor Milo's story, there are three candidates. Milo has the most to lose. His brother knows too much, because he bought the guitar himself. The shop owner sees only two scenes, and she has the best jokes.\n\nThat suggests Milo, in first person or close third. But try the owner for a page, too. A story about a guilty boy, told by a woman who sees through him from the first minute, is a different story, and it might be the one that nobody else would write."
    },
    {
      "heading": "Test it: write the same moment twice",
      "body": "Here is the same minute from the owner's side.\n\n> He came in on Tuesdays, when it was quiet. He always picked up the lamp. She had thought about putting a plug on it, to be kind.\n>\n> \"How much is the guitar?\" he said. \"Just out of interest.\"\n>\n> Three weeks ago, the same boy had stood on the same spot and counted his money twice. He hadn't looked happy then, either.\n\nNow put the two next to each other.\n\n- **From Milo's side** we have a joke and some tension. Will she recognize him?\n- **From her side** there is no tension about that at all. She has known him from the start. What we have is something gentler, and a new question: why is she waiting for him to say it?\n\nWhen you have two versions, look at what each one can't show. Sometimes the thing that is missing is exactly what makes the story work. If you want readers to worry with Milo, they shouldn't know that she is kind. If you want them to feel sorry for him, let them see him through her."
    },
    {
      "heading": "Changing point of view without losing anyone",
      "body": "You can have more than one narrator. This is called multiple points of view. Robert Louis Stevenson lets Jim tell [*Treasure Island*](/s/treasure-island-tiquoi). Then Jim runs off into the island alone, and something important happens on the ship. So for three chapters the doctor takes over, and each of them says so in its title: \"Narrative Continued by the Doctor\". Then Jim comes back.\n\nHe changed because he had a reason, he did it between chapters, and he told us at once.\n\nWhat confuses readers is moving in the middle of a scene.\n\n> Milo hoped that she hadn't recognized him. She had, of course, and she felt sorry for him. He wondered if she had seen his hands shake. She thought that he looked cold.\n\nThis is called head-hopping. We are never in one place long enough to feel anything. Choose one of them for the scene. If you need the other, start a new scene or a new chapter, and use a name and a thought in the first line so we know where we are.\n\nThe narrator who knows everything may move between people, because it is a third person looking at both. It works when we can feel that somebody is leading us."
    },
    {
      "heading": "See who tells what",
      "body": "If your story has two or more viewpoints, make a list: one line for each chapter, with the name of the person who tells it. You will see patterns that you didn't plan.\n\n- One person tells seven chapters in a row, and then we meet the other again as a stranger.\n- Somebody tells a single chapter and is never heard from again.\n- The chapter with the big secret is told by the only person who could give it away.\n\nNone of these is wrong. Each is worth a second look.\n\nOn {{productName}} you can do this in the Story Atlas, the private plan that comes with every story. In the plan for each chapter, choose who has the point of view. Then open Storyline and choose \"Point of view\". Each character gets a lane, with their chapters in book order. If one lane has a single chapter in it, ask what that chapter would lose if somebody else told it.\n\nWith one narrator you don't need any of this, and one narrator is plenty for most stories."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for one moment from two sides. Write yours first if you can. Here, a boy is moving out of his aunt's apartment.\n\n**First person, the boy**\n\n> I carried the last box down by myself. My aunt stood in the doorway and told me about the parking rules. I don't have a car. I said thank you, and she said that the light in the stairs goes off after two minutes.\n\n**Close third, the aunt**\n\n> There had to be something else. She had told him about the parking and the light. If she thought of one more thing, he would have to stand there and listen to it. \"The door sticks,\" she said, \"in winter.\" He knew that. He had lived here for six years.\n\n**What can't the first one show?** That she is trying to keep him there. The boy only thinks that she is being strange.\n\n**What can't the second one show?** Whether he has noticed.\n\nIf the story is about a boy who finds out later how much he was loved, the first is better, because he has to be able to miss it. If it is about letting somebody go, it belongs to the aunt."
    }
  ],
  "example": {
    "title": "Pride and Prejudice",
    "author": "Jane Austen",
    "text": "Read chapters one to six. Notice when the narrator tells you something that no one in the room knows, and when you are looking through Elizabeth's eyes. The move is so smooth that you may have to go back to find it. Ask what you would have believed about Mr. Darcy if she had told the whole story herself.",
    "link": "/s/pride-and-prejudice-6jefuv"
  },
  "tryIt": {
    "title": "One moment, two sides",
    "text": "Choose a small moment with two people in it: a goodbye, a present that isn't quite right, a bill in a café.\n\nWrite it twice, about 80 words each time. First let one of them tell it with \"I\". Then write it in close third from the other one.\n\nUnder each, write one thing that this version can't show. Decide which of the two missing things your story should keep hidden, and you have your point of view.\n\nIf you want to go on, start a story on {{productName}} with the version you chose.",
    "minutes": 15
  },
  "related": [
    "show-and-tell",
    "making-characters-people-care-about",
    "writing-dialogue"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "Point of view in writing: first, second or third person?",
    "description": "First, second or third person point of view: see one scene told four ways, learn how to choose, and change viewpoint without losing readers.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-78: "How to write a villain readers believe", from 2 April 2027.
select pg_temp.schedule_guide_text('writing-villains', 'en', date '2027-04-02', $json${
  "title": "How to write a villain readers believe",
  "summary": "Give a villain a reason, a skill and a point, then watch one flat villain become a person.",
  "subtitle": "What makes a villain frightening, how a villain differs from an antagonist, and one flat villain rewritten until you almost agree.",
  "area": "characters",
  "level": "going_further",
  "order": 3,
  "minutes": 14,
  "intro": "To write a good villain, give them something they want, a reason that makes sense to them and the skill to get it. Then put them exactly where your main character needs to go.\n\nWe rarely fear somebody because we are told that they are evil. We fear them when they are good at what they do, when they won't stop and when, for one uncomfortable second, we see their point.\n\nThat second is what this guide is about. We will look at a pirate who is hard not to like, build a villain from nothing and let him explain himself.",
  "steps": [
    {
      "heading": "What makes a good villain? Long John Silver",
      "body": "In [*Treasure Island*](/s/treasure-island-tiquoi), Robert Louis Stevenson gives us a ship's cook with one leg and a parrot. Jim, the boy who tells the story, adores him. Silver is \"unweariedly kind, and always glad to see me in the galley\". He calls Jim \"smart as paint\".\n\nThen Jim climbs into an apple barrel, falls half asleep and hears Silver talking to a young sailor. Silver is planning to take the ship. He is also telling the sailor that he is as smart as paint. Jim notices \"the very same words of flattery as he had used to myself\".\n\nThat hurts more than a knife would. Look at what Stevenson has done.\n\n- **We liked him first.** The betrayal is ours as well as Jim's.\n- **He wants something ordinary.** He is fifty, and after this trip he plans to live like a gentleman.\n- **He is good at it.** The kindness was a tool, and it worked on us.\n- **He stays likable.** Later he protects Jim, and we never quite know why.\n\nYou can write a very different villain, but those four are worth stealing."
    },
    {
      "heading": "Villain or antagonist: what is the difference?",
      "body": "An antagonist is whoever stands in the way of the main character, who is also called the protagonist. A villain is an antagonist who is ready to do real harm to get what they want.\n\n- A best friend who applies for the same place at music school is an antagonist. Nobody has done anything wrong.\n- A friend who hides the letter with the date of the audition is on the way to being a villain.\n- A storm, an illness or a rule can be an antagonist, too, but we can't argue with a storm.\n\nA main character who does bad things, and whom we follow anyway, is called an antihero.\n\nMany wonderful stories have no villain at all. If your story is about two sisters who love each other and want different things, a cruel neighbor will only get in the way.\n\nSo ask first what your story needs. If it needs somebody who chooses to do harm, read on."
    },
    {
      "heading": "A villain's motivation: start with what they want",
      "body": "Let's build one. Ada, 15, repairs watches in her mother's shop. Somebody wants the shop gone. We will call him Voss, and he owns the building.\n\n\"He wants to destroy the shop\" doesn't help us, because nobody wakes up wanting to destroy a watch shop. Keep asking what he would get.\n\n- He wants the shop out. Why?\n- He wants to sell the whole building. Why now?\n- His brother is ill, and the care costs more every month. Why doesn't he say so?\n- He is ashamed that he has already borrowed from everybody he knows.\n\nNow he is a man with a date in his calendar. He wants something that we could want, and the harm lies in how he goes about it. He could tell Ada's mother the truth. Instead, he lets the heating break and doesn't repair it.\n\nWant, reason, and the line that he is willing to cross. That is enough to begin a villain."
    },
    {
      "heading": "Let them explain why they are right",
      "body": "Give your villain a page and let them talk. You don't have to use it in the story. Here is Voss.\n\n> Forty years I have been kind to that family. Did they tell you that? The grandfather paid half the rent for the whole of one winter, and I never wrote it down. She has a trade. She can repair watches anywhere. My brother can't be ill anywhere. He has one bed, by one window, and somebody has to pay for it. I didn't break the heating. I only haven't called anybody.\n\nHe doesn't think that he is a villain. He is tired, and he is keeping a list of his own good deeds.\n\nMost of what he says is true, too. That is what makes a good argument between him and Ada possible. If he is wrong about everything, she only has to say so. If he is half right, she has to think.\n\nListen for the sentence where the excuse shows. Here it is the last one."
    },
    {
      "heading": "From a flat villain to a person",
      "body": "Here is Voss as he might come out on the first try.\n\n> Voss laughed coldly. \"You have until Friday, you pathetic little girl,\" he said, and his black eyes shone with evil. \"Then this shop will be mine!\"\n\nIt tells us what to feel and leaves us nothing to find out. And the building is his already. Now the same visit again.\n\n> Voss wiped his shoes, although the floor was dirtier than the street. He had brought the watch that Ada's grandfather once repaired for him, and he asked her to set it.\n>\n> \"It's cold in here,\" he said.\n>\n> \"The heating's broken,\" said Ada. \"We wrote to you.\"\n>\n> \"Did you?\" He held out his arm so she could put the watch back on for him. \"You shouldn't work with cold hands. It's how mistakes happen.\"\n\n**What changed?** He is polite. He knows about the heating, and he knows that she knows. What he says could be a threat or good advice, and Ada can't complain to anybody about it.\n\nIf you miss the first Voss, that's fine. There is room for villains who laugh. Just let them be funny on purpose."
    },
    {
      "heading": "How to make a villain frightening",
      "body": "Fear grows in the space between what a villain does and what they could do. A few ways to make that space bigger.\n\n**Let them be good at something.** Voss remembers everything. He knows when the rent was late and what the doctor said.\n\n**Let them win early.** If your hero beats them three times, we stop worrying. Let Voss get what he wants once, in the middle, and let it cost Ada something that she can't repair.\n\n**Show other people being careful.** The woman from the bakery stops talking when he walks in. We haven't seen him do anything yet, and we already want to leave.\n\n**Keep them calm.** Shouting tells us that somebody has lost control. A quiet villain still has it.\n\n**Hold something back.** Say what he did to the last people in the shop, or let us see the empty window and wonder. Try both, and keep the one that stays with you at night."
    },
    {
      "heading": "A reason is not an excuse",
      "body": "In [*Frankenstein*](/s/frankenstein-jlu2oj), the creature meets the man who made him and left him. \"I was benevolent and good; misery made me a fiend,\" he says. We have seen how people treated him, and we believe him. He has also killed a child. Mary Shelley doesn't ask us to choose between the two. She lets both be true. A villain we feel for is called a sympathetic villain.\n\nThat is the balance to look for when you give a villain a past, or a backstory. The past explains why this road looked open to them. Somebody else with the same past took another road, and it can be powerful to have that person in the story.\n\nIt also helps to be careful with shortcuts. A scar, an illness or an accent isn't a reason to do harm, and readers who have one are tired of meeting themselves as the bad guy. A choice says much more.\n\nAnd sometimes you may decide to explain nothing. In a fairy tale, the wolf is hungry, and we have understood him for hundreds of years."
    },
    {
      "heading": "Give the villain a page of their own",
      "body": "We plan heroes for weeks and then invent the villain on the day they walk in. Try it the other way around, and write down four things.\n\n- What do they want, and by when?\n- What do they believe that makes it all right?\n- What will they never do?\n- What do they and the main character have in common?\n\nThe third is a gift. Voss will never lie about money. So on the day he does, we know how bad things are.\n\nIn the Story Atlas on {{productName}}, the private plan that comes with every story, the villain gets the same page as the hero. Add a character, choose \"Antagonist\" as the role, and fill in \"What they want\" and \"Values and code\". Then open Ada's page and read the two side by side. If they want the same thing for different reasons, you have probably found the heart of your story.\n\nTwo pages in a notebook do the same job."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for the night before. Write yours first, and then come back. Here is one with a new villain, a girl called Petra who is about to tell a lie at school.\n\n> I'm not going to say that Lena took the money. I'm going to say that I saw her near the office. She was near the office. We all were. People can think what they like.\n>\n> She'll be fine. Everybody loves Lena. They'll be angry for a week, and then her dad will come in, and he'll wear the nice coat, and it'll go away. If it's me, nobody is coming in. That's just how it is. I didn't make it like that.\n>\n> I've put her scarf back, the one I borrowed. I washed it first.\n\n**What does she want?** Not to be caught, because nobody would stand up for her.\n\n**Why is she right, in her own eyes?** It costs Lena less. She even says how long it will last.\n\n**Where does it show?** In the scarf. Somebody who felt fine about this wouldn't have washed it.\n\nPetra never says that she is bad or that she is sorry. She only does something with a scarf, and we understand more than she wanted to tell us."
    }
  ],
  "example": {
    "title": "Treasure Island",
    "author": "Robert Louis Stevenson",
    "text": "Read chapter 10, where Jim makes friends with the cook, and then chapter 11, where he hears him from inside the apple barrel. Mark each thing that made you like Silver in the first of them. Then see which of those things frighten you in the second. They are often the same ones, and Stevenson hardly has to add anything new.",
    "link": "/s/treasure-island-tiquoi"
  },
  "tryIt": {
    "title": "The night before",
    "text": "Tomorrow your villain is going to do the worst thing they do in your story. Write about 150 words in their voice, tonight.\n\nLet them explain why they are right. They can't call themselves evil, and they can't say sorry. Let one small action show that part of them knows.\n\nThen read it as the person they are about to hurt. If you feel a little sorry for the villain and still want to stop them, it works.\n\nYou can keep the page to yourself or use it as the first page of a new story on {{productName}}. Some stories are better from that side.",
    "minutes": 15
  },
  "related": [
    "goals-conflict-and-stakes",
    "making-characters-people-care-about",
    "point-of-view"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to write a villain readers believe, with examples",
    "description": "How to write a good villain: give them a want, a reason and a skill. See a flat villain rewritten, plus villain vs antagonist and an exercise.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-79: "Goal, conflict and stakes: what every story needs", from 9 April 2027.
select pg_temp.schedule_guide_text('goals-conflict-and-stakes', 'en', date '2027-04-09', $json${
  "title": "Goal, conflict and stakes: what every story needs",
  "summary": "Turn a vague idea into a story with three questions, a before and after, and a scene that has all three.",
  "subtitle": "What your character wants, what stops them and what they lose if they fail, with one story built step by step.",
  "area": "characters",
  "level": "going_further",
  "order": 2,
  "minutes": 13,
  "intro": "The goal is what a character wants. The conflict is what stops them. The stakes are what they lose if they fail. When readers can feel all three, they turn the page, because they want to know how it ends.\n\nYou can write the three as one sentence: *Somebody wants something, but something is in the way, and if they fail, this happens.*\n\nIt looks like a formula, and you can treat it as one on a day when nothing works. Most of the time it is more like a flashlight. When a story feels slow and you don't know why, one of the three is usually hiding, and this is how you find it.",
  "steps": [
    {
      "heading": "Goal, conflict and stakes in one famous story",
      "body": "In [*Anne of Green Gables*](/s/anne-of-green-gables-agiggc) by L. M. Montgomery, Matthew and Marilla Cuthbert ask an orphan asylum for a boy to help on the farm. By mistake, they get Anne, who is eleven and has already fallen in love with the place on the way from the station.\n\n> \"You don't want me!\" she cried. \"You don't want me because I'm not a boy! I might have expected it. Nobody ever did want me.\"\n\n- **Her goal:** to stay.\n- **The conflict:** they need a boy, and Marilla has decided to send her back.\n- **The stakes:** at first, the asylum. Then, three chapters later, something worse. Mrs. Blewett would take her, and she wants a girl who will work hard and cost little.\n\nNobody is in danger of dying, and nobody chases anybody. Still, when Mrs. Blewett looks Anne over \"from head to foot\", it is hard to put the book down. We know what Anne wants, we know who can say no, and we have just met what happens then."
    },
    {
      "heading": "Goal: give them something they can get or not get",
      "body": "A character's goal should be something that we can see happen, or see fail.\n\n- *Nadia wants to be a musician.* We can't tell when she has done it.\n- *Nadia wants her band to play at the summer concert on Saturday.* Now there is a day, a place and a moment when we will know.\n\nBehind the visible goal there is nearly always a quieter one. Nadia's sister was in a band that everybody still talks about, and Nadia would like to be more than the little sister. She wants the concert. She needs to stop comparing.\n\nYou don't have to tell readers the second one. Let them see it when she looks at the old poster for a little too long.\n\nSome characters begin by wanting nothing, or only to be left alone. That is a goal, too, and a lovely one, because every person who rings the bell is now a problem."
    },
    {
      "heading": "Types of conflict: what stands in the way?",
      "body": "Conflict in a story doesn't have to be a fight. It is anything that makes the goal hard. Here are some kinds, tried on Nadia.\n\n- **Another person:** Jo, her best friend in the band, told the drummer the wrong day, on purpose.\n- **Herself:** she can't ask for help, because she has told everybody that she has everything under control.\n- **The world around her:** a band with a member missing can't play. It says so in the rules.\n- **Nature or chance:** on Saturday, there will be a storm.\n\nThe second is called internal conflict, because it comes from inside. The other three are external conflict. At school you may meet them as person against person, person against self, person against society and person against nature.\n\nThe best trouble often comes from both at once. Nadia could solve the problem with Jo in one conversation, if she could admit that she has a problem.\n\nYou don't need all four. If you choose one from outside and one from inside, and let them make each other worse, you have enough for a long story."
    },
    {
      "heading": "Conflict is stronger when both sides have a reason",
      "body": "Look at the first line in that list again. Why would a best friend do that?\n\n> \"He's not sick,\" said Jo. \"I told him it was next Saturday.\"\n>\n> \"Why?\"\n>\n> \"You've booked four more concerts. You didn't ask us. I have exams, Nadia. I told you three times, and you said 'great'.\"\n\nNow we have two people who want things that can't both happen. Nadia wants to play. Jo wants to be asked. Neither of them is bad, and we might even change sides halfway through the scene.\n\nIf an argument in your story feels thin, write down what each person wants in it, and check that you could defend either one. When you can, the argument begins to write itself.\n\nIt works just as well with a clear villain. Theirs is only a reason that we understand and don't accept."
    },
    {
      "heading": "Stakes: what do they lose if they fail?",
      "body": "To find the stakes, ask \"so what?\" until it hurts a little.\n\n- The band doesn't play on Saturday. So what?\n- They lose their place, and another band gets it. So what?\n- Jo says that maybe it's time to stop. So what?\n- The band is the only place where Nadia isn't somebody's little sister.\n\nThere they are. Nobody outside the band would notice, and to Nadia it is everything.\n\nThat is why stakes don't have to be big. \"The world will end\" is hard to feel, because we have never seen it. Most of us have lost a place where we belonged.\n\nIf your story does put the world in danger, give us one small thing in it that we would miss. A kitchen, a dog, a brother who sings off key.\n\nAnd let us know the stakes early. If we find out in the last chapter what she could have lost, we were calm for the whole book."
    },
    {
      "heading": "How to raise the stakes",
      "body": "To raise the stakes means that failing costs more now than it did a chapter ago. There are more ways to do it than adding an explosion.\n\n- **Make it public.** Nadia tells the whole school that they are playing.\n- **Take away the way out.** The band that could have replaced them says no.\n- **Let somebody else pay.** The drummer has come home early from his grandfather's birthday for this.\n- **Make her pay for trying.** She lies to the drummer's mother, and now she has a lie to look after as well.\n- **Offer something tempting.** Another band asks her to sing with them on Saturday, alone.\n\nThe last one is easy to forget. Things don't have to get worse. They can get better in the wrong direction.\n\nGive readers a rest between the steps. If everything is terrible all the time, terrible becomes normal. A quiet scene in which two people share a bag of cherries shows us exactly what could be lost."
    },
    {
      "heading": "A scene with nothing at stake, and the same scene again",
      "body": "Here is Nadia before the concert.\n\n> Nadia went to the rehearsal room and set up the microphones. She was nervous. Jo came in and they talked about the songs. They decided to play the slow one first. Then they practiced until eight.\n\nNothing is wrong with these sentences. But if we took them out, would anybody notice? Now give her a goal for this one hour: she wants Jo to say that they are all right again.\n\n> Nadia had set up Jo's microphone, too, at the right height. Jo looked at it and moved it down a little.\n>\n> \"I thought we could start with yours,\" said Nadia. \"The slow one.\"\n>\n> \"You said that nobody likes the slow one.\"\n>\n> \"I said that in March.\"\n>\n> Jo plugged in her guitar. \"We should do it the way you planned it,\" she said. \"It's your concert.\"\n\nIt is the same room, and they still talk about the songs. But she tried something, it didn't work, and *your concert* is worse than any shout.\n\nA scene can be small and slow and still have all three. It only has to matter to somebody in it."
    },
    {
      "heading": "Look for the conflict between your people",
      "body": "When a story stands still, look at the people instead of the plot. Write their names on a sheet of paper and draw a line between each two who have something to do with each other. On the line, write what it is.\n\nIn the Story Atlas on {{productName}}, the private plan that comes with every story, the relationship map draws this for you. Choose \"Add a relationship\", pick two characters and say what they are to each other. There are words like \"Friend of\" and \"Resents\", or you can write your own, such as *owes an apology to*. Lines of conflict are dashed.\n\nThen look at the whole picture.\n\n- **There are no dashed lines.** Everybody gets along. That may be why nothing happens.\n- **Each dashed line goes to the villain.** Try some trouble between two friends.\n- **Two people have no line at all.** What would happen if they were alone in an elevator?\n\nNadia and Jo have two lines, friendship and trouble. Those are the pairs to put in a room together."
    },
    {
      "heading": "What if my story has no big conflict?",
      "body": "Some of the most loved stories are quiet. A child spends a summer with a grandmother. Two old men play chess. Quiet stories about daily life are often called slice of life. There are traditions of storytelling that are built on surprise or contrast and hardly need a fight at all.\n\nIf that is what you want to write, write it. Look for something gentle that pulls: a question, a change that is coming, a thing that nobody mentions. The summer will end. One of the old men has started to forget the rules, and the other lets him win.\n\nYou could call that conflict and stakes, very softly spoken. Or you could forget about the words and ask whether you would turn the page. That is the only test that readers use."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for one sentence and then three questions. Try yours first. Here is one about a boy who works in a hotel kitchen.\n\n**The sentence**\n\n> Sami wants to cook one dish of his own for the hotel's anniversary dinner, but the chef has never let him do more than wash the pans, and if he fails, he will go home and take over his uncle's garage.\n\n**Could we see it happen or fail?** Yes. Either the plate leaves the kitchen or it doesn't.\n\n**Does the other side have a reason?** Not yet. So here it is: the chef once let a beginner cook, and a guest got very sick. She has never told anybody why she is so strict.\n\n**So what?** The garage isn't terrible. His uncle is kind, and that makes it harder. If Sami goes back, nobody will be angry. They will just stop asking him about cooking.\n\n**One step higher:** his uncle has booked a table for the dinner.\n\nThat last line took ten seconds, and now there is a person in the room whom Sami can't bear to disappoint. It might be the first scene to write."
    }
  ],
  "example": {
    "title": "Anne of Green Gables",
    "author": "L. M. Montgomery",
    "text": "Read chapter 3 and then chapter 6. In the first, Anne finds out that she isn't wanted. In the second, Marilla has to decide. Look for the moment when the stakes change from a place to a person, and notice whose conflict it is by then. Marilla has one of her own, and you can see it before she says a word.",
    "link": "/s/anne-of-green-gables-agiggc"
  },
  "tryIt": {
    "title": "One sentence, three questions",
    "text": "Finish this sentence for your story: *Somebody wants something, but something is in the way, and if they fail, this happens.*\n\nThen ask three questions and write a line for each.\n\n- Could we see it happen or fail?\n- Does the other side have a reason?\n- So what? Ask it until it hurts a little.\n\nTo finish, raise the stakes by one step without anybody getting hurt.\n\nWhen you start a story on {{productName}}, the first box asks who it is about and what happens. Your sentence fits there.",
    "minutes": 15
  },
  "related": [
    "making-characters-people-care-about",
    "writing-villains",
    "story-structure-in-three-parts"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "Goal, conflict and stakes in a story, with examples",
    "description": "What are goal, conflict and stakes in a story? See all three in a classic, with internal and external conflict and five ways to raise the stakes.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-80: "How to plan a story, even if you don't like plans", from 16 April 2027.
select pg_temp.schedule_guide_text('planning-without-a-plan', 'en', date '2027-04-16', $json${
  "title": "How to plan a story, even if you don't like plans",
  "summary": "A plan with four points, filled in, and what to do when your story leaves it.",
  "subtitle": "How much plan a story needs, a four-point outline you can fill in today, and a way to plan backward after you have written.",
  "area": "start",
  "level": "first_steps",
  "order": 3,
  "minutes": 13,
  "intro": "To plan a story, you need four things: where it begins, what your main character wants, one turn in the middle and an ending that might be right. You can write them on the back of an envelope, and you can change each of them later.\n\nThat is enough to start. Some writers need much more, with a card for every scene, and some need less. Nobody can tell from a finished book which kind of person wrote it.\n\nSo read this as a set of plans in different sizes. Try on the smallest one first.",
  "steps": [
    {
      "heading": "Treasure Island began with a map",
      "body": "One rainy summer, Robert Louis Stevenson sat down to paint with a schoolboy. He drew an island, colored it in and wrote a name on it: Treasure Island. While he looked at it, he began to see people moving between the trees.\n\n> The next thing I knew I had some papers before me and was writing out a list of chapters.\n\nHe wrote fifteen chapters in fifteen days. Then, in the sixteenth, there was nothing left. \"My mouth was empty,\" he says. He put the story away, went on a journey and read other people's novels. One morning he sat down again, and the rest came at a chapter a day.\n\nHe tells this himself in an essay about writing [*Treasure Island*](/s/treasure-island-tiquoi). It holds nearly everything that is worth knowing about plans.\n\n- His plan was a picture and a list.\n- It got him started, and it carried him about halfway.\n- When it ran out, the story wasn't broken. He needed a rest and another look.\n\nHe also says how often he had made a list of chapters before, \"and the thing gone no further\". So if you have some of those in a drawer, you are in good company."
    },
    {
      "heading": "Plotter or pantser: which one are you?",
      "body": "Writers like to divide themselves into two groups. Plotters outline the story before they write it. Pantsers make it up as they go, by the seat of their pants. The novelist George R. R. Martin calls them architects and gardeners: one draws the house first, and the other plants a seed and waits to see what comes up.\n\nBoth work, and both have a weak spot.\n\n- **With a big plan,** you rarely get lost. But the story can feel like homework, because you already know everything.\n- **With no plan,** you are as surprised as your readers. But you may write sixty pages in a direction that ends at a wall.\n\nMost people are somewhere between the two, and they move. Some call themselves plantsers. You might plan a mystery carefully, because the clues have to fit, and write a love story with only a first line.\n\nIf you don't know what you are, look at how you travel. Do you book the hotel, or do you see where the evening takes you? Begin there, and borrow a little from the other side."
    },
    {
      "heading": "How to outline a story in four points",
      "body": "Here is a plan that fits on a small card.\n\n1. **The start.** Who is it about, and what changes for them?\n2. **The want.** What do they try to get or do because of it?\n3. **The turn.** What makes them see it differently, somewhere around the middle?\n4. **A possible ending.** Where might it all lead?\n\nThe turn is the one that people leave out, and it is the most useful. Without it, you have a beginning and an end with a long gray road between them. A turn gives you something to write toward when the beginning is used up.\n\nThe word *possible* matters, too. An ending in a plan is like a mountain that you walk toward. It gives you a direction. You may find a lake on the way and stay there."
    },
    {
      "heading": "The four points, filled in",
      "body": "This is a story about Tomas, who is 13 and delivers newspapers before school.\n\n1. **The start.** At number 40, yesterday's paper is still in front of the door. So is the one from the day before.\n2. **The want.** Tomas wants to find out what has happened to the woman who lives there. He has never seen her, but every December she leaves him an envelope with a coin and a joke.\n3. **The turn.** She is fine. She has been watching him from the window, and she left the papers there because she wanted somebody to ring the bell.\n4. **A possible ending.** He starts to ring every morning. On the last page, it is his own door that has papers in front of it, and she is the one who rings.\n\nIt took less than a hundred and fifty words, and you could start writing now. Look at what we don't know: her name, why nobody visits, whether Tomas has friends, what the jokes are like. A plan with holes in it leaves you something to look forward to.\n\nNotice the turn. Before it, he thinks that he is saving her. After it, the question is who needs whom."
    },
    {
      "heading": "What to do when your story leaves the plan",
      "body": "Let's say that you have written three chapters about Tomas. In the third, his little sister comes along because she can't sleep, and she is so funny that you want her in every scene. She isn't in the plan.\n\nYou have some choices.\n\n- **Follow her.** Write one chapter and see whether the story gets better or only longer.\n- **Move the plan.** What if she rings the bell, because Tomas doesn't dare? Then the turn belongs to her.\n- **Save her.** Put her in a note for the next story.\n\nA plan is a guess that you made before you knew these people. Now you know them better. If a character refuses to do what the plan says, they may be right, and it is worth asking why.\n\nIt helps to go back to the second point. What does Tomas want *now*? As long as you can answer that, you aren't lost. You are only somewhere else."
    },
    {
      "heading": "Plan one chapter ahead",
      "body": "If four points are too little and a full outline is too much, there is a size in between. Plan only the next chapter.\n\nWhen you stop for the day, leave yourself three short lines.\n\n> Tomas rings the bell at number 40.\n>\n> Nobody opens, but he hears a radio being turned off.\n>\n> He is late for school, and he can't say why.\n\nTomorrow you won't begin with an empty page. You will begin with a radio.\n\nThis is like driving at night. Your lights show you only the next piece of the road, and you can cross a whole country that way. Do look at your possible ending from time to time, in case the road has turned around."
    },
    {
      "heading": "Reverse outline: write the plan afterward",
      "body": "Here is something that people who hate plans often enjoy. Write first, and make the plan from what you have. This is called a reverse outline.\n\nAfter each chapter, put down one line that says what happened in it. Only what happened, and not what it means.\n\n> 1. Tomas sees two newspapers at number 40.\n> 2. He asks the neighbors. Nobody knows her name.\n> 3. He takes his sister with him.\n> 4. He asks the neighbors again.\n\nYou can see it at once: chapter 4 is chapter 2 in another coat. In forty pages of text, that is much harder to find.\n\nOn {{productName}}, there is a place for that line. When you write a chapter, look for \"Plan for this chapter\". Only you can see it. Write your line in \"Summary\" when the chapter is done. After ten chapters you have an outline, and you never had to make one.\n\nThe best moment to read it is when you are about a third of the way through. You know the story by then, and there is still time to change it."
    },
    {
      "heading": "Bigger plans, if you want one",
      "body": "For a long story, or one with secrets, you may want more. Here are three ways to grow the card.\n\n**A list of scenes.** Write one line for each scene that you already see, in any order. Leave empty lines for those that you don't. Numbers can wait.\n\n**A page about each person.** What do they want? What do they hide? Many plots come out of two such pages lying next to each other.\n\n**A date for everything.** If somebody is born, dies, moves or lies, write down when. Mysteries, families and time travel will thank you.\n\nBe a little careful with how good planning feels. You can spend a wonderful year on the history of a kingdom and never meet a person in it. If you have planned for three weekends, write a scene on the fourth. You can go back to the maps on Monday."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for four points and one line that you don't know. Try yours first. This one is about a swimming teacher.\n\n**The start.** Mrs. Okoye has taught children to swim for thirty years. On Monday, a man of seventy stands in line with the six-year-olds.\n\n**The want.** She wants him to give up politely, because the children are laughing and she is responsible for all of them.\n\n**The turn.** He tells her that his granddaughter lives on a boat, and that he has never visited her.\n\n**A possible ending.** The last lesson isn't in the pool.\n\n**What I don't know:** why she is so sure that he can't learn.\n\nThe last line is the interesting one. Maybe she once taught somebody who never came back. Maybe she can't swim in open water herself. The writer doesn't have to decide today, but it is probably what the story is about.\n\nIf the thing that you don't know makes you curious, leave it open and start. You will want to find out, and that is a good reason to come back tomorrow."
    }
  ],
  "example": {
    "title": "Treasure Island",
    "author": "Robert Louis Stevenson",
    "text": "Read the first chapters and make a plan of the book as you go: one line for each chapter, only what happens. Stop after chapter 6. You will have the start, the want and a map. Then write down how you think it will end, and read on to see whether Stevenson agrees with you.",
    "link": "/s/treasure-island-tiquoi"
  },
  "tryIt": {
    "title": "Four points and a question",
    "text": "Take a small card or the back of an envelope. Write four points for a story, with one or two sentences for each.\n\n- The start\n- The want\n- The turn\n- A possible ending\n\nUnder them, write one thing that you don't know yet.\n\nThen put the card where you can see it and write the first ten lines of the story, before the plan gets too comfortable.\n\nIf you would like to keep both together, start a story on {{productName}} and put the four points in the plan for the first chapter.",
    "minutes": 15
  },
  "related": [
    "story-structure-in-three-parts",
    "goals-conflict-and-stakes",
    "your-first-chapter"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to plan a story: a simple outline in four points",
    "description": "How to plan a story without a long outline: four points, filled in for you, plus plotters and pantsers and what to do when the story changes.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-81: "How to edit your own writing, from story to commas", from 23 April 2027.
select pg_temp.schedule_guide_text('editing-your-own-draft', 'en', date '2027-04-23', $json${
  "title": "How to edit your own writing, from story to commas",
  "summary": "Edit in passes, big things first, and watch one paragraph lose more than half of its words.",
  "subtitle": "What to change first, what to leave for last and how to cut without losing your voice, with one paragraph edited in rounds.",
  "area": "edit-and-share",
  "level": "going_further",
  "order": 1,
  "minutes": 14,
  "intro": "To edit your own writing, go from big to small. Look at the story first, then at the scenes, then at the sentences, and leave the commas for last. This is called self-editing, or revising. If you start with the commas, you will polish a page that you later throw away.\n\nEditing sounds like the strict part, where somebody comes in with a red pen and turns off the music. It can be the best part. The hard thing, making something out of nothing, is done. Now you can play with what is there.\n\nIt is also where your own style shows. Your first draft has everybody's words in it. What you keep is yours.",
  "steps": [
    {
      "heading": "Jane Austen threw away an ending",
      "body": "In the summer of 1816, Jane Austen finished [*Persuasion*](/s/persuasion-495qyb). The two people who had to find each other had found each other, and the book was done. But she wasn't happy with it. Her nephew wrote later that \"she thought it tame and flat, and was desirous of producing something better\".\n\nShe went to bed in low spirits. The next morning, she woke up with new ideas, took out the chapter and wrote two others in its place. In the new ones, Captain Wentworth sits at a desk and hears Anne talk about love to somebody else. He can't say anything, so he writes to her while she is still in the room.\n\n> You pierce my soul. I am half agony, half hope.\n\nIt is one of the best-loved letters in any novel, and it wasn't in the first version.\n\nThere is a lot of comfort in that. Even she had a flat chapter. She noticed by being honest about a feeling, long before she knew how to repair it. And she kept nearly the whole book. She changed the part that bothered her."
    },
    {
      "heading": "Before you change anything",
      "body": "**Let it rest.** A day is good for a poem, and a week or two for something long. You want to forget what you meant, so you can see what you wrote.\n\n**Make it look different.** Print it, change the font or read it on your phone. Mistakes hide in a page that you know by heart.\n\n**Read it to the end without repairing it.** This is the hard one. Keep a pencil and make only four small marks beside the text.\n\n- **!** something works here\n- **?** I don't understand this\n- **z** I got bored\n- **x** I don't believe this\n\nPut the first mark in, too. People often leave it out, and then they cut the best line on the page by accident.\n\nWhen you have finished, write down in one sentence what the story is about now. It may not be what you planned. Edit the story that you have."
    },
    {
      "heading": "First pass, the story: developmental editing",
      "body": "This is the big pass, and it has nothing to do with sentences. In publishing, it is called developmental editing.\n\nWrite one line for each scene or chapter, only what happens in it. Then read the list and ask:\n\n- What is different after each one? If nothing is, could two of them become one?\n- Where does the main character choose something? Are there long stretches where things only happen to them?\n- Is there anything that readers need to know earlier?\n- Which scene do I look forward to? Is it there, or did I only talk about it?\n\nThere is a lovely little question for the moments that feel too easy. **What if somebody said no?** Ines asks her father for the key, and he gives it to her. What if he says that he would like her to ring the bell?\n\nYou don't need to answer everything at once. Choose the biggest problem, work on it, and look at the list again. Smaller ones sometimes disappear by themselves."
    },
    {
      "heading": "Second pass: the scenes",
      "body": "Now take the scenes one at a time.\n\n**Can it start later?** Many scenes begin with somebody waking up, traveling or saying hello. Put your finger on the first line that you would miss, and try starting there.\n\n**Can it end earlier?** We often write the good last line and then two more to explain it.\n\n**Can we see it?** Is there at least one thing in the room that we could touch?\n\n**Who is looking?** Check that we stay with one person, unless you are moving on purpose.\n\n**Is this the one that needs more?** Editing isn't only cutting. If the biggest moment of your story has four lines and the bus ride there has forty, turn it around.\n\nTry things. You can always go back, so nothing that you do in this pass is dangerous."
    },
    {
      "heading": "Third pass, the sentences: line editing",
      "body": "This is called line editing. Here is a paragraph from a first draft. Ines is 14, and she is visiting her father's new home.\n\n> When Ines finally got to her father's new apartment, she rang the doorbell and waited for him to come and open the door. After a moment, he opened it. He looked very tired. He seemed to be nervous, and he was smiling a smile that was really quite big. \"Hello, Ines,\" he said to her. \"Come in.\" She went in and looked around. It was a very small apartment, and there were still a lot of boxes everywhere. There was also a table, and on the table she saw that he had put two plates, two glasses and a candle that was already lit. She felt sad.\n\nThe idea is good. There is a lit candle in the middle of it, and we almost walk past. Here it is after one round.\n\n> Her father opened the door. He looked tired and nervous, and his smile was too big. \"Hello, Ines,\" he said. \"Come in.\" It was a small apartment, and there were still boxes everywhere. On the table, he had put two plates, two glasses and a candle that was already lit. She felt sad.\n\nWhat went out is what we could guess: the doorbell, the waiting, that she looked around. *Very*, *really* and *quite* went, too. And after another round:\n\n> Her father opened the door, and his smile was too big. \"Come in,\" he said. There were still boxes everywhere. On the table, he had put two plates, two glasses and a candle, already lit.\n\nNow it is 35 words instead of 107. *She felt sad* is gone, because we feel it when we get to the candle. *Tired and nervous* went as well, because the smile already tells us.\n\nYou might want *tired* back. Then take it back. This is what this pass is for: you make the choices, and each one sounds a little more like you."
    },
    {
      "heading": "How to cut without losing your voice",
      "body": "If you find it hard to cut, do it in small rounds. Take a page and remove 20 words. Then 20 more. Then see whether you can find another 20.\n\nThe first round is easy. In the second, you begin to choose. The third hurts, and it is where you find out what the page is really about. Stop when it starts to sound like somebody else, and put the last thing back.\n\nGood places to look:\n\n- words that turn the volume up, such as *very*, *really* and *suddenly*\n- *she saw that*, *he noticed that*, *she felt that*, when you could simply show the thing (these are called filter words)\n- two adjectives that do one job\n- a line that says again what somebody has just said\n- the first paragraph\n\nIt isn't a law. Some writers are long and winding, and we love them for it. If a sentence goes on because you are enjoying yourself and the reader is, too, leave it alone.\n\nWriters call this killing your darlings. It feels less cruel if you keep a file for what you cut. You will hardly ever use it, but it makes you braver."
    },
    {
      "heading": "Last pass: reading aloud and proofreading",
      "body": "Read the whole text aloud, or let your phone read it to you. Your ear is a better editor than your eye. If you run out of breath, the sentence is long. If you stumble over a line of dialogue twice, nobody would say it.\n\nAfter that comes the small work: grammar, commas, and names that are spelled the same way each time. This is called copyediting. Proofreading is the very last look, when you only search for what slipped through. A spelling check finds a lot, and it misses things like *form* instead of *from*.\n\nOne trick for tired eyes is to read the text backward, from the last sentence to the first. The story stops carrying you along, and you see the words.\n\nMake a short list of your own mistakes. Everybody has favorites. One writer always changes the color of the dog. Another has people nodding on each page. When you know yours, you can look for them in five minutes."
    },
    {
      "heading": "How do you know when you are done editing? One question at a time",
      "body": "You are done when you begin to put commas back that you took out yesterday. Then it is time to let somebody read it.\n\nUntil then, take one thing at a time. The reason to edit in passes is that nobody can look for everything at once. If you check the plot, the commas and the color of the dog together, you will miss all three.\n\nSo give each round one question. *Is it clear who is speaking? Does every scene change something? Have I used that word already?* You can do a round in ten minutes, and you will know when you have finished it.\n\nIt helps if you can go back. On {{productName}}, the editor keeps earlier versions of a chapter for 90 days. After a round, open \"History\" and pick the version from before. You can see what you added and what you removed, and with \"Restore this version\" you can have it back.\n\nIf you write on paper, use another color for each round. After three colors, you can see how much thinking there is in one page."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to cut a paragraph in two rounds. Do yours first. This one had 108 words.\n\n> It was raining very hard that evening, and Bruna was sitting at the bus stop, where she was waiting for the last bus. There was an old man sitting beside her on the bench. He had a big cake box on his knees, and he was holding it carefully with both of his hands. \"It's my wife's birthday today,\" he told her. Bruna smiled at him and said that it was nice. Then the bus came at last, and she got up and got on it. But the old man did not get up. He just stayed there on the bench with the cake box on his knees.\n\n**After the first round, 74 words**\n\n> It was raining, and Bruna was waiting for the last bus. An old man sat beside her on the bench. He had a cake box on his knees, and he was holding it with both hands. \"It's my wife's birthday today,\" he told her. Bruna said that it was nice. Then the bus came, and she got on. The old man did not get up. He stayed there with the box on his knees.\n\n**After the second round, 45 words**\n\n> Bruna was waiting for the last bus. The old man beside her was holding a cake box with both hands. \"It's my wife's birthday,\" he said. Bruna said that was nice. The bus came, and she got on. The old man stayed on the bench.\n\n**What did I lose?** The rain. I liked it, but it was only weather.\n\n**What did I find?** That he had never been waiting for a bus. In the first version that is hidden under *just* and *there* and *on his knees*. Now it is the last thing we hear, and we want to know where he is taking the cake.\n\nYour second round may end somewhere else. Somebody else would keep the rain and cut Bruna's answer, and that would be a good version, too."
    }
  ],
  "example": {
    "title": "Persuasion",
    "author": "Jane Austen",
    "text": "Read chapter 23, one of the two that she wrote in place of the old one. Notice how little happens: some people are in a room, and one of them is writing. Then ask what makes it exciting. Everybody could hear, nobody may say it, and we know more than Anne does until she opens the letter.",
    "link": "/s/persuasion-495qyb"
  },
  "tryIt": {
    "title": "Two rounds",
    "text": "Take a paragraph of about 100 words that you wrote at least a week ago. Copy it first, so the old one is safe.\n\n- Round one: remove at least 20 words that nobody would miss.\n- Round two: remove another 20. Now you have to choose.\n\nRead the three versions aloud. Then answer two questions in a line each: what did I lose, and what did I find?\n\nIf you lost something that you love, put it back. You can do the rounds in a chapter on {{productName}}, too, and compare them in its history.",
    "minutes": 15
  },
  "related": [
    "giving-and-getting-feedback",
    "show-and-tell",
    "planning-without-a-plan"
  ],
  "author": "robert",
  "picks": [
    "home"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to edit your own writing: a step-by-step guide",
    "description": "How to edit your own writing in passes: story, scenes, sentences, then proofreading. See a paragraph cut in two rounds and try it yourself.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-82: "How to give feedback on writing, and how to ask for it", from 30 April 2027.
select pg_temp.schedule_guide_text('giving-and-getting-feedback', 'en', date '2027-04-30', $json${
  "title": "How to give feedback on writing, and how to ask for it",
  "summary": "Useful comments and useless ones side by side, and the questions to ask when the story is yours.",
  "subtitle": "How to say what you think in a way that helps, how to ask for the feedback you need and what to do with it afterward.",
  "area": "edit-and-share",
  "level": "first_steps",
  "order": 2,
  "minutes": 14,
  "intro": "To give good feedback on a story, say what happened to you while you read it, and say where. *I stopped believing him in the kitchen* helps a writer. *It's great* and *it's boring* don't, because nobody knows what to do with them on Monday morning.\n\nWhen it's your own story, the same works the other way around. Ask small, clear questions, listen, and decide for yourself what to do.\n\nFeedback isn't a grade. It is one person telling another what they saw from the other side of the page. The writer can't see it from there, and that is why it is such a good present.",
  "steps": [
    {
      "heading": "What Chekhov wrote to a younger writer",
      "body": "In 1898, a young writer called Maxim Gorky asked Anton Chekhov what he thought of his stories. Chekhov answered in [a letter](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). He began with what was good, and he said exactly where he had felt it: in one story, he \"actually felt a pang of envy that it was not I who had written it\".\n\nThen he came to the problems. First, he reminded Gorky that this was also a matter of taste. And then he was very clear.\n\n> You are like a spectator at the theatre who expresses his transports with so little restraint that he prevents himself and other people from listening.\n\nHe said where it happened, too: in the descriptions of nature that interrupt the dialogue. He wished they were \"put into two or three lines\".\n\nLook at the order. What works, where, and how it felt. Then one main thing that gets in the way, where, and how that felt. He never says that Gorky is a bad writer. He shows him a place on the page.\n\nIn his next letter, Chekhov writes: \"Apparently you have misunderstood me a little.\" So even that letter needed a second one. If somebody takes your comment the wrong way, you can try again."
    },
    {
      "heading": "How to give constructive feedback in three parts",
      "body": "If you don't know how to begin, this shape is easy to remember.\n\n**1. Something that works, and where.** *I laughed when the grandmother paid the taxi with coins from three countries.* Writers need this as much as the rest. If you don't tell them, they may cut it.\n\n**2. A place where you got lost, bored or doubtful.** *When he gets the letter, I didn't understand why he was angry.* Say what happened to you, and you can't be wrong.\n\n**3. A question.** *Does he know who it's from?* A question opens a door. The writer may walk through it and find something better than you would have suggested.\n\nThree sentences can be enough. You don't have to find everything, and you don't have to know how to repair it.\n\nAnd if you loved a story and have no problem with it, say so. Then say which line you still remember the next day. That is feedback, too, and it is one of the best kinds."
    },
    {
      "heading": "Feedback examples: before and after",
      "body": "Here are some comments that mean well, and the same ones with a little more in them.\n\n**It's really good!**\nI read it on the bus and missed my stop. I think it was the part where she counts the stairs.\n\n**The beginning is boring.**\nI started to pay attention when the dog came back. Before that, I was waiting for somebody to want something.\n\n**Nobody would do that.**\nI didn't believe that she would give him the key so quickly. She was so careful on the page before.\n\n**You use too many adjectives.**\nIn the garden, I had so many colors at once that I couldn't see any of them. I liked the blue gate best.\n\n**I would have made him a doctor.**\nI wasn't sure what he does all day. Is that a secret?\n\nEach of them now has a place in it, and somebody who feels something there. The last one is about the story that the writer is trying to write, and the first version was about yours. It is a good thing to check before you press the button."
    },
    {
      "heading": "Read it as the story it wants to be",
      "body": "Before you say anything, ask yourself what the writer is trying to do.\n\nIf it is a quiet story about two brothers and a boat, it doesn't need a murder. If it is a funny story about a vampire who faints at the sight of blood, don't ask how the hospital works. And if you never enjoy love stories, say so, or let somebody else read this one.\n\nIt also helps to ask how finished it is. A first draft needs to hear what is alive in it and what is confusing. Commas can wait. If somebody tells you that it goes to a competition tomorrow, commas are exactly what they need, and it is far too late to say that the middle doesn't work.\n\nTalk about the text and never about the person. *This scene moves fast* is something that we can look at together. *You always rush* is something that they will remember in the shower."
    },
    {
      "heading": "How to ask for feedback: questions for your readers",
      "body": "\"What do you think?\" is a hard question. Most people answer \"I liked it\", because they like you.\n\nAsk something smaller. These three work for nearly any page, and nobody has to know anything about writing to answer them.\n\n- What do you know now?\n- What do you want to know?\n- What do you think will happen next?\n\nIf your reader thinks that the uncle did it and you wanted them to trust the uncle, you have learned something that no compliment could tell you.\n\nYou can also ask about one worry. *Is it clear that this is a dream? Where did you want to stop?*\n\nAnd you may say what you don't want. *Please don't correct the spelling yet. I only want to know whether you'd read on.* People are usually relieved, because now they know what their job is."
    },
    {
      "heading": "What is a beta reader, and who should you ask?",
      "body": "Somebody who reads your story before it is published and tells you how it was is called a beta reader. They don't need to be a writer. They need to like the kind of story that you write.\n\n**Family and close friends** are good for courage. They want you to be happy, and that makes them kind and not always useful.\n\n**Other writers** see how things are made. They may also want to make it their way.\n\n**People who read a lot of your genre** will notice where they skipped a page. Listen to them very closely.\n\nFive to seven readers are plenty for a long story, and two are fine for a short one. Don't use them up at once. You can only read something for the first time once, so keep somebody fresh for the next draft.\n\nReading for each other works best of all. Two writers who do this regularly are called critique partners. When you have looked for the place where somebody else's story slows down, you start to see it in your own."
    },
    {
      "heading": "What to do with the feedback you get",
      "body": "It can hurt, even when it's kind. So first do nothing. Say thank you, and don't explain what you meant. If you have to explain it, it isn't on the page yet, and that is good to know.\n\nWait a day. Then sort what you have.\n\n- **Yes, of course.** You knew it already. Do it.\n- **Several people stopped at the same place.** Something is there, even if they disagree about what it is.\n- **Only one person said it.** Try it out. If the page doesn't get better, leave it.\n- **It would turn this into another story.** Say thank you once more, and let it go.\n\nReaders are nearly always right about *where* something is wrong, and they are often wrong about how to repair it. If three people tell you to cut the uncle, the problem may be that we meet him too late.\n\nYou don't have to take any of it. You are the one who knows what the story is for."
    },
    {
      "heading": "Feedback beside the page",
      "body": "A comment is easier to use when it sits next to the thing that it is about.\n\nOn {{productName}}, readers can comment on a whole chapter or on a single paragraph. You can even choose the sentence that you mean. The writer opens the text and finds your *I laughed here* exactly where you laughed.\n\nIf you want readers for your own story, go to [Feedback swap](/forums/feedback-swap) in the forums. It is the place to read each other's chapters. Post your chapter with one question, and read somebody else's first. It is a friendly way to arrive, and you will get better answers.\n\nWith friends, a printed page and a pencil do the same. Ask them to draw a line in the margin where they wanted to read faster. You will be surprised how well they agree.\n\nAnd if a comment is meant to hurt, it isn't feedback, and you don't owe it an answer. You can report it, and a person will read the report."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for a comment on a short text. Here is a text by a beginner, and one way to answer it.\n\n> The lake was as blue as a sapphire and as still as glass and as deep as sadness. Mika sat down on the jetty. She had brought two sandwiches, although she knew by now. She ate one of them slowly. Then she threw the other to the ducks, and she cried and cried because she missed her brother so much.\n\n**The comment**\n\n> I stopped at \"although she knew by now\". It's so short, and I felt it in my stomach.\n>\n> The lake was three things at once, and I couldn't see it anymore. I liked \"still as glass\" best.\n>\n> When she throws the sandwich to the ducks, I already knew that somebody wasn't coming. Do you need to tell us that she cried, or do you trust the sandwich?\n\n**Why this helps.** The writer knows which line to keep. They know where the reader got lost, and that it's only one sentence. And the question at the end lets them decide. If they keep the crying, that's fine. It is their lake."
    }
  ],
  "example": {
    "title": "Letters of Anton Chekhov",
    "author": "Anton Chekhov",
    "text": "Search in the letters for the one to Gorky from December 1898. Mark in one color what Chekhov praises and in another what he criticizes. Is there anything in the second color that Gorky couldn't find on his own page? Then ask whether you would have wanted to get this letter, and what you would have done the next morning.",
    "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
  },
  "tryIt": {
    "title": "A comment that somebody can use",
    "text": "Read a chapter by a writer you don't know. You need an account on {{productName}} to read a whole chapter by another writer and to comment on it. You can also use a page from a friend.\n\nWrite a comment in three parts:\n\n- one thing that works, and where\n- one place where you got lost, bored or doubtful\n- one question\n\nBefore you post it, take out each word that is about the writer and not about the text. Then read it as if somebody had sent it to you. If you would sit down and write after reading it, press the button.",
    "minutes": 10
  },
  "related": [
    "editing-your-own-draft",
    "writing-in-chapters",
    "keeping-the-work-yours"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to give feedback on writing, with examples",
    "description": "How to give constructive feedback on a story: examples before and after, questions to ask a beta reader and what to do with the comments you get.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-83: "How to build a writing habit that survives a busy week", from 7 May 2027.
select pg_temp.schedule_guide_text('keeping-a-writing-habit', 'en', date '2027-05-07', $json${
  "title": "How to build a writing habit that survives a busy week",
  "summary": "A filled-in writing week, a goal small enough to keep and a way back after you miss a few days.",
  "subtitle": "How to find time to write, how small a goal can be and what to do after two weeks of nothing, with one week filled in.",
  "area": "serial-writing",
  "level": "first_steps",
  "order": 3,
  "minutes": 12,
  "intro": "To build a writing habit, choose a moment that already exists in your day, write something very small in it and come back after the days when you didn't. That's all of it. The coming back matters most.\n\nMany of us believe that real writers sit down each morning full of ideas. Some do. Others write in a parked car, on the bus or on Sunday nights when the dishes are done, and nobody can see the difference in the book.\n\nSo you don't have to become another person first. You only have to find out when the person you are already has twenty minutes.",
  "steps": [
    {
      "heading": "Anthony Trollope's writing routine: a watch and a cup of coffee",
      "body": "Anthony Trollope had a full-time job at the post office, and he wrote dozens of novels beside it. In [his autobiography](/s/an-autobiography-xekicv), he explains how. He was at his table at half past five each morning, with his watch in front of him, and he asked himself for 250 words every quarter of an hour.\n\nThat sounds terrifying. But look at how he made it possible.\n\n- **He had help.** An old servant got extra money for waking him up and bringing the coffee. Trollope says that he may owe more to that man than to anybody else.\n- **He started with something easy.** \"I always began my task by reading the work of the day before.\" It took half an hour, and then he was back inside the story.\n- **He wrote down what he did.** For each book he kept a diary with the number of pages for each day.\n- **He finished early.** By breakfast, he was free.\n\nHe also hunted, played cards and spent weeks abroad. The habit was there so he could have the rest of his life, too.\n\nYou don't need the watch, and half past five is optional. The coffee is worth copying."
    },
    {
      "heading": "How to find time to write",
      "body": "\"When I have time\" is a day that never comes. A better question is what you already do each day without deciding to.\n\nYou come home from school or work. You wait for the pasta water to boil. You sit on a train. You charge your phone. Take one of these and put the writing right behind it.\n\n*After I plug in my phone, I write.*\n\nThe old habit now reminds you of the new one, and you don't have to remember anything. This is sometimes called habit stacking.\n\nTry a few places before you decide. If you are asleep at ten at night, the chair at ten at night is the wrong chair, and that says nothing about your talent. Notice where you forget to look at the time. That is your place.\n\nAnd tell the people you live with. \"I'm writing until eight\" works better than a closed door that nobody understands."
    },
    {
      "heading": "How many words should you write a day?",
      "body": "Less than you think. Choose something so small that you could do it on a bad day, with a cold.\n\n- three lines\n- ten minutes\n- one sentence of dialogue\n- 100 words, about a third of a page in a book\n\nIt looks silly, and it works for two reasons. You can't talk yourself out of three lines. And when you have written three, you are sitting there with a pen in your hand, and a fourth often comes by itself.\n\nOn a good day, write as much as you like. Just don't raise the goal because of it. The small goal is for the bad days.\n\nThe numbers add up more quickly than you would expect. A hundred words, four days a week, are more than 20,000 words in a year. That is a short book, or ten long stories, made of small pieces that nobody noticed."
    },
    {
      "heading": "A writing schedule for one week, filled in",
      "body": "Here is how a week could look for somebody who is 16, goes to school and has a little brother. The plan is four days, after dinner, ten minutes.\n\n- **Monday:** 12 minutes. Milo gets to the shop. 140 words.\n- **Tuesday:** nothing. Math test tomorrow.\n- **Wednesday:** 10 minutes. I only read Monday again and changed the dog into a cat.\n- **Thursday:** 25 minutes! He lied to her. I didn't know he would. 380 words.\n- **Friday:** nothing. Birthday.\n- **Saturday:** 4 minutes on my phone, on the bus. Wrote down what the woman next to me said.\n- **Sunday:** nothing. Forgot.\n\nIs that a good week? Yes. It has four days in it, 520 words of story, a cat and a stolen sentence.\n\nLook at Wednesday and Saturday. Reading and changing something is writing. So is listening on the bus. If you count only new words, you will think that you failed on the two days that made Thursday possible."
    },
    {
      "heading": "What to do after you miss a day, or a month",
      "body": "You will miss days. It happens to each of us, and it doesn't break anything. In a study at University College London in 2009, people needed about 66 days on average before a new habit felt automatic. Some needed far more, and some far less. Missing one day made no real difference.\n\nWhat does stop people is the feeling afterward. *I've ruined it. I have to make up for it. I'll start again properly in January.*\n\nSo have a way back ready before you need it.\n\n- Don't catch up. Yesterday's words are gone, and today only needs its own.\n- Make the first day back smaller than usual. One sentence.\n- Read the last page that you liked, and change a word in it. Now you are in.\n\nIf it has been a month, tell the story to somebody, or to your phone, in two minutes. You will hear what still interests you, and that is where to go on.\n\nA pause can be part of the work, too. Nobody has to write through an exam week or a sad one."
    },
    {
      "heading": "Leave something for tomorrow",
      "body": "Most of the trouble happens in the first three minutes. You can take care of them the day before.\n\n**Stop in the middle.** Put the pen down while you still know what comes next. Some people even stop in the middle of a sentence.\n\n**Leave a note to yourself.** Something like: *She opens the box. It's empty, but it smells of oranges.*\n\n**Leave the page open.** On the desk, on the screen, wherever you will walk past it.\n\nIf you write in chapters and people read along, there is another pull that helps. Somebody is waiting. Choose a day that you can keep in a bad month, even if it is only one Sunday in four, and keep a chapter in reserve for the week when everything goes wrong. Readers forgive slow. They find it harder to follow when they never know."
    },
    {
      "heading": "Keep count, if you like counting",
      "body": "Some people love to see a row of marks grow. A paper calendar and a pen are enough. Trollope had his diary.\n\nOn {{productName}}, you can choose how many days a week you want to write. Go to Settings, then Reading, and look for \"Writing days\". A day counts when you save new words, and only you can see it. A day when you only read or cut isn't counted there, but it is still a writing day. The setting asks you for days, so three lines are worth as much as three pages.\n\nChoose fewer days than you hope for. If you say three and write four, you will feel wonderful on Sunday. If you say seven and write four, you will have written exactly the same amount and feel bad about it.\n\nAnd if counting makes you nervous, don't. Some writers do their best work when nobody keeps score, not even they themselves. The habit is there to bring you to the page. If the number starts to be more important than the story, close it for a while."
    },
    {
      "heading": "When a writing routine isn't your thing",
      "body": "Not everybody works in small daily pieces. Some people write nothing for weeks and then disappear into a story for a whole weekend. If you finish things that way, it is a habit, too, with a slower heartbeat. Protect those weekends.\n\nIf you can't write at a fixed time because your days are never the same, use a signal in place of a clock. One song. One mug. The same corner of the library. After a while, the song knows what it is for.\n\nIf writing alone is the hard part, sit down with somebody. Two people, twenty minutes, no talking, and then one line each read aloud. Writers call this a writing sprint.\n\nChange your way of doing it when it stops working. A habit is only a path that you have walked often enough to find in the dark. You can always walk another one."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks for a plan and then a week. Fill in yours before you read somebody else's. This one belongs to a father of two who drives a delivery van.\n\n**After what?** After I park the van and before I get out.\n\n**How small?** Five lines, into my phone.\n\n**How many days?** Three.\n\n**My way back:** one line about what I saw today.\n\n**What happened:** Monday, five lines. Tuesday, my wife called, nothing. Wednesday, I stayed in the van for half an hour, and the ice cream melted. Friday, one line: *A woman signed for a parcel and hugged it.*\n\n**What I'm changing:** no ice cream on Wednesdays. And I want to know what was in the parcel.\n\nHe did three days, exactly as he planned. But the last line is the one to look at. The habit gave him one minute of writing on Friday, and in it he found a story."
    }
  ],
  "example": {
    "title": "An Autobiography",
    "author": "Anthony Trollope",
    "text": "Read chapter 7, where Trollope explains the diary that he made for each book. Notice what he does when he has been lazy for a day or two. Then decide how much of it you would like to have in your own life. He is very strict, and he is having more fun than he admits.",
    "link": "/s/an-autobiography-xekicv"
  },
  "tryIt": {
    "title": "One week",
    "text": "Write four short lines.\n\n- After what will I write?\n- How small is it?\n- How many days this week?\n- What is my way back when I miss one?\n\nThen do the week, and put down one line for each day, also for the days with nothing in them.\n\nOn the last day, change one thing in the plan. Make it easier, not harder.\n\nIf you want to begin right now, set a timer for ten minutes and start a story on {{productName}} with a free account. That's Monday done.",
    "minutes": 10
  },
  "related": [
    "beating-writers-block",
    "writing-in-chapters",
    "finding-a-story-idea"
  ],
  "author": "robert",
  "picks": [],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "How to build a writing habit: a sample week and small goals",
    "description": "How to build a writing habit or routine: find time to write, set a small daily goal, see a sample week and come back after you miss a few days.",
    "hidden": false
  }
}$json$::jsonb);

-- S1-E11-84: "Copyright for writers: how to keep your work yours", from 14 May 2027.
select pg_temp.schedule_guide_text('keeping-the-work-yours', 'en', date '2027-05-14', $json${
  "title": "Copyright for writers: how to keep your work yours",
  "summary": "What belongs to you the moment you write it, and what to read before you publish it anywhere.",
  "subtitle": "What copyright protects, what a website or a contest may ask for, and small habits that help if somebody copies you.",
  "area": "start",
  "level": "first_steps",
  "order": 6,
  "minutes": 13,
  "intro": "A story is yours from the moment you write it down. In most countries, copyright begins by itself. You don't have to register anything, pay anybody or put a © at the bottom of the page.\n\nWhat can go wrong usually happens later, when we press *I agree* without reading, or when we have no copy of our own. Both are easy to prevent.\n\nThis guide is for writers, in plain words. Laws differ from one country to another, so it can't tell you what to do in a real dispute. For that, ask a lawyer, a writers' organization or, if you are under 18, begin with an adult you trust.",
  "steps": [
    {
      "heading": "Copyright and A Christmas Carol: what happened to Dickens",
      "body": "In December 1843, Charles Dickens published [*A Christmas Carol*](/s/a-christmas-carol-classic). A few weeks later, a cheap magazine was selling its own version, with small changes. Dickens went to court. The judge didn't even need to hear his lawyer.\n\n> \"The pirates,\" he wrote to a friend, \"are beaten flat.\"\n\nHe had won. Then he found out that he had to pay all his own costs himself. A couple of years later, when it happened again, he decided not to go to court. He wrote that he had been treated \"as if I were the robber instead of the robbed\".\n\nThere are two things in this story that are still useful.\n\n- **The story was his,** and the changes that the others had made didn't make it theirs.\n- **Being right can be expensive.** So it's good to have simple ways to protect your work, long before anybody needs a judge.\n\nIt also shows what copying couldn't do. Nobody remembers the name of that magazine."
    },
    {
      "heading": "What does copyright protect?",
      "body": "Copyright protects the way you wrote something. It doesn't protect the idea behind it.\n\n**Usually protected:** your sentences, your poem, your chapters, your characters when they are drawn in detail, and the drafts in your drawer.\n\n**Usually not protected:** an idea, a title, a single common phrase, a fact, or a type of story.\n\nLet's say that you write about a girl who repairs watches and finds one that was buried with her grandfather. Somebody else may write about a girl who repairs watches. They may not take your pages, change her name and call it theirs.\n\nThat can feel unfair, and it is also a gift. If ideas belonged to people, nobody could write another ghost story. It means that you may use a boarding school for wizards, too, as long as the school, the people and the sentences are your own.\n\nSo don't worry too much about telling somebody your idea. Give two people the same one, and you get two stories."
    },
    {
      "heading": "What is a license? How you give permission to publish",
      "body": "When you publish somewhere, you give a permission. It is often called a license. A website needs one, because it can't show your story to anybody without it.\n\nThe important question is how big the permission is. Compare these two. Both are invented.\n\n**Small:** *You keep your copyright. You allow us to show your story on this site for as long as you leave it here.*\n\n**Large:** *You give us all rights in your story, in every form, forever, and we may change it and pass it on.*\n\nWith the first, you can take your story home tomorrow. With the second, you may have to ask somebody else before you can publish your own book.\n\nThe large one isn't always wrong. A publisher who pays well may ask for a lot, and you may say yes. But it should be a decision that you made, and you should know what you got for it."
    },
    {
      "heading": "What to look for in the terms of a website or contest",
      "body": "Few people read every line. If you have five minutes, search the page for these words.\n\n- **\"exclusive\"**: may you publish the same story somewhere else? *Non-exclusive* means yes.\n- **\"all rights\", \"assign\" or \"transfer\"**: do you still own it afterward?\n- **\"perpetual\" or \"irrevocable\"**: does the permission end when you delete the story?\n- **\"modify\", \"adapt\" or \"translate\"**: may they change it?\n- **\"train\", \"AI\" or \"machine learning\"**: what may they feed it to?\n- **\"entries\"**: in a contest, do they want rights in every story that is sent in, or only in the winners?\n\nIf a word is there, it isn't automatically bad. Read the sentence around it. If you don't understand it, ask them. A fair answer in plain words is a good sign, and no answer is also an answer.\n\nSave a copy of the terms on the day you agree. They may be different next year. If you are under 18, read them with a parent or guardian before you send anything to a contest or sign a contract."
    },
    {
      "heading": "If you publish online, will a magazine still take it?",
      "body": "This surprises many writers. Some magazines, contests and publishers only take work that has never been published, and for many of them a public web page counts, even if only nine people read it.\n\nSo decide before you press the button.\n\n- **You want readers now.** Publish it. For most stories, being read is the point.\n- **You want to send it to a magazine or a contest first.** Read their rules and look for the words \"previously unpublished\" or \"first rights\". Keep it private until they have answered.\n- **You want both.** Publish one story and send another. Or show the beginning to a few people and keep the rest.\n\nYou can always go from private to public. The way back is harder. Taking a story down doesn't make it unpublished in everybody's eyes.\n\nA book is another matter. Many books began as chapters online. If somebody wants to publish yours one day, tell them honestly where it has been."
    },
    {
      "heading": "What we may do with your story here, and what we may not",
      "body": "You should ask us the same questions. These are the short answers, and you can find them again on [Writers' rights](/help/writers-rights). The [terms](/legal/terms) have the long ones.\n\n**You keep every right in what you write.** You give {{productName}} a permission to store your story and show it to the readers you choose. It isn't exclusive, so you can publish the story anywhere else, and it ends when you delete the story. Copies can stay in our backups for up to 30 days after that.\n\n**We may not** sell it, print it, translate it, change it or give it to others for their own purposes. If we ever want more, we have to ask you first, separately and in writing. One exception: if a story is reported and our moderators can't read its language, a machine may translate it for them, only to decide on the report. We don't use it to train AI and don't let anybody else use it for that.\n\n**We never change your words.** If a passage breaks the law or the rules, a moderator can hide the story, change its settings or cut out that passage. You are told why, and you can appeal.\n\n**You decide who reads it.** In Story settings, choose Public, Unlisted, which means only people with the link, or Private.\n\nNobody can promise that a page on the internet will never be copied. We make it harder, and a screenshot still works. That's true of any site, and it is good to know before you publish something very personal."
    },
    {
      "heading": "Keep a copy, and a trail",
      "body": "The best protection is boring. Have your own copy, and be able to show how the story grew.\n\n- Keep it in two places. A phone can fall into a lake.\n- Keep your drafts, also the bad ones. Somebody who copied you has only the last version.\n- Send a finished story to a friend. Now there is a date on it.\n\nOn {{productName}}, you can download your stories as Word or PDF files whenever you like. Go to Settings and look for \"Download stories\". Your drafts come with them. Do it when you finish something, or on the first day of each month.\n\nYou may have heard that you should mail yourself a copy and leave the envelope closed. People call it \"poor man's copyright\". It won't give you more rights than you already have. Drafts and dates are easier, and you can still read them.\n\nIn some countries, you can also register a work. In the United States, for example, a registration can be necessary before you go to court. Most stories never need it."
    },
    {
      "heading": "What to do if somebody copies your story",
      "body": "Your heart will beat fast. Do these things in this order, and don't write to the person first.\n\n1. **Save what you see.** Take screenshots with the address and the date.\n2. **Compare.** Put the two texts side by side and mark what is the same. The same idea is allowed. The same sentences are another matter.\n3. **Tell the site where the copy is.** Most have a form for it. Say which work is yours, where the copy is and how you can show that yours is older. The form may ask for your real name, and some sites pass it on to the other person. If you are under 18, fill it in with an adult you trust.\n4. **Ask for help** if it doesn't stop, or if there is money in it.\n\nIf it happens here, use the Report button and choose \"Copyright\", or \"Copied from a published work\" if the text comes from a book or an article. A person reads it, and the other writer can answer. That is fair, because sometimes the two of you really did have the same idea on the same rainy weekend.\n\nThe same rules protect other writers from us. A quote should be short and name the author and the source. Passing somebody else's words off as your own is called plagiarism. Fan fiction needs its own words and a label, and it can't be sold. If you use a passage by somebody else and hope that nobody notices, you know the answer already."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to read the rules of one place where you might publish. Try yours first. These rules are invented, for a contest called The Blue Lamp.\n\n> By sending us a story, you confirm that it is your own work and hasn't been published before. You keep your copyright. We may publish the winning stories on our website for one year. We may use all entries in any form to promote the contest.\n\n**Do I keep it?** Yes. It says so.\n\n**What may they do?** Show the winners for a year. That's fair.\n\n**When does it end?** After a year for the winners. For the last sentence, it doesn't say.\n\n**What would I ask?** \"What does *in any form* mean, and does it include the stories that don't win?\"\n\n**My decision:** I'll write to them. If they say that they only mean the title and a few lines, I'll send the story. If they don't answer, I'll send it somewhere else, and I'll keep it private until then, because it must not be published before.\n\nIt took seven minutes. The story took three months."
    }
  ],
  "example": {
    "title": "A Christmas Carol",
    "author": "Charles Dickens",
    "text": "Read the first chapter, and then think of all the films, plays and cartoons you know in which a bitter man is visited by three ghosts. The book is so old that its copyright has ended, so anybody may use it now. This is called the public domain. A new translation or film of it can still have its own copyright. Which of them only borrowed the idea, and which made something new with it? You may do the same.",
    "link": "/s/a-christmas-carol-classic"
  },
  "tryIt": {
    "title": "Five minutes with the small print",
    "text": "Choose a website, a contest or a magazine where you might send a story. Open its rules and answer four questions, one line each.\n\n- Do I keep my copyright?\n- What may they do with the story?\n- When does the permission end?\n- What would I ask them?\n\nThen write down your decision.\n\nYou can start with us. Read the short version of the [terms](/legal/terms) and [Writers' rights](/help/writers-rights), and see whether you can answer all four. If you can't, write to us, because then we haven't been clear enough.",
    "minutes": 10
  },
  "related": [
    "giving-and-getting-feedback",
    "editing-your-own-draft",
    "writing-in-chapters"
  ],
  "author": "robert",
  "picks": [
    "write"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "Copyright for writers: who owns a story you publish online?",
    "description": "Is your story protected by copyright? What writers own, what to check in the terms of a website or contest and what to do if somebody copies you.",
    "hidden": false
  }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.schedule_guide_text(text, text, date, jsonb);
