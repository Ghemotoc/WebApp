/*
 * Migration: one full guide, "Show, don't tell", instead of two short ones (S1-E11-69; Robert,
 * 23 Dec 2026: the guides are "very basic, they don't say anything").
 *
 * What it does:
 *   1. "Show and tell" keeps its address, /guides/scenes-and-structure/show-and-tell, and gets the
 *      full text and title from the day of the release.
 *   2. It takes the place of "Show, then tell (a little)" among the three guides on an empty Write
 *      page.
 *   3. "Show, then tell (a little)" leaves the guide lists and the sitemap, in English and Romanian.
 *      Its texts stay, so staff can restore them.
 *   4. The full guide comes in Romanian and the eight other languages at the same time, so nobody loses
 *      a guide in their language.
 *   5. The next translated guide comes with it: making-characters-people-care-about (S1-E18-17).
 * Its address and its older Help address forward with a 301 (src/features/guides/lib/
 * movedHelpPages.ts), so the texts and the forwards go live together, without a date in the code.
 * What stays: a guide that staff changed. Running the file twice adds nothing the second time.
 * Guarded by supabase/tests/database/694-show-dont-tell-guide.test.sql.
 */

/* ---------- 1. The step that gives a guide its new text ---------- */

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

/* ---------- 2. The full guide ---------- */

select pg_temp.schedule_guide_text('show-and-tell', 'en', public.romania_today(), $json${
  "title": "Show, don't tell: when to show and when to tell",
  "summary": "See the same moment told, shown and overdone, and learn to choose between them.",
  "subtitle": "What \"show, don't tell\" means, eight pairs to compare, and one flat paragraph rewritten step by step.",
  "area": "scenes-and-structure",
  "level": "first_steps",
  "order": 2,
  "minutes": 13,
  "intro": "\"Show, don't tell\" means giving readers something they can see or hear, and letting them work out the feeling. \"She was angry\" tells. \"She put the plate down so hard the fork jumped\" shows.\n\nIt is probably the most repeated advice in writing, and it is half of a good idea. Books that people love are full of telling. They tell us that ten years went by, that nobody liked the uncle, that the town was never the same again.\n\nSo you can do both. The interesting part is choosing, and nobody else can choose for your story. What follows is a way to try it out on a page of your own.",
  "steps": [
    {
      "heading": "See one writer do both: A Christmas Carol",
      "body": "Charles Dickens wants us to know that Scrooge is mean with money. Near the start of [*A Christmas Carol*](/s/a-christmas-carol-classic) he simply says so, at the top of his voice.\n\n> Oh! But he was a tight-fisted hand at the grind-stone, Scrooge! a squeezing, wrenching, grasping, scraping, clutching, covetous, old sinner!\n\nThat is telling, and it is wonderful. You can hear somebody enjoying himself.\n\nA page later we are in Scrooge's office on a freezing afternoon, with the clerk who works for him.\n\n> Scrooge had a very small fire, but the clerk's fire was so very much smaller that it looked like one coal.\n\nThat is showing. The clerk can't add more coal, because Scrooge keeps the coal-box in his own room. So the clerk puts on his scarf and tries to warm himself at the candle.\n\nLook at what each one does. The first gives us an opinion of Scrooge. The second gives us one coal, and we form the opinion ourselves. We also start to like the clerk, and nobody asked us to.\n\nDickens tells first, because he wants to get on with it. Then he slows down where he wants us to feel the cold."
    },
    {
      "heading": "Pick a detail that means something",
      "body": "Showing isn't the same as describing. A long list of what is in a room can be as flat as \"she was sad\". A useful detail does two jobs: we can see it, and it tells us something about somebody.\n\nHere is a kitchen, three ways.\n\n- **\"The kitchen was nice.\"** We can't see it.\n- **\"The kitchen had white walls, a table and four chairs.\"** We can see it, and we have learned nothing.\n- **\"The table had four chairs, and one of them was full of old mail.\"** Now somebody is missing, or somebody has stopped expecting guests.\n\nThe third one isn't prettier. It has a question in it.\n\nTo find a detail like that, ask what this person would notice today, in this mood. Someone who is hungry sees the bread. Someone who is about to move out sees the marks on the door where the children were measured.\n\nOne of these is often enough. If you have three good ones, keep the one you would remember tomorrow."
    },
    {
      "heading": "Show, don't tell: eight pairs to compare",
      "body": "First comes what we want readers to know, then one way to let them see it. Yours will be different, because your people are.\n\n- **He was angry.** He folded the letter smaller and smaller until it wouldn't fold.\n- **She was nervous.** She read the sign on the door, then read it again.\n- **They were poor.** They turned the heating on when the doorbell rang.\n- **He was lonely.** He asked the delivery driver how the roads were.\n- **She was proud of him.** She had told the neighbors by lunchtime.\n- **He was lying.** He gave her the exact time, and she hadn't asked for it.\n- **It was cold.** The dog wouldn't get off her feet.\n- **They were in love.** Both of them had missed the bus, and neither had mentioned it.\n\nNotice how few of them use a face or a heartbeat. Clenched fists, racing hearts and tears are where most of us go first, and readers have seen them so often that they hardly see them now. What somebody does with an ordinary thing, like a letter or a doorbell, belongs to that person.\n\nA pair can also go the other way. \"The dog wouldn't get off her feet\" could mean that the dog is worried about her. The sentences around it decide."
    },
    {
      "heading": "Rewrite a flat paragraph, step by step",
      "body": "Ines is 14. Her parents have separated, and today she sees her father's new apartment for the first time. Here is a first draft.\n\n> Ines was nervous. The apartment was small and sad. She could see that her dad was trying hard, and she felt sorry for him. They ate pizza and she pretended to be happy.\n\nIt tells us five feelings in four sentences. Start by underlining each one: *nervous, sad, trying hard, sorry, pretended*. Then ask what you would see if you were standing in the room.\n\n- **Trying hard.** He has bought new things for her visit.\n- **Sad.** There is one of everything, or two at most.\n- **Pretended.** She says something kind that isn't quite true.\n\nNow write it with only those.\n\n> There were two plates, two forks and two glasses. One of the plates still had its price on the back.\n>\n> \"I wasn't sure what you'd want,\" her dad said. He had ordered three pizzas.\n>\n> \"This is great,\" said Ines. She turned her plate the right way up and put it down quickly, so he wouldn't see that she had seen.\n\nNo feeling is named, and we have more of them than before. There is even a new one. She is protecting him, which the first draft never knew.\n\nThat happens a lot. When you look for something to show, you find out what the scene is about."
    },
    {
      "heading": "Filter words: take out the person who is looking",
      "body": "Some words quietly put a window between the reader and the scene: *she saw, he noticed, she heard, he felt, she realized*. Writers call them filter words. We are already looking through her eyes, so we don't need to be told that she has them.\n\n- **With the window:** Ines noticed that there was a price on the plate.\n- **Without it:** The plate still had its price on the back.\n\n- **With the window:** She heard her dad drop something in the kitchen, and she felt worried.\n- **Without it:** Something broke in the kitchen. \"I'm fine,\" her dad called, before she had asked.\n\nThe second version is closer, and usually shorter.\n\nKeep the word when the noticing is the event. \"She saw him\" after a year apart is a whole moment in three words, and it would be a pity to improve it."
    },
    {
      "heading": "When telling is better",
      "body": "A story that shows everything never gets to lunch. Telling is how you travel.\n\n- **To cross time.** \"She went every second weekend until the summer.\"\n- **To give a fact nobody needs to feel.** \"The apartment was twenty minutes away by tram.\"\n- **When we have seen it already.** If you have shown one bad dinner, the next three can be \"dinner was the same\".\n- **When the thing is so big that plain words are stronger.** \"His brother didn't come home.\" A page of tears would make it smaller.\n- **When your storyteller is good company.** Dickens could show us that Scrooge is mean. He also likes telling us, and we like listening.\n\nTo decide, ask whether something changes in this moment. If a person leaves the room different from how they came in, stay and show it. If they only get from Monday to Thursday, tell it and go.\n\nFairy tales tell nearly everything, and people have passed them on for centuries. If you love that sound, use it."
    },
    {
      "heading": "Show, then tell a little",
      "body": "The two work well together. After you have shown a moment, one plain sentence can make it bigger, because it says something the scene couldn't.\n\n> She turned her plate the right way up and put it down quickly, so he wouldn't see that she had seen. It was the first time she had looked after him, and not the other way around.\n\nThe last sentence tells. It doesn't repeat what we saw, it says where this moment sits in her life. Compare it with this one:\n\n> She turned her plate the right way up and put it down quickly, so he wouldn't see that she had seen. She felt sorry for him and didn't want to hurt his feelings.\n\nHere the second sentence explains the first. We had already understood, and now it feels as if the writer was afraid we hadn't.\n\nSo when you find a feeling right after a good detail, cover it with your hand and read the passage without it. If nothing is lost, let it go. If something is lost, you have found a sentence worth keeping."
    },
    {
      "heading": "What too much showing looks like",
      "body": "Once you enjoy showing, it is easy to show everything at once.\n\n> Ines's heart hammered. Her palms were damp. She swallowed hard, bit her lip and twisted the strap of her bag around her white knuckles as a shiver ran down her back.\n\nShe is only ringing a doorbell. Six signs of the same feeling don't make her six times as nervous. They make us wonder what is behind the door, and it is a man with three pizzas.\n\nHere are two ways out.\n\n- **Keep one, and make it hers.** \"Ines practiced her smile on the doorbell.\"\n- **Tell it, and move on.** \"Ines was nervous all the way up the stairs.\"\n\nThe second is plain telling, and there is nothing wrong with it. It gets her to the door in nine words, and the plates are waiting inside.\n\nReaders look harder at whatever you spend time on. If you show a small thing for half a page, they will expect it to matter later. Sometimes that is exactly the trick you want."
    },
    {
      "heading": "Try it on your own page",
      "body": "Take one page you have already written and go through it once.\n\n1. Underline each feeling that is named.\n2. Mark the one place where something changes for somebody.\n3. Show that place. Let a detail carry the feeling you underlined.\n4. Look at the rest. Anything that only gets us there can be told, and probably made shorter.\n5. Read it aloud and see where you get bored. You are your own first reader.\n\nIf you write on {{productName}}, change the page itself, without making a copy first. The editor keeps earlier versions of a chapter for 90 days. Open \"History\", choose the version from before you started, and it marks what you added and what you removed. That comparison is a good teacher. If the new page is mostly added words, you may have shown too much. If you liked the old one better, you can restore it.\n\nOn paper, use a second color.\n\nDo this when a draft is finished rather than while you are writing it. In a first draft, \"she was sad\" is a perfectly good note to yourself. It marks the place where you will come back."
    },
    {
      "heading": "A sample answer to the exercise",
      "body": "The exercise below asks you to show that somebody is waiting for news, without using the word. Write yours first if you can. This is one way it could go.\n\n> Mr. Osei cleaned the oven. He cleaned the shelf above the oven. He picked up the phone, looked at the front of it and at the back of it, and put it down exactly where it had been.\n>\n> \"You could go for a walk,\" said his wife.\n>\n> \"It's going to rain.\"\n>\n> They both looked at the window. The sun lay across the whole floor.\n\n**What is shown?** A person who can't sit still and won't go far from the phone. The reason he gives is so bad that we know there is another one.\n\n**What is told?** Nothing yet. A next line could be: \"It was the ninth day.\" Five words of telling, and the clean oven looks different.\n\n**What is left out?** What the news is. You know it, and the reader wants to. That is a good place to stop a first page."
    }
  ],
  "example": {
    "title": "A Christmas Carol",
    "author": "Charles Dickens",
    "text": "Read the first pages and stop at the clerk's fire. Up to there Dickens mostly tells us about Scrooge: what he is like, and how people in the street avoid him. Then the office door is open and we watch. Notice which parts you remember an hour later, and whether they were told or shown. It may not be the ones you expect.",
    "link": "/s/a-christmas-carol-classic"
  },
  "tryIt": {
    "title": "Waiting for news",
    "text": "Somebody is at home, waiting for news. Show it in 80 to 120 words. Don't use the words *wait*, *nervous*, *worried* or *news*, and don't say what the news is.\n\nThen add one sentence of telling at the end. It should say something the scene can't, such as how long this has been going on.\n\nRead both versions, with the last sentence and without it. Keep the one you like better.\n\nTo keep it, start a new story on {{productName}} and leave it as a draft. The next page is where the phone rings.",
    "minutes": 15
  },
  "related": [
    "writing-dialogue",
    "making-characters-people-care-about",
    "editing-your-own-draft"
  ],
  "author": "robert",
  "picks": [
    "hub"
  ],
  "reviewBy": "2027-12-22",
  "search": {
    "title": "Show, don't tell: examples, and when to tell instead",
    "description": "What \"show, don't tell\" means, with eight examples to compare, a flat paragraph rewritten step by step and the moments when telling works better.",
    "hidden": false
  }
}$json$::jsonb);

/* ---------- 3. Its place on the empty Write page ---------- */

-- Only the version this file added: staff's own versions keep the places staff gave them.
update public.cms_versions as versions
set content = jsonb_set(versions.content, '{picks}', versions.content -> 'picks' || '["write"]')
where versions.content_kind = 'guide' and versions.entry_key = 'show-and-tell'
  and versions.user_id is null and versions.status = 'published'
  and versions.content -> 'steps' -> 0 ->> 'heading' = $heading$See one writer do both: A Christmas Carol$heading$
  and not versions.content -> 'picks' ? 'write';

/* ---------- 4. The guide in the other languages (S1-E18-17) ---------- */

/*
 * pg_temp.publish_guide_translation: publishes one guide in one language from today, or
 * from the first day when the English guide and the guides it leads to ("related") are on the site.
 * A temporary function, gone at the end of this file.
 * Inputs: the guide's address, the language and the translated content.
 * The places that staff picked for the guide ("picks") come from the English guide.
 * Does nothing when the English guide was taken down, when staff worked on this translation, or when
 * the same text is there already.
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create function pg_temp.publish_guide_translation(guide_key text, guide_language text,
  guide_content jsonb)
returns void
language plpgsql
as $$
declare
  english_version public.cms_versions;
  new_version public.cms_versions;
  first_day date;
  content_problems text[];
begin
  -- Step 1: the English guide on show, or the first one still to come.
  select versions.* into english_version
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = guide_key
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by (versions.show_from <= public.romania_today()) desc,
    case when versions.show_from <= public.romania_today() then versions.show_from end desc,
    versions.show_from, versions.published_at desc
  limit 1;
  if not found or english_version.is_removal then
    return;
  end if;
  -- Step 2: stop when staff worked on this translation, or when the text is there already.
  if exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = 'guide' and versions.entry_key = guide_key
      and versions.language_code = guide_language
      and (versions.user_id is not null
           or versions.content -> 'steps' = guide_content -> 'steps')
  ) then
    return;
  end if;
  -- Step 3: the first day, today unless this guide or one it leads to is still to come in English.
  select greatest(public.romania_today(), english_version.show_from, max(related_first.first_day))
  into first_day
  from (
    select min(versions.show_from) as first_day
    from public.cms_versions as versions
    where versions.content_kind = 'guide' and versions.language_code = 'en'
      and versions.status = 'published' and not versions.is_removal
      and versions.entry_key in (select jsonb_array_elements_text(guide_content -> 'related'))
    group by versions.entry_key) as related_first;
  -- Step 4: publish it, with the English guide's picks.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values ('guide', guide_key, null, guide_language,
    guide_content || jsonb_build_object('picks',
      coalesce(english_version.content -> 'picks', '[]'::jsonb)),
    'published', first_day, clock_timestamp())
  returning * into new_version;
  -- Step 5: the same checks as the Publish button; a problem undoes the whole migration.
  content_problems := public.cms_content_problems(new_version);
  if cardinality(content_problems) > 0 then
    raise exception 'The guide % in % has problems: %', guide_key, guide_language, content_problems
      using errcode = 'check_violation';
  end if;
end;
$$;

-- ro: „Arată, nu spune”: când arăți și când spui
select pg_temp.publish_guide_translation('show-and-tell', 'ro', $json${
 "title": "„Arată, nu spune”: când arăți și când spui",
 "summary": "Vezi același moment spus, arătat și exagerat și învață să alegi între ele.",
 "subtitle": "Ce înseamnă „arată, nu spune”, opt perechi de comparat și un paragraf plat rescris pas cu pas.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "„Arată, nu spune” înseamnă să le dai cititorilor ceva ce pot vedea sau auzi și să-i lași să-și dea singuri seama de sentiment. „Era furioasă” spune. „A trântit farfuria pe masă de a sărit furculița” arată.\n\nE probabil sfatul cel mai repetat din scris și e jumătate dintr-o idee bună. Cărțile pe care oamenii le iubesc sunt pline de lucruri spuse. Ne spun că au trecut zece ani, că unchiul nu-i plăcea nimănui, că orașul n-a mai fost niciodată la fel.\n\nDeci poți să le faci pe amândouă. Partea interesantă e alegerea, iar pentru povestea ta nu poate alege altcineva. Mai jos găsești un mod de a încerca pe o pagină de-a ta.",
 "steps": [
  {
   "heading": "Uite cum le face pe amândouă un scriitor: Colind de Crăciun",
   "body": "Charles Dickens vrea să știm că Scrooge e zgârcit. Aproape de începutul din [*Colind de Crăciun*](/s/a-christmas-carol-classic) o spune pur și simplu, cât îl ține gura.\n\n> O, dar ce mână strânsă avea Scrooge ăsta! Un păcătos bătrân și hapsân, care storcea, smulgea, înșfăca, râcâia, strângea și tot mai voia!\n\nAsta înseamnă să spui și e minunat. Se aude cât de bine se distrează cineva.\n\nO pagină mai încolo suntem în biroul lui Scrooge, într-o după-amiază geroasă, cu funcționarul care lucrează pentru el.\n\n> Scrooge avea un foc foarte mic, dar focul funcționarului era cu atât mai mic, încât părea făcut dintr-un singur cărbune.\n\nAsta înseamnă să arăți. Funcționarul nu poate să mai pună cărbuni, pentru că Scrooge ține lada la el în cameră. Așa că își pune fularul și încearcă să se încălzească la lumânare.\n\nUite ce face fiecare. Primul fragment ne dă o părere despre Scrooge. Al doilea ne dă un cărbune, iar părerea ne-o facem noi. Începe să ne placă și funcționarul, deși nu ne-a cerut-o nimeni.\n\nDickens întâi spune, pentru că vrea să meargă mai departe. Apoi încetinește acolo unde vrea să simțim frigul."
  },
  {
   "heading": "Alege un detaliu care înseamnă ceva",
   "body": "A arăta nu e același lucru cu a descrie. O listă lungă cu ce se află într-o cameră poate fi la fel de plată ca „era tristă”. Un detaliu bun face două lucruri: îl vedem și ne spune ceva despre cineva.\n\nIată o bucătărie în trei feluri.\n\n- **„Bucătăria era drăguță.”** N-o vedem.\n- **„Bucătăria avea pereți albi, o masă și patru scaune.”** O vedem și n-am aflat nimic.\n- **„La masă erau patru scaune, iar unul era plin cu scrisori vechi.”** Acum lipsește cineva sau cineva nu mai așteaptă musafiri.\n\nA treia nu e mai frumoasă. Are în ea o întrebare.\n\nCa să găsești un asemenea detaliu, întreabă ce ar observa omul acesta azi, în starea asta. Cine e flămând vede pâinea. Cine urmează să se mute vede semnele de pe tocul ușii, unde erau măsurați copiii.\n\nDe multe ori ajunge unul singur. Dacă ai trei bune, păstrează-l pe cel pe care ți l-ai aminti mâine."
  },
  {
   "heading": "„Arată, nu spune”: opt perechi de comparat",
   "body": "Întâi vine ce vrem să afle cititorii, apoi un fel de a-i lăsa să vadă. Ale tale o să fie altfel, pentru că și oamenii tăi sunt alții.\n\n- **Era furios.** A împăturit scrisoarea tot mai mic, până n-a mai mers.\n- **Avea emoții.** A citit anunțul de pe ușă, apoi l-a mai citit o dată.\n- **Erau săraci.** Dădeau drumul la căldură când suna cineva la ușă.\n- **Se simțea singur.** L-a întrebat pe curier cum sunt drumurile.\n- **Era mândră de el.** Până la prânz aflaseră toți vecinii.\n- **Mințea.** I-a spus ora exactă, iar ea nu-l întrebase.\n- **Era frig.** Câinele nu se mai dădea jos de pe picioarele ei.\n- **Erau îndrăgostiți.** Pierduseră amândoi autobuzul și niciunul nu pomenise de asta.\n\nObservă cât de puține folosesc o față sau bătăi de inimă. Pumnii strânși, inimile care bubuie și lacrimile sunt primul lucru la care ne gândim cei mai mulți, iar cititorii le-au văzut atât de des, că aproape nu le mai văd. Ce face cineva cu un lucru obișnuit, o scrisoare sau o sonerie, e doar al lui.\n\nO pereche poate însemna și altceva. „Câinele nu se mai dădea jos de pe picioarele ei” poate vrea să spună că își face griji pentru ea. Hotărăsc propozițiile din jur."
  },
  {
   "heading": "Rescrie un paragraf plat, pas cu pas",
   "body": "Ines are 14 ani. Părinții ei s-au despărțit, iar azi vede pentru prima dată apartamentul nou al tatălui. Iată o primă ciornă.\n\n> Ines avea emoții. Apartamentul era mic și trist. Vedea că tatăl ei se străduiește și îi era milă de el. Au mâncat pizza, iar ea s-a prefăcut că e fericită.\n\nNe spune cinci sentimente în patru propoziții. Începe prin a le sublinia: *emoții, trist, se străduiește, milă, s-a prefăcut*. Apoi întreabă ce ai vedea dacă ai sta în cameră.\n\n- **Se străduiește.** A cumpărat lucruri noi pentru vizita ei.\n- **Trist.** Din toate e câte unul, cel mult două.\n- **S-a prefăcut.** Spune ceva drăguț, care nu e chiar adevărat.\n\nAcum scrie totul doar cu ele.\n\n> Erau două farfurii, două furculițe și două pahare. Una dintre farfurii mai avea prețul lipit pe spate.\n>\n> – N-am știut ce ți-ar plăcea, a zis tata. Comandase trei pizza.\n>\n> – E super, a zis Ines. Și-a întors farfuria cu fața în sus și a pus-o repede pe masă, ca el să nu vadă că văzuse.\n\nNiciun sentiment nu are nume și sunt mai multe decât înainte. A apărut chiar și unul nou. Ea îl protejează, iar prima ciornă n-a știut niciodată asta.\n\nSe întâmplă des. Când cauți ceva de arătat, afli despre ce e scena."
  },
  {
   "heading": "Cuvinte-filtru: scoate-l pe cel care se uită",
   "body": "Unele cuvinte pun pe nesimțite un geam între cititor și scenă: *a văzut, a observat, a auzit, a simțit, și-a dat seama*. Scriitorii le zic cuvinte-filtru. Ne uităm deja prin ochii ei, așa că nu trebuie să ni se spună că îi are.\n\n- **Cu geam:** Ines a observat că pe farfurie era un preț.\n- **Fără geam:** Farfuria mai avea prețul lipit pe spate.\n\n- **Cu geam:** A auzit că tatăl ei a scăpat ceva în bucătărie și s-a simțit îngrijorată.\n- **Fără geam:** În bucătărie s-a spart ceva. „N-am nimic”, a strigat tata, înainte să întrebe ea.\n\nA doua variantă e mai aproape și, de obicei, mai scurtă.\n\nPăstrează cuvântul când tocmai faptul că vede e evenimentul. „L-a văzut”, după un an în care au fost departe, e un moment întreg în două cuvinte și ar fi păcat să-l îmbunătățești."
  },
  {
   "heading": "Când e mai bine să spui",
   "body": "O poveste care arată tot nu mai ajunge niciodată la prânz. Când spui, călătorești.\n\n- **Ca să treci peste timp.** „S-a dus acolo o dată la două weekenduri, până la vară.”\n- **Ca să dai o informație pe care nu trebuie s-o simtă nimeni.** „Apartamentul era la douăzeci de minute cu tramvaiul.”\n- **Când am văzut deja.** Dacă ai arătat o cină proastă, următoarele trei pot fi „cina a fost la fel”.\n- **Când lucrul e atât de mare, încât vorbele simple sunt mai puternice.** „Fratele lui nu s-a mai întors acasă.” O pagină de lacrimi l-ar face mai mic.\n- **Când povestitorul e o companie bună.** Dickens ar putea doar să ne arate că Scrooge e zgârcit. Îi place și să ne-o spună, iar nouă ne place să-l ascultăm.\n\nCa să hotărăști, întreabă dacă se schimbă ceva în momentul acela. Dacă un om iese din cameră altfel decât a intrat, rămâi și arată. Dacă ajunge doar de luni până joi, spune și mergi mai departe.\n\nBasmele spun aproape tot, iar oamenii le dau mai departe de sute de ani. Dacă îți place cum sună, folosește și tu."
  },
  {
   "heading": "Arată, apoi spune puțin",
   "body": "Cele două merg bine împreună. După ce ai arătat un moment, o singură propoziție simplă îl poate face mai mare, pentru că spune ceva ce scena n-a putut.\n\n> Și-a întors farfuria cu fața în sus și a pus-o repede pe masă, ca el să nu vadă că văzuse. Era prima dată când avea ea grijă de el, și nu invers.\n\nUltima propoziție spune. Nu repetă ce am văzut, ci ne arată ce loc are momentul în viața ei. Compară cu asta:\n\n> Și-a întors farfuria cu fața în sus și a pus-o repede pe masă, ca el să nu vadă că văzuse. Îi era milă de el și nu voia să-l rănească.\n\nAici, a doua propoziție o explică pe prima. Înțeleseserăm deja, iar acum pare că autorul s-a temut că n-am înțeles.\n\nAșa că, atunci când găsești un sentiment imediat după un detaliu bun, acoperă-l cu mâna și citește fragmentul fără el. Dacă nu se pierde nimic, renunță la el. Dacă se pierde ceva, ai găsit o propoziție care merită păstrată."
  },
  {
   "heading": "Semne că arăți prea mult",
   "body": "Odată ce îți place să arăți, e ușor să arăți totul deodată.\n\n> Inima lui Ines bubuia. Avea palmele umede. A înghițit în sec, și-a mușcat buza și și-a răsucit cureaua genții în jurul degetelor albite, în timp ce un fior îi cobora pe spate.\n\nEa doar sună la o ușă. Șase semne ale aceluiași sentiment nu-i dau emoții de șase ori mai mari. Ne fac să ne întrebăm ce e după ușă, iar acolo e un om cu trei pizza.\n\nIată două ieșiri.\n\n- **Păstrează unul și fă-l să fie al ei.** „Ines și-a repetat zâmbetul în fața soneriei.”\n- **Spune și mergi mai departe.** „Ines a avut emoții tot drumul pe scări.”\n\nA doua doar spune și nu e nimic rău în asta. O duce până la ușă în opt cuvinte, iar farfuriile așteaptă înăuntru.\n\nCititorii se uită mai atent la lucrurile pe care zăbovești. Dacă arăți un lucru mic pe o jumătate de pagină, se așteaptă să conteze mai târziu. Uneori exact asta vrei."
  },
  {
   "heading": "Încearcă pe pagina ta",
   "body": "Ia o pagină pe care ai scris-o deja și treci prin ea o dată.\n\n1. Subliniază fiecare sentiment care are nume.\n2. Marchează singurul loc în care se schimbă ceva pentru cineva.\n3. Arată locul acela. Lasă un detaliu să ducă sentimentul subliniat.\n4. Uită-te la rest. Ce ne aduce doar până acolo poate fi spus și, probabil, scurtat.\n5. Citește cu voce tare și vezi unde te plictisești. Primul tău cititor ești tu.\n\nDacă scrii pe {{productName}}, schimbă chiar pagina, fără să faci întâi o copie. Editorul păstrează 90 de zile versiunile mai vechi ale unui capitol. Deschide „Istoric”, alege versiunea dinainte să începi și îți marchează ce ai adăugat și ce ai scos. Comparația asta te învață multe. Dacă pagina nouă are mai ales cuvinte adăugate, poate că ai arătat prea mult. Dacă îți plăcea mai mult cea veche, o poți aduce înapoi.\n\nPe hârtie, folosește a doua culoare.\n\nFă asta când ciorna e gata, nu în timp ce o scrii. Într-o primă ciornă, „era tristă” e o notiță foarte bună pentru tine. Marchează locul în care o să te întorci."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să arăți că cineva așteaptă o veste, fără să folosești cuvântul. Scrie-l întâi pe al tău, dacă poți. Ar putea ieși așa.\n\n> Domnul Osei a curățat cuptorul. A curățat și raftul de deasupra cuptorului. A luat telefonul, s-a uitat la el pe față și pe spate și l-a pus exact unde fusese.\n>\n> – Ai putea să ieși la o plimbare, a zis soția lui.\n>\n> – O să plouă.\n>\n> S-au uitat amândoi pe fereastră. Soarele se întindea pe toată podeaua.\n\n**Ce e arătat?** Un om care nu poate sta locului și nu vrea să se îndepărteze de telefon. Motivul pe care îl dă e atât de slab, că știm că mai e unul.\n\n**Ce e spus?** Încă nimic. Următorul rând ar putea fi: „Era a noua zi.” Patru cuvinte care spun, iar cuptorul curat arată altfel.\n\n**Ce lipsește?** Care e vestea. Tu știi, iar cititorul vrea să afle. E un loc bun în care să închei o primă pagină."
  }
 ],
 "example": {
  "title": "Colind de Crăciun",
  "author": "Charles Dickens",
  "text": "Citește primele pagini și oprește-te la focul funcționarului. Până acolo, Dickens mai mult ne spune despre Scrooge: cum e și cum îl ocolesc oamenii pe stradă. Apoi ușa biroului e deschisă și privim. Observă ce părți îți amintești după o oră și dacă au fost spuse sau arătate. S-ar putea să nu fie cele la care te aștepți.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "În așteptarea unei vești",
  "text": "Cineva e acasă și așteaptă o veste. Arată asta în 80 până la 120 de cuvinte. Nu folosi cuvintele *a aștepta*, *emoții*, *îngrijorat* sau *veste* și nu spune care e vestea.\n\nApoi adaugă la sfârșit o propoziție care spune. Să spună ceva ce scena nu poate, de exemplu de cât timp durează.\n\nCitește ambele variante, cu ultima propoziție și fără ea. Păstreaz-o pe cea care îți place mai mult.\n\nCa s-o păstrezi, începe o poveste nouă pe {{productName}} și las-o ca ciornă. Pe pagina următoare sună telefonul.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Arată, nu spune: exemple și când e mai bine să spui",
  "description": "Ce înseamnă „arată, nu spune”: opt exemple de comparat, un paragraf plat rescris pas cu pas și momentele în care e mai bine să spui.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Gestalta eller berätta? ”Show, don’t tell” i praktiken
select pg_temp.publish_guide_translation('show-and-tell', 'sv', $json${
 "title": "Gestalta eller berätta? ”Show, don’t tell” i praktiken",
 "summary": "Se samma ögonblick berättat, visat och överdrivet, och lär dig välja mellan dem.",
 "subtitle": "Vad ”show, don’t tell” betyder, åtta par att jämföra och ett platt stycke som skrivs om steg för steg.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "”Show, don’t tell”, visa i stället för att berätta, betyder att du ger läsaren något att se eller höra och låter henne räkna ut känslan. ”Hon var arg” berättar. ”Hon ställde ner tallriken så hårt att gaffeln hoppade” visar.\n\nDet är nog det råd som upprepas mest när folk pratar om att skriva, och det är hälften av en bra idé. Böcker som människor älskar är fulla av berättande. De berättar att tio år gick, att ingen tyckte om farbrodern, att staden aldrig blev sig lik igen.\n\nSå du kan göra båda. Det intressanta är att välja, och ingen annan kan välja åt din berättelse. Här får du ett sätt att prova på en egen sida.",
 "steps": [
  {
   "heading": "Se en författare göra båda: En julsaga",
   "body": "Charles Dickens vill att vi ska veta att Scrooge är snål. Nära början av [*En julsaga*](/s/a-christmas-carol-classic) säger han det rakt ut, för full hals.\n\n> Åh, men vilken hårdhänt gnidare han var, Scrooge! En pressande, vridande, gripande, skrapande, roffande, girig gammal syndare!\n\nDet är att berätta, och det är underbart. Man hör att någon har roligt.\n\nEn sida senare är vi på Scrooges kontor en iskall eftermiddag, tillsammans med kontoristen som arbetar åt honom.\n\n> Scrooge hade en mycket liten brasa, men kontoristens brasa var så mycket mindre att den såg ut som en enda kolbit.\n\nDet är att visa. Kontoristen kan inte lägga på mer kol, för Scrooge har kollåren inne hos sig. Så han tar på sig halsduken och försöker värma sig vid ljuset.\n\nTitta på vad de gör var för sig. Det första ger oss en åsikt om Scrooge. Det andra ger oss en kolbit, och åsikten bildar vi själva. Vi börjar också tycka om kontoristen, och det har ingen bett oss om.\n\nDickens berättar först, för han vill komma vidare. Sedan saktar han in där han vill att vi ska känna kylan."
  },
  {
   "heading": "Välj en detalj som betyder något",
   "body": "Att visa är inte samma sak som att beskriva. En lång lista på vad som finns i ett rum kan vara lika platt som ”hon var ledsen”. En användbar detalj gör två saker: vi ser den, och den säger något om någon.\n\nHär är ett kök på tre sätt.\n\n- **”Köket var trevligt.”** Vi ser det inte.\n- **”Köket hade vita väggar, ett bord och fyra stolar.”** Vi ser det och har inte fått veta något.\n- **”Vid bordet stod fyra stolar, och en av dem var full av gammal post.”** Nu är det någon som saknas, eller någon som har slutat vänta sig gäster.\n\nDen tredje är inte vackrare. Den har en fråga i sig.\n\nFör att hitta en sådan detalj frågar du vad just den här personen skulle lägga märke till i dag, på det här humöret. Den som är hungrig ser brödet. Den som snart ska flytta ser strecken på dörrkarmen där barnen mättes.\n\nOfta räcker det med en. Har du tre bra, behåll den som du skulle minnas i morgon."
  },
  {
   "heading": "Visa i stället för att berätta: åtta par att jämföra",
   "body": "Först kommer det vi vill att läsaren ska veta, sedan ett sätt att låta henne se det. Dina blir annorlunda, för dina människor är andra.\n\n- **Han var arg.** Han vek brevet mindre och mindre tills det inte gick att vika mer.\n- **Hon var nervös.** Hon läste skylten på dörren och läste den en gång till.\n- **De var fattiga.** De satte på värmen när det ringde på dörren.\n- **Han var ensam.** Han frågade budet hur det var på vägarna.\n- **Hon var stolt över honom.** Vid lunch visste alla grannar om det.\n- **Han ljög.** Han gav henne det exakta klockslaget, och hon hade inte frågat.\n- **Det var kallt.** Hunden vägrade flytta sig från hennes fötter.\n- **De var kära.** Båda hade missat bussen, och ingen av dem hade nämnt det.\n\nLägg märke till hur få av dem som använder ett ansikte eller ett hjärtslag. Knutna nävar, bultande hjärtan och tårar är dit de flesta av oss går först, och läsarna har sett dem så ofta att de knappt ser dem längre. Vad någon gör med en vanlig sak, som ett brev eller en ringklocka, är bara den personens.\n\nEtt par kan också betyda något annat. ”Hunden vägrade flytta sig från hennes fötter” kan betyda att hunden är orolig för henne. Meningarna runt omkring avgör."
  },
  {
   "heading": "Skriv om ett platt stycke, steg för steg",
   "body": "Ines är 14. Hennes föräldrar har separerat, och i dag ser hon sin pappas nya lägenhet för första gången. Här är ett första utkast.\n\n> Ines var nervös. Lägenheten var liten och sorglig. Hon såg att pappa verkligen ansträngde sig, och hon tyckte synd om honom. De åt pizza och hon låtsades vara glad.\n\nDet berättar om fem känslor på fyra meningar. Börja med att stryka under dem: *nervös, sorglig, ansträngde sig, synd om, låtsades*. Fråga sedan vad du skulle se om du stod i rummet.\n\n- **Ansträngde sig.** Han har köpt nya saker inför hennes besök.\n- **Sorglig.** Det finns en av allt, eller högst två.\n- **Låtsades.** Hon säger något snällt som inte riktigt är sant.\n\nSkriv det nu med bara dem.\n\n> Det fanns två tallrikar, två gafflar och två glas. En av tallrikarna hade prislappen kvar på baksidan.\n>\n> ”Jag visste inte vad du ville ha”, sa pappa. Han hade beställt tre pizzor.\n>\n> ”Det här är toppen”, sa Ines. Hon vände tallriken rätt och ställde ner den fort, så att han inte skulle se att hon hade sett.\n\nIngen känsla nämns, och vi har fler än förut. Det finns till och med en ny. Hon skyddar honom, och det visste inte det första utkastet.\n\nDet händer ofta. När du letar efter något att visa kommer du på vad scenen handlar om."
  },
  {
   "heading": "Filterord: ta bort den som tittar",
   "body": "En del ord sätter i tysthet upp ett fönster mellan läsaren och scenen: *hon såg, han märkte, hon hörde, han kände, hon insåg*. De brukar kallas filterord. Vi tittar redan genom hennes ögon, så ingen behöver tala om att hon har några.\n\n- **Med fönstret:** Ines märkte att det satt en prislapp på tallriken.\n- **Utan:** Tallriken hade prislappen kvar på baksidan.\n\n- **Med fönstret:** Hon hörde pappa tappa något i köket, och hon kände sig orolig.\n- **Utan:** Något gick sönder i köket. ”Det är ingen fara”, ropade pappa innan hon hade frågat.\n\nDen andra versionen är närmare, och oftast kortare.\n\nBehåll ordet när det är själva seendet som händer. ”Hon såg honom”, efter ett år isär, är ett helt ögonblick på tre ord, och det vore synd att förbättra det."
  },
  {
   "heading": "När det är bättre att berätta",
   "body": "En berättelse som visar allt hinner aldrig fram till lunch. Det är berättandet du reser med.\n\n- **För att hoppa över tid.** ”Hon åkte dit varannan helg fram till sommaren.”\n- **För att ge fakta som ingen behöver känna något för.** ”Lägenheten låg tjugo minuter bort med spårvagn.”\n- **När vi redan har sett det.** Har du visat en dålig middag kan de tre nästa bli ”middagen var likadan”.\n- **När det är så stort att enkla ord är starkare.** ”Hans bror kom inte hem.” En sida med tårar skulle göra det mindre.\n- **När berättaren är gott sällskap.** Dickens kunde ha visat oss att Scrooge är snål. Han tycker också om att berätta det, och vi tycker om att lyssna.\n\nFör att välja frågar du om något förändras i just det här ögonblicket. Går någon ut ur rummet annorlunda än hon kom in, stanna då och visa det. Ska hon bara ta sig från måndag till torsdag, berätta och gå vidare.\n\nSagor berättar nästan allt, och folk har fört dem vidare i hundratals år. Älskar du hur det låter, använd det."
  },
  {
   "heading": "Visa, och berätta sedan lite",
   "body": "De två fungerar bra ihop. När du har visat ett ögonblick kan en enkel mening göra det större, för den säger något som scenen inte kunde.\n\n> Hon vände tallriken rätt och ställde ner den fort, så att han inte skulle se att hon hade sett. Det var första gången det var hon som tog hand om honom, och inte tvärtom.\n\nDen sista meningen berättar. Den upprepar inte det vi såg, den säger var i hennes liv ögonblicket hör hemma. Jämför med den här:\n\n> Hon vände tallriken rätt och ställde ner den fort, så att han inte skulle se att hon hade sett. Hon tyckte synd om honom och ville inte såra honom.\n\nHär förklarar den andra meningen den första. Vi hade redan förstått, och nu känns det som om den som skrev var rädd att vi inte hade det.\n\nSå när du hittar en känsla precis efter en bra detalj, håll handen över den och läs stycket utan. Går inget förlorat, låt den gå. Går något förlorat har du hittat en mening som är värd att behålla."
  },
  {
   "heading": "Så ser det ut när man visar för mycket",
   "body": "När man väl tycker om att visa är det lätt att visa allt på en gång.\n\n> Ines hjärta hamrade. Hennes handflator var fuktiga. Hon svalde hårt, bet sig i läppen och snodde väskans rem runt sina vita knogar medan en rysning gick längs ryggen.\n\nHon ringer bara på en dörr. Sex tecken på samma känsla gör henne inte sex gånger så nervös. De får oss att undra vad som finns bakom dörren, och det är en man med tre pizzor.\n\nHär är två vägar ut.\n\n- **Behåll ett, och gör det till hennes.** ”Ines övade in sitt leende framför ringklockan.”\n- **Berätta det och gå vidare.** ”Ines var nervös hela vägen uppför trapporna.”\n\nDet andra är rent berättande, och det är inget fel på det. Det tar henne till dörren på sju ord, och tallrikarna väntar där inne.\n\nLäsare tittar noggrannare på det du lägger tid på. Visar du en liten sak i en halv sida väntar de sig att den ska få betydelse längre fram. Ibland är det precis det tricket du vill åt."
  },
  {
   "heading": "Prova på en egen sida",
   "body": "Ta en sida som du redan har skrivit och gå igenom den en gång.\n\n1. Stryk under varje känsla som nämns.\n2. Markera det enda ställe där något förändras för någon.\n3. Visa det stället. Låt en detalj bära känslan du strök under.\n4. Titta på resten. Sådant som bara tar oss dit kan berättas, och antagligen kortas.\n5. Läs högt och märk var du får tråkigt. Du är din egen första läsare.\n\nSkriver du på {{productName}} kan du ändra på själva sidan utan att göra en kopia först. Redigeraren sparar äldre versioner av ett kapitel i 90 dagar. Öppna ”Historik”, välj versionen från innan du började, så markerar den vad du lade till och vad du tog bort. Den jämförelsen är en bra lärare. Består den nya sidan mest av tillagda ord har du kanske visat för mycket. Tyckte du bättre om den gamla kan du återställa den.\n\nPå papper tar du en andra färg.\n\nGör det här när ett utkast är färdigt och inte medan du skriver det. I ett första utkast är ”hon var ledsen” en alldeles utmärkt anteckning till dig själv. Den märker ut stället som du ska komma tillbaka till."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "I övningen här nedanför ska du visa att någon väntar på besked, utan att använda ordet. Skriv din först om du kan. Så här skulle det kunna bli.\n\n> Herr Osei gjorde ren ugnen. Han gjorde ren hyllan ovanför ugnen. Han tog upp telefonen, tittade på framsidan och på baksidan och lade den exakt där den hade legat.\n>\n> ”Du kan väl ta en promenad”, sa hans fru.\n>\n> ”Det blir regn.”\n>\n> De tittade på fönstret båda två. Solen låg över hela golvet.\n\n**Vad visas?** En person som inte kan sitta still och inte vill gå långt från telefonen. Skälet han anger är så dåligt att vi förstår att det finns ett annat.\n\n**Vad berättas?** Inget än. Nästa rad skulle kunna vara: ”Det var den nionde dagen.” Fem ord som berättar, och den rena ugnen ser annorlunda ut.\n\n**Vad är utelämnat?** Vad beskedet handlar om. Du vet det, och läsaren vill veta. Det är ett bra ställe att sluta en första sida på."
  }
 ],
 "example": {
  "title": "En julsaga",
  "author": "Charles Dickens",
  "text": "Läs de första sidorna och stanna vid kontoristens brasa. Fram till dit berättar Dickens mest om Scrooge: hurdan han är och hur folk på gatan undviker honom. Sedan står kontorsdörren öppen och vi tittar på. Märk vilka delar du minns en timme senare och om de berättades eller visades. Det är kanske inte de du tror.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "I väntan på besked",
  "text": "Någon är hemma och väntar på besked. Visa det på 80 till 120 ord. Använd inte orden *vänta*, *nervös*, *orolig* eller *besked*, och säg inte vad beskedet är.\n\nLägg sedan till en berättande mening på slutet. Den ska säga något som scenen inte kan, till exempel hur länge det här har pågått.\n\nLäs båda versionerna, med den sista meningen och utan. Behåll den du tycker bäst om.\n\nVill du spara den börjar du en ny berättelse på {{productName}} och låter den ligga som utkast. På nästa sida ringer telefonen.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell: exempel, och när du hellre berättar",
  "description": "Vad ”show, don’t tell” betyder: åtta exempel att jämföra, ett platt stycke som skrivs om steg för steg och när det är bättre att berätta.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: «Show, don’t tell»: når du viser, og når du forteller
select pg_temp.publish_guide_translation('show-and-tell', 'nb', $json${
 "title": "«Show, don’t tell»: når du viser, og når du forteller",
 "summary": "Se det samme øyeblikket fortalt, vist og overdrevet, og lær å velge mellom dem.",
 "subtitle": "Hva «show, don’t tell» betyr, åtte par å sammenligne og ett flatt avsnitt som skrives om steg for steg.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "«Show, don’t tell», vis i stedet for å fortelle, betyr at du gir leseren noe å se eller høre og lar henne finne ut hva følelsen er. «Hun var sint» forteller. «Hun satte tallerkenen så hardt ned at gaffelen hoppet» viser.\n\nDet er nok det rådet som gjentas oftest når folk snakker om å skrive, og det er halvparten av en god idé. Bøker folk elsker, er fulle av fortelling. De forteller at det gikk ti år, at ingen likte onkelen, at byen aldri ble den samme igjen.\n\nSå du kan gjøre begge deler. Det spennende er å velge, og ingen andre kan velge for din fortelling. Her får du en måte å prøve det på, på en side du har skrevet selv.",
 "steps": [
  {
   "heading": "Se en forfatter gjøre begge deler: Et juleeventyr",
   "body": "Charles Dickens vil at vi skal vite at Scrooge er gjerrig. Nær begynnelsen av [*Et juleeventyr*](/s/a-christmas-carol-classic) sier han det rett ut, av full hals.\n\n> Å, men for en hardhendt gnier han var, Scrooge! En klemmende, vridende, gripende, skrapende, grafsende, grådig gammel synder!\n\nDet er å fortelle, og det er vidunderlig. Du kan høre at noen koser seg.\n\nEn side senere er vi på kontoret til Scrooge en iskald ettermiddag, sammen med kontoristen som arbeider for ham.\n\n> Scrooge hadde en svært liten ild på peisen, men kontoristens var så mye mindre at den så ut som ett eneste kullstykke.\n\nDet er å vise. Kontoristen kan ikke legge på mer kull, for Scrooge har kullkassen inne hos seg. Så han tar på seg skjerfet og prøver å varme seg ved lyset.\n\nSe på hva hver av dem gjør. Den første gir oss en mening om Scrooge. Den andre gir oss ett kullstykke, og meningen danner vi oss selv. Vi begynner også å like kontoristen, og det har ingen bedt oss om.\n\nDickens forteller først, for han vil videre. Så senker han farten der han vil at vi skal kjenne kulda."
  },
  {
   "heading": "Velg en detalj som betyr noe",
   "body": "Å vise er ikke det samme som å beskrive. En lang liste over hva som finnes i et rom, kan være like flat som «hun var trist». En nyttig detalj gjør to ting: Vi ser den, og den sier oss noe om noen.\n\nHer er et kjøkken på tre måter.\n\n- **«Kjøkkenet var hyggelig.»** Vi ser det ikke.\n- **«Kjøkkenet hadde hvite vegger, et bord og fire stoler.»** Vi ser det og har ikke fått vite noe.\n- **«Ved bordet sto fire stoler, og en av dem var full av gammel post.»** Nå er det noen som mangler, eller noen som har sluttet å vente gjester.\n\nDen tredje er ikke penere. Den har et spørsmål i seg.\n\nFor å finne en slik detalj spør du hva akkurat denne personen ville ha lagt merke til i dag, i dette humøret. Den som er sulten, ser brødet. Den som snart skal flytte, ser strekene på dørkarmen der barna ble målt.\n\nOfte er én nok. Har du tre gode, beholder du den du ville ha husket i morgen."
  },
  {
   "heading": "Vis i stedet for å fortelle: åtte par å sammenligne",
   "body": "Først kommer det vi vil at leseren skal vite, så én måte å la henne se det på. Dine blir annerledes, for menneskene dine er andre.\n\n- **Han var sint.** Han brettet brevet mindre og mindre til det ikke gikk lenger.\n- **Hun var nervøs.** Hun leste skiltet på døra og leste det en gang til.\n- **De var fattige.** De skrudde på varmen når det ringte på.\n- **Han var ensom.** Han spurte budet hvordan det var på veiene.\n- **Hun var stolt av ham.** Før lunsj visste alle naboene det.\n- **Han løy.** Han ga henne det nøyaktige klokkeslettet, og hun hadde ikke spurt.\n- **Det var kaldt.** Hunden ville ikke gå ned fra føttene hennes.\n- **De var forelsket.** Begge hadde mistet bussen, og ingen av dem hadde nevnt det.\n\nLegg merke til hvor få av dem som bruker et ansikt eller et hjerteslag. Knyttede never, hamrende hjerter og tårer er der de fleste av oss går først, og leserne har sett dem så ofte at de knapt ser dem lenger. Det noen gjør med en vanlig ting, som et brev eller en ringeklokke, er bare den personens.\n\nEt par kan også bety noe annet. «Hunden ville ikke gå ned fra føttene hennes» kan bety at hunden er urolig for henne. Setningene rundt avgjør."
  },
  {
   "heading": "Skriv om et flatt avsnitt, steg for steg",
   "body": "Ines er 14. Foreldrene hennes har gått fra hverandre, og i dag ser hun farens nye leilighet for første gang. Her er et førsteutkast.\n\n> Ines var nervøs. Leiligheten var liten og trist. Hun så at pappa virkelig anstrengte seg, og hun syntes synd på ham. De spiste pizza, og hun lot som om hun var glad.\n\nDet forteller oss om fem følelser på fire setninger. Begynn med å streke under dem: *nervøs, trist, anstrengte seg, synd på, lot som*. Spør så hva du ville ha sett hvis du sto i rommet.\n\n- **Anstrengte seg.** Han har kjøpt nye ting til besøket hennes.\n- **Trist.** Det finnes én av alt, eller høyst to.\n- **Lot som.** Hun sier noe snilt som ikke er helt sant.\n\nSkriv det nå med bare dem.\n\n> Det var to tallerkener, to gafler og to glass. En av tallerkenene hadde fortsatt prislappen på baksiden.\n>\n> «Jeg visste ikke hva du ville ha», sa pappa. Han hadde bestilt tre pizzaer.\n>\n> «Dette er kjempefint», sa Ines. Hun snudde tallerkenen riktig vei og satte den fort ned, så han ikke skulle se at hun hadde sett.\n\nIngen følelse er nevnt, og vi har flere enn før. Det er til og med en ny. Hun beskytter ham, og det visste ikke førsteutkastet.\n\nDet skjer ofte. Når du leter etter noe å vise, finner du ut hva scenen handler om."
  },
  {
   "heading": "Filterord: ta bort den som ser",
   "body": "Noen ord setter i stillhet et vindu mellom leseren og scenen: *hun så, han merket, hun hørte, han følte, hun skjønte*. De kalles gjerne filterord. Vi ser allerede gjennom øynene hennes, så ingen trenger å si at hun har dem.\n\n- **Med vinduet:** Ines merket at det var en prislapp på tallerkenen.\n- **Uten:** Tallerkenen hadde fortsatt prislappen på baksiden.\n\n- **Med vinduet:** Hun hørte at pappa mistet noe på kjøkkenet, og hun følte seg urolig.\n- **Uten:** Noe knuste på kjøkkenet. «Det går bra», ropte pappa før hun hadde spurt.\n\nDen andre versjonen er nærmere, og som regel kortere.\n\nBehold ordet når det er selve synet som er hendelsen. «Hun så ham», etter et år fra hverandre, er et helt øyeblikk på tre ord, og det ville være synd å forbedre det."
  },
  {
   "heading": "Når det er bedre å fortelle",
   "body": "En fortelling som viser alt, kommer aldri fram til lunsj. Det er fortellingen du reiser med.\n\n- **For å hoppe over tid.** «Hun dro dit annenhver helg fram til sommeren.»\n- **For å gi en opplysning ingen trenger å føle noe for.** «Leiligheten lå tjue minutter unna med trikken.»\n- **Når vi har sett det før.** Har du vist én dårlig middag, kan de tre neste være «middagen var som sist».\n- **Når det er så stort at enkle ord er sterkere.** «Broren hans kom ikke hjem.» En side med tårer ville ha gjort det mindre.\n- **Når fortelleren er godt selskap.** Dickens kunne ha vist oss at Scrooge er gjerrig. Han liker også å fortelle det, og vi liker å høre på.\n\nFor å velge spør du om noe forandrer seg i akkurat dette øyeblikket. Går noen ut av rommet annerledes enn hun kom inn, blir du og viser det. Skal hun bare fra mandag til torsdag, forteller du det og går videre.\n\nEventyr forteller nesten alt, og folk har gitt dem videre i hundrevis av år. Elsker du den lyden, så bruk den."
  },
  {
   "heading": "Vis, og fortell så litt",
   "body": "De to virker godt sammen. Når du har vist et øyeblikk, kan én enkel setning gjøre det større, for den sier noe scenen ikke kunne.\n\n> Hun snudde tallerkenen riktig vei og satte den fort ned, så han ikke skulle se at hun hadde sett. Det var første gang det var hun som passet på ham, og ikke omvendt.\n\nDen siste setningen forteller. Den gjentar ikke det vi så, den sier hvor i livet hennes øyeblikket hører til. Sammenlign med denne:\n\n> Hun snudde tallerkenen riktig vei og satte den fort ned, så han ikke skulle se at hun hadde sett. Hun syntes synd på ham og ville ikke såre ham.\n\nHer forklarer den andre setningen den første. Vi hadde allerede skjønt det, og nå virker det som om den som skrev, var redd for at vi ikke hadde det.\n\nSå når du finner en følelse rett etter en god detalj, holder du hånden over den og leser avsnittet uten. Er ingenting tapt, lar du den gå. Er noe tapt, har du funnet en setning som er verdt å beholde."
  },
  {
   "heading": "Slik ser det ut når du viser for mye",
   "body": "Når du først liker å vise, er det lett å vise alt på en gang.\n\n> Hjertet til Ines hamret. Håndflatene var fuktige. Hun svelget tungt, bet seg i leppa og tvinnet veskereima rundt de hvite knokene mens det gikk en skjelving nedover ryggen.\n\nHun ringer bare på en dør. Seks tegn på samme følelse gjør henne ikke seks ganger så nervøs. De får oss til å lure på hva som er bak døra, og det er en mann med tre pizzaer.\n\nHer er to veier ut.\n\n- **Behold ett, og gjør det til hennes.** «Ines øvde på smilet sitt foran ringeklokka.»\n- **Fortell det og gå videre.** «Ines var nervøs hele veien opp trappene.»\n\nDet andre er ren fortelling, og det er ikke noe galt i det. Det får henne til døra på sju ord, og tallerkenene venter der inne.\n\nLeserne ser nøyere på det du bruker tid på. Viser du en liten ting i en halv side, venter de at den skal bety noe senere. Noen ganger er det akkurat det trikset du er ute etter."
  },
  {
   "heading": "Prøv på en side du har skrevet",
   "body": "Ta en side du allerede har skrevet, og gå gjennom den én gang.\n\n1. Strek under hver følelse som er nevnt.\n2. Merk av det ene stedet der noe forandrer seg for noen.\n3. Vis det stedet. La en detalj bære følelsen du streket under.\n4. Se på resten. Det som bare får oss dit, kan fortelles, og sikkert gjøres kortere.\n5. Les høyt og merk hvor du kjeder deg. Du er din egen første leser.\n\nSkriver du på {{productName}}, endrer du selve siden uten å lage en kopi først. Redigeringen tar vare på eldre versjoner av et kapittel i 90 dager. Åpne «Historikk», velg versjonen fra før du begynte, så merker den hva du la til, og hva du tok bort. Den sammenligningen er en god lærer. Er den nye siden mest nye ord, har du kanskje vist for mye. Likte du den gamle bedre, kan du gjenopprette den.\n\nPå papir bruker du en farge til.\n\nGjør dette når et utkast er ferdig, og ikke mens du skriver det. I et førsteutkast er «hun var trist» en helt utmerket beskjed til deg selv. Den merker av stedet du skal komme tilbake til."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "I øvelsen nedenfor skal du vise at noen venter på en beskjed, uten å bruke ordet. Skriv din først hvis du kan. Slik kunne det ha blitt.\n\n> Herr Osei vasket stekeovnen. Han vasket hylla over stekeovnen. Han tok opp telefonen, så på forsiden og på baksiden og la den nøyaktig der den hadde ligget.\n>\n> «Du kunne jo gå en tur», sa kona hans.\n>\n> «Det blir regn.»\n>\n> De så på vinduet begge to. Sola lå over hele gulvet.\n\n**Hva er vist?** En person som ikke klarer å sitte stille, og som ikke vil gå langt fra telefonen. Grunnen han gir, er så dårlig at vi vet at det finnes en annen.\n\n**Hva er fortalt?** Ingenting ennå. Neste linje kunne være: «Det var den niende dagen.» Fem ord som forteller, og den rene stekeovnen ser annerledes ut.\n\n**Hva er utelatt?** Hva beskjeden er. Du vet det, og leseren vil vite det. Det er et godt sted å slutte en førsteside."
  }
 ],
 "example": {
  "title": "Et juleeventyr",
  "author": "Charles Dickens",
  "text": "Les de første sidene og stopp ved ilden til kontoristen. Fram til dit forteller Dickens for det meste om Scrooge: hvordan han er, og hvordan folk på gata unngår ham. Så står kontordøra åpen, og vi ser på. Merk deg hvilke deler du husker en time senere, og om de ble fortalt eller vist. Det er kanskje ikke dem du tror.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "I vente på en beskjed",
  "text": "Noen er hjemme og venter på en beskjed. Vis det på 80 til 120 ord. Ikke bruk ordene *vente*, *nervøs*, *urolig* eller *beskjed*, og ikke si hva beskjeden er.\n\nLegg så til én fortellende setning på slutten. Den skal si noe scenen ikke kan, for eksempel hvor lenge dette har pågått.\n\nLes begge versjonene, med den siste setningen og uten. Behold den du liker best.\n\nVil du ta vare på den, begynner du en ny fortelling på {{productName}} og lar den ligge som utkast. På neste side ringer telefonen.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell: eksempler, og når du heller forteller",
  "description": "Hva «show, don’t tell» betyr: åtte eksempler å sammenligne, et flatt avsnitt skrevet om steg for steg, og når det er bedre å fortelle.",
  "hidden": false
 }
}$json$::jsonb);

-- da: »Show, don’t tell«: hvornår du viser, og hvornår du fortæller
select pg_temp.publish_guide_translation('show-and-tell', 'da', $json${
 "title": "»Show, don’t tell«: hvornår du viser, og hvornår du fortæller",
 "summary": "Se det samme øjeblik fortalt, vist og overdrevet, og lær at vælge mellem dem.",
 "subtitle": "Hvad »show, don’t tell« betyder, otte par at sammenligne og ét fladt afsnit, der bliver skrevet om trin for trin.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "»Show, don’t tell«, vis i stedet for at fortælle, betyder, at du giver læseren noget at se eller høre og lader hende regne følelsen ud. »Hun var vred« fortæller. »Hun satte tallerkenen så hårdt ned, at gaflen hoppede« viser.\n\nDet er nok det råd, der oftest bliver gentaget, når folk taler om at skrive, og det er halvdelen af en god idé. Bøger, folk elsker, er fulde af fortælling. De fortæller, at der gik ti år, at ingen kunne lide onklen, at byen aldrig blev den samme igen.\n\nSå du kan gøre begge dele. Det spændende er at vælge, og ingen andre kan vælge for din fortælling. Her får du en måde at prøve det på med en af dine egne sider.",
 "steps": [
  {
   "heading": "Se en forfatter gøre begge dele: Et juleeventyr",
   "body": "Charles Dickens vil have os til at vide, at Scrooge er nærig. Tæt på begyndelsen af [*Et juleeventyr*](/s/a-christmas-carol-classic) siger han det lige ud, af fuld hals.\n\n> Åh, men sikke en hårdhændet gnier han var, Scrooge! En pressende, vridende, gribende, skrabende, ragende, grisk gammel synder!\n\nDet er at fortælle, og det er vidunderligt. Man kan høre, at nogen morer sig.\n\nEn side senere er vi på Scrooges kontor en iskold eftermiddag sammen med den kontorist, der arbejder for ham.\n\n> Scrooge havde en meget lille ild i kaminen, men kontoristens var så meget mindre, at den lignede et enkelt stykke kul.\n\nDet er at vise. Kontoristen kan ikke lægge mere kul på, for Scrooge har kulkassen inde hos sig selv. Så han tager sit halstørklæde på og prøver at varme sig ved lyset.\n\nSe, hvad de hver især gør. Det første giver os en mening om Scrooge. Det andet giver os ét stykke kul, og meningen danner vi os selv. Vi begynder også at kunne lide kontoristen, og det er der ingen, der har bedt os om.\n\nDickens fortæller først, for han vil videre. Så sætter han farten ned dér, hvor han vil have os til at mærke kulden."
  },
  {
   "heading": "Vælg en detalje, der betyder noget",
   "body": "At vise er ikke det samme som at beskrive. En lang liste over, hvad der er i et rum, kan være lige så flad som »hun var ked af det«. En nyttig detalje gør to ting: Vi kan se den, og den fortæller os noget om nogen.\n\nHer er et køkken på tre måder.\n\n- **»Køkkenet var hyggeligt.«** Vi kan ikke se det.\n- **»Køkkenet havde hvide vægge, et bord og fire stole.«** Vi kan se det og har ikke fået noget at vide.\n- **»Ved bordet stod der fire stole, og den ene var fuld af gammel post.«** Nu mangler der nogen, eller også er der nogen, der er holdt op med at vente gæster.\n\nDen tredje er ikke kønnere. Den har et spørgsmål i sig.\n\nFor at finde sådan en detalje spørger du, hvad lige netop den her person ville lægge mærke til i dag, i det her humør. Den, der er sulten, ser brødet. Den, der snart skal flytte, ser stregerne på dørkarmen, hvor børnene blev målt.\n\nTit er én nok. Har du tre gode, beholder du den, du ville kunne huske i morgen."
  },
  {
   "heading": "Vis i stedet for at fortælle: otte par at sammenligne",
   "body": "Først kommer det, vi vil have læseren til at vide, og så én måde at lade hende se det på. Dine bliver anderledes, for dine mennesker er nogle andre.\n\n- **Han var vred.** Han foldede brevet mindre og mindre, til det ikke kunne foldes mere.\n- **Hun var nervøs.** Hun læste skiltet på døren og læste det en gang til.\n- **De var fattige.** De tændte for varmen, når det ringede på døren.\n- **Han var ensom.** Han spurgte buddet, hvordan det var på vejene.\n- **Hun var stolt af ham.** Inden frokost vidste alle naboerne det.\n- **Han løj.** Han gav hende det nøjagtige klokkeslæt, og hun havde ikke spurgt.\n- **Det var koldt.** Hunden ville ikke flytte sig fra hendes fødder.\n- **De var forelskede.** De var begge to kommet for sent til bussen, og ingen af dem havde nævnt det.\n\nLæg mærke til, hvor få af dem der bruger et ansigt eller et hjerteslag. Knyttede næver, hamrende hjerter og tårer er dér, de fleste af os går hen først, og læserne har set dem så tit, at de næsten ikke ser dem mere. Det, nogen gør med en almindelig ting som et brev eller en dørklokke, hører kun til den person.\n\nEt par kan også betyde noget andet. »Hunden ville ikke flytte sig fra hendes fødder« kan betyde, at hunden er bekymret for hende. Sætningerne omkring afgør det."
  },
  {
   "heading": "Skriv et fladt afsnit om, trin for trin",
   "body": "Ines er 14. Hendes forældre er gået fra hinanden, og i dag ser hun sin fars nye lejlighed for første gang. Her er en første kladde.\n\n> Ines var nervøs. Lejligheden var lille og trist. Hun kunne se, at hendes far virkelig gjorde sig umage, og hun havde ondt af ham. De spiste pizza, og hun lod, som om hun var glad.\n\nDen fortæller os om fem følelser på fire sætninger. Begynd med at strege dem under: *nervøs, trist, gjorde sig umage, ondt af, lod som om*. Spørg så, hvad du ville se, hvis du stod i rummet.\n\n- **Gjorde sig umage.** Han har købt nye ting til hendes besøg.\n- **Trist.** Der er én af alting, eller højst to.\n- **Lod som om.** Hun siger noget venligt, der ikke er helt sandt.\n\nSkriv det nu med kun dem.\n\n> Der var to tallerkener, to gafler og to glas. Den ene tallerken havde stadig prisen siddende på bagsiden.\n>\n> »Jeg vidste ikke, hvad du gerne ville have,« sagde hendes far. Han havde bestilt tre pizzaer.\n>\n> »Det er super,« sagde Ines. Hun vendte tallerkenen rigtigt og satte den hurtigt ned, så han ikke skulle se, at hun havde set det.\n\nIngen følelse er nævnt, og vi har flere end før. Der er endda en ny. Hun beskytter ham, og det vidste den første kladde ikke.\n\nDet sker tit. Når du leder efter noget at vise, finder du ud af, hvad scenen handler om."
  },
  {
   "heading": "Filterord: tag den væk, der kigger",
   "body": "Nogle ord sætter i al stilhed et vindue mellem læseren og scenen: *hun så, han bemærkede, hun hørte, han følte, det gik op for hende*. De kaldes gerne filterord. Vi ser allerede gennem hendes øjne, så ingen behøver at fortælle os, at hun har nogen.\n\n- **Med vinduet:** Ines bemærkede, at der sad en pris på tallerkenen.\n- **Uden:** Tallerkenen havde stadig prisen siddende på bagsiden.\n\n- **Med vinduet:** Hun hørte sin far tabe noget i køkkenet, og hun følte sig bekymret.\n- **Uden:** Noget gik i stykker i køkkenet. »Der skete ikke noget,« råbte hendes far, før hun havde spurgt.\n\nDen anden version er tættere på og som regel kortere.\n\nBehold ordet, når det er selve synet, der er begivenheden. »Hun så ham«, efter et år hver for sig, er et helt øjeblik på tre ord, og det ville være synd at forbedre det."
  },
  {
   "heading": "Når det er bedre at fortælle",
   "body": "En fortælling, der viser alt, når aldrig frem til frokost. Det er med fortællingen, du rejser.\n\n- **For at springe tid over.** »Hun tog derhen hver anden weekend frem til sommeren.«\n- **For at give en oplysning, ingen behøver at føle noget ved.** »Lejligheden lå tyve minutter væk med letbanen.«\n- **Når vi har set det før.** Har du vist én dårlig middag, kan de næste tre være »middagen var den samme«.\n- **Når det er så stort, at enkle ord er stærkere.** »Hans bror kom ikke hjem.« En side med tårer ville gøre det mindre.\n- **Når fortælleren er godt selskab.** Dickens kunne have vist os, at Scrooge er nærig. Han kan også lide at fortælle det, og vi kan lide at høre på det.\n\nFor at vælge spørger du, om noget ændrer sig i lige det her øjeblik. Går nogen ud af rummet anderledes, end hun kom ind, så bliv og vis det. Skal hun bare fra mandag til torsdag, så fortæl det og gå videre.\n\nEventyr fortæller næsten alting, og folk har givet dem videre i hundredvis af år. Elsker du den lyd, så brug den."
  },
  {
   "heading": "Vis, og fortæl så lidt",
   "body": "De to arbejder godt sammen. Når du har vist et øjeblik, kan én enkel sætning gøre det større, fordi den siger noget, scenen ikke kunne.\n\n> Hun vendte tallerkenen rigtigt og satte den hurtigt ned, så han ikke skulle se, at hun havde set det. Det var første gang, det var hende, der passede på ham, og ikke omvendt.\n\nDen sidste sætning fortæller. Den gentager ikke det, vi så, den siger, hvor i hendes liv øjeblikket hører til. Sammenlign med den her:\n\n> Hun vendte tallerkenen rigtigt og satte den hurtigt ned, så han ikke skulle se, at hun havde set det. Hun havde ondt af ham og ville ikke såre ham.\n\nHer forklarer den anden sætning den første. Vi havde allerede forstået det, og nu føles det, som om den, der skrev, var bange for, at vi ikke havde.\n\nSå når du finder en følelse lige efter en god detalje, holder du hånden over den og læser stykket uden. Er der ikke gået noget tabt, så lad den gå. Er der gået noget tabt, har du fundet en sætning, der er værd at beholde."
  },
  {
   "heading": "Sådan ser det ud, når man viser for meget",
   "body": "Når man først kan lide at vise, er det let at vise alt på én gang.\n\n> Ines’ hjerte hamrede. Hendes håndflader var fugtige. Hun sank en klump, bed sig i læben og snoede taskens rem om sine hvide knoer, mens en gysen løb ned ad ryggen.\n\nHun ringer bare på en dør. Seks tegn på den samme følelse gør hende ikke seks gange så nervøs. De får os til at spekulere på, hvad der er bag døren, og det er en mand med tre pizzaer.\n\nHer er to veje ud.\n\n- **Behold ét, og gør det til hendes.** »Ines øvede sit smil foran dørklokken.«\n- **Fortæl det, og gå videre.** »Ines var nervøs hele vejen op ad trapperne.«\n\nDet andet er ren fortælling, og det er der ikke noget galt med. Det får hende hen til døren på otte ord, og tallerkenerne venter indenfor.\n\nLæsere ser grundigere på det, du bruger tid på. Viser du en lille ting i en halv side, venter de, at den får betydning senere. Nogle gange er det netop det trick, du er ude efter."
  },
  {
   "heading": "Prøv det på din egen side",
   "body": "Tag en side, du allerede har skrevet, og gå den igennem én gang.\n\n1. Streg hver følelse under, der er nævnt.\n2. Marker det ene sted, hvor noget ændrer sig for nogen.\n3. Vis det sted. Lad en detalje bære den følelse, du stregede under.\n4. Se på resten. Det, der kun får os derhen, kan fortælles og sikkert gøres kortere.\n5. Læs højt, og mærk, hvor du keder dig. Du er din egen første læser.\n\nSkriver du på {{productName}}, så ret i selve siden uden at lave en kopi først. Editoren gemmer ældre versioner af et kapitel i 90 dage. Åbn »Historik«, vælg versionen fra før, du begyndte, så markerer den, hvad du har tilføjet, og hvad du har fjernet. Den sammenligning er en god lærer. Er den nye side mest tilføjede ord, har du måske vist for meget. Kunne du bedre lide den gamle, kan du gendanne den.\n\nPå papir bruger du en farve mere.\n\nGør det, når en kladde er færdig, og ikke mens du skriver den. I en første kladde er »hun var ked af det« en helt udmærket note til dig selv. Den markerer det sted, du skal vende tilbage til."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "I øvelsen herunder skal du vise, at nogen venter på nyt, uden at bruge ordet. Skriv din først, hvis du kan. Sådan kunne det blive.\n\n> Hr. Osei gjorde ovnen ren. Han gjorde hylden over ovnen ren. Han tog telefonen op, så på forsiden og på bagsiden af den og lagde den præcis dér, hvor den havde ligget.\n>\n> »Du kunne gå en tur,« sagde hans kone.\n>\n> »Det bliver regn.«\n>\n> De så begge to på vinduet. Solen lå hen over hele gulvet.\n\n**Hvad er vist?** Et menneske, der ikke kan sidde stille og ikke vil gå langt fra telefonen. Den grund, han giver, er så dårlig, at vi ved, der er en anden.\n\n**Hvad er fortalt?** Ikke noget endnu. Den næste linje kunne være: »Det var den niende dag.« Fem ord, der fortæller, og den rene ovn ser anderledes ud.\n\n**Hvad er udeladt?** Hvad det er, han venter at høre. Du ved det, og læseren vil vide det. Det er et godt sted at slutte en første side."
  }
 ],
 "example": {
  "title": "Et juleeventyr",
  "author": "Charles Dickens",
  "text": "Læs de første sider, og stop ved kontoristens ild. Indtil da fortæller Dickens mest om Scrooge: hvordan han er, og hvordan folk på gaden undgår ham. Så står kontordøren åben, og vi ser til. Læg mærke til, hvilke dele du kan huske en time senere, og om de blev fortalt eller vist. Det er måske ikke dem, du regner med.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Mens man venter på nyt",
  "text": "Nogen er hjemme og venter på nyt. Vis det på 80 til 120 ord. Brug ikke ordene *vente*, *nervøs*, *bekymret* eller *nyt*, og sig ikke, hvad det handler om.\n\nTilføj så én fortællende sætning til sidst. Den skal sige noget, scenen ikke kan, for eksempel hvor længe det har stået på.\n\nLæs begge versioner, med den sidste sætning og uden. Behold den, du bedst kan lide.\n\nVil du gemme den, begynder du en ny fortælling på {{productName}} og lader den ligge som kladde. På næste side ringer telefonen.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell: eksempler, og hvornår du hellere fortæller",
  "description": "Hvad »show, don’t tell« betyder: otte eksempler at sammenligne, et fladt afsnit skrevet om trin for trin, og hvornår det er bedre at fortælle.",
  "hidden": false
 }
}$json$::jsonb);

-- de: „Show, don’t tell“: wann du zeigst und wann du erzählst
select pg_temp.publish_guide_translation('show-and-tell', 'de', $json${
 "title": "„Show, don’t tell“: wann du zeigst und wann du erzählst",
 "summary": "Sieh denselben Augenblick erzählt, gezeigt und übertrieben, und lern, dazwischen zu wählen.",
 "subtitle": "Was „Show, don’t tell“ bedeutet, acht Paare zum Vergleichen und ein flacher Absatz, Schritt für Schritt neu geschrieben.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "„Show, don’t tell“, also zeigen statt erzählen, heißt: Du gibst etwas zu sehen oder zu hören, und auf das Gefühl kommt man beim Lesen selbst. „Sie war wütend“ erzählt. „Sie stellte den Teller so hart hin, dass die Gabel hüpfte“ zeigt.\n\nEs ist wohl der meistwiederholte Rat zum Schreiben, und er ist die Hälfte einer guten Idee. Bücher, die Menschen lieben, sind voll von Erzähltem. Sie erzählen, dass zehn Jahre vergingen, dass niemand den Onkel mochte, dass die Stadt nie wieder dieselbe war.\n\nDu kannst also beides. Spannend ist die Wahl, und für deine Geschichte kann sie niemand sonst treffen. Hier findest du einen Weg, das an einer eigenen Seite auszuprobieren.",
 "steps": [
  {
   "heading": "Sieh zu, wie einer beides macht: Eine Weihnachtsgeschichte",
   "body": "Charles Dickens will, dass wir wissen, wie geizig Scrooge ist. Ziemlich am Anfang von [*Eine Weihnachtsgeschichte*](/s/a-christmas-carol-classic) sagt er es einfach, aus vollem Hals.\n\n> Oh, was war er für ein Geizkragen, dieser Scrooge! Ein pressender, quetschender, grapschender, kratzender, raffender, habgieriger alter Sünder!\n\nDas ist erzählt, und es ist herrlich. Man hört, dass da jemand Spaß hat.\n\nEine Seite später sind wir an einem eisigen Nachmittag in Scrooges Büro, bei dem Schreiber, der für ihn arbeitet.\n\n> Scrooge hatte ein sehr kleines Feuer, aber das Feuer des Schreibers war noch so viel kleiner, dass es aussah wie eine einzige Kohle.\n\nDas ist gezeigt. Der Schreiber kann keine Kohlen nachlegen, denn der Kohlenkasten steht bei Scrooge im Zimmer. Also bindet er sich den Schal um und versucht, sich an der Kerze zu wärmen.\n\nSchau, was beide Stellen tun. Die erste gibt uns eine Meinung über Scrooge. Die zweite gibt uns eine Kohle, und die Meinung bilden wir uns selbst. Wir fangen auch an, den Schreiber zu mögen, und darum hat uns niemand gebeten.\n\nDickens erzählt zuerst, weil er vorankommen will. Dann wird er langsamer, wo wir die Kälte spüren sollen."
  },
  {
   "heading": "Such ein Detail aus, das etwas bedeutet",
   "body": "Zeigen ist nicht dasselbe wie beschreiben. Eine lange Liste, was in einem Zimmer steht, kann so flach sein wie „sie war traurig“. Ein brauchbares Detail tut zweierlei: Wir sehen es, und es sagt uns etwas über jemanden.\n\nHier ist eine Küche in drei Fassungen.\n\n- **„Die Küche war schön.“** Wir sehen sie nicht.\n- **„Die Küche hatte weiße Wände, einen Tisch und vier Stühle.“** Wir sehen sie und haben nichts erfahren.\n- **„Am Tisch standen vier Stühle, und einer lag voll mit alter Post.“** Jetzt fehlt jemand, oder jemand rechnet nicht mehr mit Besuch.\n\nDie dritte ist nicht hübscher. In ihr steckt eine Frage.\n\nUm so ein Detail zu finden, frag, was genau dieser Mensch heute, in dieser Stimmung, bemerken würde. Wer Hunger hat, sieht das Brot. Wer bald auszieht, sieht die Striche am Türrahmen, wo die Kinder gemessen wurden.\n\nEins davon reicht oft. Hast du drei gute, behalt das, an das du dich morgen noch erinnern würdest."
  },
  {
   "heading": "Zeigen statt erzählen: acht Paare zum Vergleichen",
   "body": "Zuerst kommt, was man beim Lesen erfahren soll, dann eine Möglichkeit, es sehen zu lassen. Deine werden anders, weil deine Menschen andere sind.\n\n- **Er war wütend.** Er faltete den Brief immer kleiner, bis er sich nicht mehr falten ließ.\n- **Sie war nervös.** Sie las das Schild an der Tür und las es noch einmal.\n- **Sie waren arm.** Sie drehten die Heizung auf, wenn es klingelte.\n- **Er war einsam.** Er fragte den Paketboten, wie die Straßen seien.\n- **Sie war stolz auf ihn.** Bis zum Mittag wusste es die ganze Nachbarschaft.\n- **Er log.** Er nannte ihr die genaue Uhrzeit, und sie hatte gar nicht gefragt.\n- **Es war kalt.** Der Hund ging nicht mehr von ihren Füßen herunter.\n- **Sie waren verliebt.** Beide hatten den Bus verpasst, und keiner hatte es erwähnt.\n\nAchte darauf, wie wenige davon ein Gesicht oder einen Herzschlag brauchen. Geballte Fäuste, rasende Herzen und Tränen fallen den meisten von uns zuerst ein, und man hat sie so oft gelesen, dass man sie kaum noch sieht. Was jemand mit einem gewöhnlichen Ding tut, mit einem Brief oder einer Klingel, gehört nur diesem Menschen.\n\nEin Paar kann auch etwas anderes bedeuten. „Der Hund ging nicht mehr von ihren Füßen herunter“ könnte heißen, dass der Hund sich Sorgen um sie macht. Das entscheiden die Sätze drum herum."
  },
  {
   "heading": "Schreib einen flachen Absatz neu, Schritt für Schritt",
   "body": "Ines ist 14. Ihre Eltern haben sich getrennt, und heute sieht sie zum ersten Mal die neue Wohnung ihres Vaters. Hier ist ein erster Entwurf.\n\n> Ines war nervös. Die Wohnung war klein und traurig. Sie merkte, dass ihr Vater sich große Mühe gab, und er tat ihr leid. Sie aßen Pizza, und sie tat so, als wäre sie froh.\n\nEr erzählt uns fünf Gefühle in vier Sätzen. Unterstreich sie zuerst: *nervös, traurig, Mühe gab, tat ihr leid, tat so*. Dann frag dich, was du sehen würdest, wenn du im Zimmer stündest.\n\n- **Mühe gab.** Er hat für ihren Besuch neue Sachen gekauft.\n- **Traurig.** Es gibt alles einmal, höchstens zweimal.\n- **Tat so.** Sie sagt etwas Nettes, das nicht ganz stimmt.\n\nJetzt schreib es nur damit.\n\n> Es gab zwei Teller, zwei Gabeln und zwei Gläser. Auf der Rückseite des einen Tellers klebte noch der Preis.\n>\n> „Ich wusste nicht, was du magst“, sagte ihr Vater. Er hatte drei Pizzen bestellt.\n>\n> „Das ist super“, sagte Ines. Sie drehte ihren Teller richtig herum und stellte ihn schnell hin, damit er nicht sah, dass sie es gesehen hatte.\n\nKein Gefühl wird genannt, und es sind mehr als vorher. Sogar ein neues ist dabei. Sie beschützt ihn, und davon wusste der erste Entwurf nichts.\n\nDas passiert oft. Wenn du etwas zum Zeigen suchst, findest du heraus, worum es in der Szene geht."
  },
  {
   "heading": "Filterwörter: Nimm den Menschen heraus, der hinsieht",
   "body": "Manche Wörter schieben still ein Fenster zwischen uns und die Szene: *sie sah, er bemerkte, sie hörte, er fühlte, ihr wurde klar*. Man nennt sie Filterwörter. Wir schauen schon durch ihre Augen, also muss uns niemand sagen, dass sie welche hat.\n\n- **Mit Fenster:** Ines bemerkte, dass ein Preis auf dem Teller klebte.\n- **Ohne:** Auf der Rückseite des Tellers klebte noch der Preis.\n\n- **Mit Fenster:** Sie hörte, wie ihrem Vater in der Küche etwas herunterfiel, und sie fühlte sich beunruhigt.\n- **Ohne:** In der Küche ging etwas zu Bruch. „Nichts passiert“, rief ihr Vater, bevor sie gefragt hatte.\n\nDie zweite Fassung ist näher dran und meistens kürzer.\n\nBehalt das Wort, wenn gerade das Sehen das Ereignis ist. „Sie sah ihn“, nach einem Jahr Trennung, ist ein ganzer Augenblick in drei Wörtern, und es wäre schade, ihn zu verbessern."
  },
  {
   "heading": "Wann Erzählen besser ist",
   "body": "Eine Geschichte, die alles zeigt, kommt nie beim Mittagessen an. Mit dem Erzählen kommst du voran.\n\n- **Um Zeit zu überspringen.** „Bis zum Sommer fuhr sie jedes zweite Wochenende hin.“\n- **Für eine Tatsache, die niemand fühlen muss.** „Die Wohnung lag zwanzig Minuten mit der Straßenbahn entfernt.“\n- **Wenn wir es schon gesehen haben.** Hast du ein schlechtes Abendessen gezeigt, reicht für die nächsten drei „das Abendessen war wie immer“.\n- **Wenn etwas so groß ist, dass schlichte Worte stärker sind.** „Sein Bruder kam nicht nach Hause.“ Eine Seite voller Tränen würde es kleiner machen.\n- **Wenn man der Erzählstimme gern zuhört.** Dickens könnte uns zeigen, dass Scrooge geizig ist. Er erzählt es uns auch gern, und wir hören gern zu.\n\nUm dich zu entscheiden, frag, ob sich in diesem Augenblick etwas ändert. Verlässt jemand das Zimmer verändert, bleib und zeig es. Vergeht nur die Zeit von Montag bis Donnerstag, erzähl es und geh weiter.\n\nMärchen erzählen fast alles, und die Menschen geben sie seit Jahrhunderten weiter. Wenn du diesen Klang liebst, nutz ihn."
  },
  {
   "heading": "Zeig, und erzähl dann ein wenig",
   "body": "Beides arbeitet gut zusammen. Nachdem du einen Augenblick gezeigt hast, kann ein schlichter Satz ihn größer machen, weil er etwas sagt, was die Szene nicht konnte.\n\n> Sie drehte ihren Teller richtig herum und stellte ihn schnell hin, damit er nicht sah, dass sie es gesehen hatte. Zum ersten Mal passte sie auf ihn auf und nicht umgekehrt.\n\nDer letzte Satz erzählt. Er wiederholt nicht, was wir gesehen haben, er sagt, welchen Platz dieser Augenblick in ihrem Leben hat. Vergleich ihn mit diesem:\n\n> Sie drehte ihren Teller richtig herum und stellte ihn schnell hin, damit er nicht sah, dass sie es gesehen hatte. Er tat ihr leid, und sie wollte ihn nicht verletzen.\n\nHier erklärt der zweite Satz den ersten. Wir hatten schon verstanden, und jetzt klingt es, als hätte beim Schreiben jemand Angst gehabt, wir hätten es nicht.\n\nWenn du also direkt nach einem guten Detail ein Gefühl findest, halt die Hand darüber und lies die Stelle ohne. Fehlt nichts, lass es weg. Fehlt etwas, hast du einen Satz gefunden, der bleiben darf."
  },
  {
   "heading": "Wie zu viel Zeigen aussieht",
   "body": "Wenn man erst einmal Freude am Zeigen hat, zeigt man leicht alles auf einmal.\n\n> Ines’ Herz hämmerte. Ihre Handflächen waren feucht. Sie schluckte schwer, biss sich auf die Lippe und wickelte den Taschenriemen um ihre weißen Fingerknöchel, während ihr ein Schauer über den Rücken lief.\n\nSie klingelt nur an einer Tür. Sechs Zeichen für dasselbe Gefühl machen sie nicht sechsmal so nervös. Wir fragen uns nur, was hinter der Tür ist, und da steht ein Mann mit drei Pizzen.\n\nHier sind zwei Auswege.\n\n- **Behalt eins und mach es zu ihrem.** „Ines übte ihr Lächeln vor der Klingel.“\n- **Erzähl es und geh weiter.** „Ines war die ganze Treppe hinauf nervös.“\n\nDas Zweite ist einfach erzählt, und daran ist nichts falsch. Es bringt sie in sieben Wörtern zur Tür, und drinnen warten die Teller.\n\nBeim Lesen schaut man genauer auf das, womit du dir Zeit lässt. Zeigst du etwas Kleines eine halbe Seite lang, erwartet man, dass es später wichtig wird. Manchmal ist genau das der Trick, den du willst."
  },
  {
   "heading": "Probier es an einer eigenen Seite aus",
   "body": "Nimm eine Seite, die du schon geschrieben hast, und geh sie einmal durch.\n\n1. Unterstreich jedes Gefühl, das genannt wird.\n2. Markier die eine Stelle, an der sich für jemanden etwas ändert.\n3. Zeig diese Stelle. Lass ein Detail das unterstrichene Gefühl tragen.\n4. Schau dir den Rest an. Was uns nur dorthin bringt, kannst du erzählen und wahrscheinlich kürzen.\n5. Lies laut und merk dir, wo du dich langweilst. Der erste Mensch, der deinen Text liest, bist du.\n\nWenn du auf {{productName}} schreibst, ändere die Seite selbst, ohne sie vorher zu kopieren. Der Editor hebt ältere Fassungen eines Kapitels 90 Tage lang auf. Öffne „Verlauf“, wähl die Fassung von vorher, und er markiert, was du hinzugefügt und was du gestrichen hast. Aus diesem Vergleich lernst du viel. Besteht die neue Seite vor allem aus neuen Wörtern, hast du vielleicht zu viel gezeigt. Hat dir die alte besser gefallen, kannst du sie wiederherstellen.\n\nAuf Papier nimmst du eine zweite Farbe.\n\nMach das, wenn ein Entwurf fertig ist, und nicht, während du ihn schreibst. Im ersten Entwurf ist „sie war traurig“ eine wunderbare Notiz an dich selbst. Sie markiert die Stelle, an die du zurückkommst."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "In der Übung unten sollst du zeigen, dass jemand auf eine Nachricht wartet, ohne das Wort zu benutzen. Schreib deine zuerst, wenn du kannst. So könnte es aussehen.\n\n> Herr Osei putzte den Backofen. Er putzte das Regal über dem Backofen. Er nahm das Telefon, sah es sich von vorn und von hinten an und legte es genau dorthin zurück, wo es gelegen hatte.\n>\n> „Du könntest spazieren gehen“, sagte seine Frau.\n>\n> „Es wird regnen.“\n>\n> Sie schauten beide zum Fenster. Die Sonne lag auf dem ganzen Boden.\n\n**Was wird gezeigt?** Ein Mensch, der nicht stillsitzen kann und sich nicht weit vom Telefon entfernt. Sein Grund ist so schlecht, dass wir wissen: Es gibt noch einen anderen.\n\n**Was wird erzählt?** Noch nichts. Der nächste Satz könnte sein: „Es war der neunte Tag.“ Fünf erzählte Wörter, und der saubere Backofen sieht anders aus.\n\n**Was fehlt?** Worum es in der Nachricht geht. Du weißt es, und beim Lesen will man es wissen. Das ist eine gute Stelle, um eine erste Seite zu beenden."
  }
 ],
 "example": {
  "title": "Eine Weihnachtsgeschichte",
  "author": "Charles Dickens",
  "text": "Lies die ersten Seiten bis zum Feuer des Schreibers. Bis dahin erzählt Dickens vor allem von Scrooge: wie er ist und wie ihm die Leute auf der Straße ausweichen. Dann steht die Bürotür offen, und wir schauen zu. Achte darauf, an welche Stellen du dich eine Stunde später erinnerst und ob sie erzählt oder gezeigt waren. Vielleicht sind es andere, als du denkst.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Warten auf eine Nachricht",
  "text": "Jemand ist zu Hause und wartet auf eine Nachricht. Zeig es in 80 bis 120 Wörtern. Benutz die Wörter *warten*, *nervös*, *besorgt* und *Nachricht* nicht, und verrate nicht, worum es geht.\n\nDann füg am Ende einen erzählten Satz hinzu. Er soll etwas sagen, was die Szene nicht kann, zum Beispiel, wie lange das schon so geht.\n\nLies beide Fassungen, mit dem letzten Satz und ohne ihn. Behalt die, die dir besser gefällt.\n\nWenn du sie aufheben willst, fang auf {{productName}} eine neue Geschichte an und lass sie als Entwurf liegen. Auf der nächsten Seite klingelt das Telefon.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell: Beispiele, und wann Erzählen besser ist",
  "description": "Was „Show, don’t tell“ bedeutet: acht Beispiele zum Vergleichen, ein flacher Absatz Schritt für Schritt neu geschrieben, und wann Erzählen besser ist.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: « Show, don’t tell » : quand montrer et quand raconter
select pg_temp.publish_guide_translation('show-and-tell', 'fr', $json${
 "title": "« Show, don’t tell » : quand montrer et quand raconter",
 "summary": "Vois le même moment raconté, montré puis exagéré, et apprends à choisir.",
 "subtitle": "Ce que veut dire « show, don’t tell », huit paires à comparer et un paragraphe plat réécrit pas à pas.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "« Show, don’t tell », montrer plutôt que dire, c’est donner quelque chose à voir ou à entendre et laisser deviner l’émotion. « Elle était en colère » raconte. « Elle posa l’assiette si fort que la fourchette sauta » montre.\n\nC’est sans doute le conseil le plus répété sur l’écriture, et c’est la moitié d’une bonne idée. Les livres qu’on aime sont pleins de choses racontées. Ils nous disent que dix ans ont passé, que personne n’aimait l’oncle, que la ville n’a plus jamais été la même.\n\nTu peux donc faire les deux. Ce qui est intéressant, c’est de choisir, et personne d’autre ne peut le faire pour ton histoire. Voici une façon d’essayer sur une page à toi.",
 "steps": [
  {
   "heading": "Regarde un auteur faire les deux : Un chant de Noël",
   "body": "Charles Dickens veut qu’on sache que Scrooge est avare. Presque au début d’[*Un chant de Noël*](/s/a-christmas-carol-classic), il le dit tout simplement, à pleine voix.\n\n> Ah ! mais quelle poigne de grippe-sou il avait, ce Scrooge ! Un vieux pécheur qui pressait, tordait, empoignait, raclait, agrippait, et qui en voulait toujours plus !\n\nÇa, c’est raconter, et c’est merveilleux. On entend quelqu’un qui s’amuse.\n\nUne page plus loin, on est dans le bureau de Scrooge, par un après-midi glacial, avec le commis qui travaille pour lui.\n\n> Scrooge avait un tout petit feu, mais celui du commis était tellement plus petit encore qu’on aurait dit un seul morceau de charbon.\n\nÇa, c’est montrer. Le commis ne peut pas remettre de charbon, parce que Scrooge garde le seau dans sa propre pièce. Alors il met son écharpe et essaie de se réchauffer à la bougie.\n\nRegarde ce que fait chaque passage. Le premier nous donne une opinion sur Scrooge. Le second nous donne un morceau de charbon, et l’opinion, on se la fait nous-mêmes. On commence aussi à aimer le commis, et personne ne nous l’a demandé.\n\nDickens raconte d’abord, parce qu’il veut avancer. Puis il ralentit là où il veut qu’on sente le froid."
  },
  {
   "heading": "Choisis un détail qui veut dire quelque chose",
   "body": "Montrer, ce n’est pas décrire. Une longue liste de ce qu’il y a dans une pièce peut être aussi plate que « elle était triste ». Un détail utile fait deux choses : on le voit, et il nous apprend quelque chose sur quelqu’un.\n\nVoici une cuisine, de trois façons.\n\n- **« La cuisine était jolie. »** On ne la voit pas.\n- **« La cuisine avait des murs blancs, une table et quatre chaises. »** On la voit, et on n’a rien appris.\n- **« Autour de la table, il y avait quatre chaises, dont une couverte de vieux courrier. »** Maintenant, il manque quelqu’un, ou quelqu’un n’attend plus d’invités.\n\nLa troisième n’est pas plus jolie. Elle contient une question.\n\nPour trouver un détail comme ça, demande-toi ce que cette personne remarquerait aujourd’hui, dans cette humeur. Qui a faim voit le pain. Qui va bientôt déménager voit, sur le montant de la porte, les traits où on mesurait les enfants.\n\nUn seul suffit souvent. Si tu en as trois bons, garde celui dont tu te souviendrais demain."
  },
  {
   "heading": "Montrer plutôt que dire : huit paires à comparer",
   "body": "D’abord ce qu’on veut faire savoir, puis une façon de le faire voir. Les tiennes seront différentes, parce que tes personnages le sont.\n\n- **Il était en colère.** Il plia la lettre en de plus en plus petit, jusqu’à ce qu’elle ne se plie plus.\n- **Elle était nerveuse.** Elle lut la pancarte sur la porte, puis la relut.\n- **Ils étaient pauvres.** Ils allumaient le chauffage quand on sonnait à la porte.\n- **Il se sentait seul.** Il demanda au livreur comment étaient les routes.\n- **Elle était fière de lui.** À midi, tous les voisins étaient au courant.\n- **Il mentait.** Il lui donna l’heure exacte, et elle ne l’avait pas demandée.\n- **Il faisait froid.** Le chien ne voulait plus descendre de ses pieds.\n- **Ils étaient amoureux.** Ils avaient raté le bus tous les deux, et aucun n’en avait parlé.\n\nRemarque combien peu d’entre elles utilisent un visage ou un battement de cœur. Les poings serrés, les cœurs qui s’emballent et les larmes nous viennent en premier, à presque tous, et on les a lus si souvent qu’on ne les voit plus guère. Ce que quelqu’un fait d’une chose ordinaire, une lettre ou une sonnette, n’appartient qu’à cette personne.\n\nUne paire peut aussi vouloir dire autre chose. « Le chien ne voulait plus descendre de ses pieds » peut signifier que le chien s’inquiète pour elle. Ce sont les phrases autour qui décident."
  },
  {
   "heading": "Réécris un paragraphe plat, pas à pas",
   "body": "Inès a 14 ans. Ses parents se sont séparés, et aujourd’hui elle découvre le nouvel appartement de son père. Voici un premier jet.\n\n> Inès était nerveuse. L’appartement était petit et triste. Elle voyait que son père faisait beaucoup d’efforts, et elle avait de la peine pour lui. Ils mangèrent une pizza et elle fit semblant d’être contente.\n\nIl nous raconte cinq émotions en quatre phrases. Commence par les souligner : *nerveuse, triste, efforts, de la peine, fit semblant*. Demande-toi ensuite ce que tu verrais si tu étais dans la pièce.\n\n- **Efforts.** Il a acheté des choses neuves pour sa visite.\n- **Triste.** Il y a un seul exemplaire de tout, ou deux au maximum.\n- **Fit semblant.** Elle dit une chose gentille qui n’est pas tout à fait vraie.\n\nMaintenant, écris avec ça et rien d’autre.\n\n> Il y avait deux assiettes, deux fourchettes et deux verres. L’une des assiettes avait encore son prix collé au dos.\n>\n> — Je ne savais pas trop ce que tu voudrais, dit son père. Il avait commandé trois pizzas.\n>\n> — C’est génial, dit Inès. Elle remit son assiette à l’endroit et la posa vite, pour qu’il ne voie pas qu’elle avait vu.\n\nAucune émotion n’est nommée, et il y en a plus qu’avant. Il y en a même une nouvelle. Elle le protège, et ça, le premier jet n’en savait rien.\n\nÇa arrive souvent. En cherchant quelque chose à montrer, on découvre de quoi parle la scène."
  },
  {
   "heading": "Les mots filtres : enlève la personne qui regarde",
   "body": "Certains mots posent sans bruit une vitre entre nous et la scène : *elle vit, il remarqua, elle entendit, il sentit, elle comprit*. On les appelle des mots filtres. On regarde déjà par ses yeux, donc pas besoin de nous dire qu’elle en a.\n\n- **Avec la vitre :** Inès remarqua qu’il y avait un prix sur l’assiette.\n- **Sans :** L’assiette avait encore son prix collé au dos.\n\n- **Avec la vitre :** Elle entendit son père faire tomber quelque chose dans la cuisine, et elle se sentit inquiète.\n- **Sans :** Quelque chose se cassa dans la cuisine. « Tout va bien », cria son père avant qu’elle ait rien demandé.\n\nLa seconde version est plus proche, et souvent plus courte.\n\nGarde le mot quand c’est le regard qui est l’événement. « Elle le vit », après un an de séparation, c’est un moment entier en trois mots, et ce serait dommage de l’améliorer."
  },
  {
   "heading": "Quand il vaut mieux raconter",
   "body": "Une histoire qui montre tout n’arrive jamais à l’heure du déjeuner. Raconter, c’est ta façon de voyager.\n\n- **Pour traverser le temps.** « Elle y alla un week-end sur deux jusqu’à l’été. »\n- **Pour donner un fait que personne n’a besoin de ressentir.** « L’appartement était à vingt minutes en tram. »\n- **Quand on l’a déjà vu.** Si tu as montré un mauvais dîner, les trois suivants peuvent tenir dans « le dîner fut pareil ».\n- **Quand la chose est si grande que des mots simples sont plus forts.** « Son frère ne rentra pas. » Une page de larmes la rendrait plus petite.\n- **Quand la voix qui raconte est de bonne compagnie.** Dickens pourrait nous montrer que Scrooge est avare. Il aime aussi nous le dire, et on aime l’écouter.\n\nPour décider, demande-toi si quelque chose change à ce moment-là. Si une personne sort de la pièce différente, reste et montre. Si elle va seulement du lundi au jeudi, raconte et avance.\n\nLes contes racontent presque tout, et on se les transmet depuis des siècles. Si tu aimes cette musique, sers-t’en."
  },
  {
   "heading": "Montre, puis raconte un peu",
   "body": "Les deux vont bien ensemble. Une fois le moment montré, une seule phrase simple peut l’agrandir, parce qu’elle dit une chose que la scène ne pouvait pas dire.\n\n> Elle remit son assiette à l’endroit et la posa vite, pour qu’il ne voie pas qu’elle avait vu. C’était la première fois que c’était elle qui prenait soin de lui, et pas l’inverse.\n\nLa dernière phrase raconte. Elle ne répète pas ce qu’on a vu, elle dit quelle place ce moment tient dans sa vie. Compare avec celle-ci :\n\n> Elle remit son assiette à l’endroit et la posa vite, pour qu’il ne voie pas qu’elle avait vu. Elle avait de la peine pour lui et ne voulait pas le blesser.\n\nIci, la seconde phrase explique la première. On avait déjà compris, et on dirait maintenant que l’auteur a eu peur que non.\n\nAlors, quand tu trouves une émotion juste après un bon détail, cache-la avec ta main et lis le passage sans elle. Si rien ne manque, laisse-la partir. S’il manque quelque chose, tu as trouvé une phrase qui mérite de rester."
  },
  {
   "heading": "À quoi ressemble un texte qui montre trop",
   "body": "Une fois qu’on a pris goût à montrer, on montre facilement tout à la fois.\n\n> Le cœur d’Inès cognait. Elle avait les paumes moites. Elle avala sa salive, se mordit la lèvre et enroula la bride de son sac autour de ses doigts blanchis, tandis qu’un frisson lui descendait le long du dos.\n\nElle sonne à une porte, c’est tout. Six signes de la même émotion ne la rendent pas six fois plus nerveuse. On se demande ce qu’il y a derrière la porte, et c’est un homme avec trois pizzas.\n\nVoici deux façons d’en sortir.\n\n- **Gardes-en un, et fais-en le sien.** « Inès répéta son sourire devant la sonnette. »\n- **Raconte, et avance.** « Inès fut nerveuse tout au long de l’escalier. »\n\nLa seconde raconte, simplement, et il n’y a rien de mal à ça. Elle l’amène à la porte en une phrase, et les assiettes attendent à l’intérieur.\n\nOn regarde de plus près ce à quoi tu consacres du temps. Si tu montres une petite chose pendant une demi-page, on s’attendra à ce qu’elle compte plus tard. Parfois, c’est exactement l’effet que tu cherches."
  },
  {
   "heading": "Essaie sur une page à toi",
   "body": "Prends une page que tu as déjà écrite et parcours-la une fois.\n\n1. Souligne chaque émotion nommée.\n2. Marque le seul endroit où quelque chose change pour quelqu’un.\n3. Montre cet endroit. Laisse un détail porter l’émotion soulignée.\n4. Regarde le reste. Ce qui ne sert qu’à nous y amener peut être raconté, et sans doute raccourci.\n5. Lis à voix haute et repère où tu t’ennuies. Ton texte, c’est toi qui le lis en premier.\n\nSi tu écris sur {{productName}}, change la page elle-même, sans en faire d’abord une copie. L’éditeur garde les versions précédentes d’un chapitre pendant 90 jours. Ouvre « Historique », choisis la version d’avant tes changements, et il marque ce que tu as ajouté et ce que tu as retiré. Cette comparaison t’apprendra beaucoup. Si la nouvelle page est surtout faite de mots ajoutés, tu as peut-être trop montré. Si tu préférais l’ancienne, tu peux la restaurer.\n\nSur papier, prends une deuxième couleur.\n\nFais-le quand un brouillon est terminé, pas pendant que tu l’écris. Dans un premier jet, « elle était triste » est une très bonne note pour toi. Elle marque l’endroit où tu reviendras."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de montrer que quelqu’un attend des nouvelles, sans employer le mot. Écris d’abord la tienne, si tu peux. Voici une façon de faire.\n\n> M. Osei nettoya le four. Il nettoya l’étagère au-dessus du four. Il prit le téléphone, le regarda devant, le regarda derrière, et le reposa exactement où il était.\n>\n> — Tu pourrais aller marcher un peu, dit sa femme.\n>\n> — Il va pleuvoir.\n>\n> Ils regardèrent tous les deux la fenêtre. Le soleil couvrait tout le plancher.\n\n**Qu’est-ce qui est montré ?** Une personne qui ne tient pas en place et refuse de s’éloigner du téléphone. La raison qu’il donne est si mauvaise qu’on sait qu’il y en a une autre.\n\n**Qu’est-ce qui est raconté ?** Rien encore. La ligne suivante pourrait être : « C’était le neuvième jour. » Quelques mots qui racontent, et le four propre n’a plus le même air.\n\n**Qu’est-ce qui est laissé de côté ?** Ce qu’il attend. Toi, tu le sais, et on a envie de le savoir. C’est un bon endroit pour arrêter une première page."
  }
 ],
 "example": {
  "title": "Un chant de Noël",
  "author": "Charles Dickens",
  "text": "Lis les premières pages et arrête-toi au feu du commis. Jusque-là, Dickens nous parle surtout de Scrooge : comment il est, et comment les gens l’évitent dans la rue. Puis la porte du bureau est ouverte, et on regarde. Remarque quels passages te restent une heure plus tard, et s’ils étaient racontés ou montrés. Ce ne sont peut-être pas ceux que tu crois.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "En attendant des nouvelles",
  "text": "Quelqu’un est chez soi et attend des nouvelles. Montre-le en 80 à 120 mots. N’emploie pas les mots *attendre*, *nerveux*, *inquiet* ou *nouvelles*, et ne dis pas de quoi il s’agit.\n\nAjoute ensuite, à la fin, une phrase qui raconte. Elle doit dire une chose que la scène ne peut pas dire, par exemple depuis combien de temps ça dure.\n\nLis les deux versions, avec la dernière phrase et sans elle. Garde celle que tu préfères.\n\nPour la conserver, commence une nouvelle histoire sur {{productName}} et laisse-la en brouillon. À la page suivante, le téléphone sonne.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell : exemples, et quand mieux vaut raconter",
  "description": "Ce que veut dire « show, don’t tell » : huit exemples à comparer, un paragraphe plat réécrit pas à pas et les moments où il vaut mieux raconter.",
  "hidden": false
 }
}$json$::jsonb);

-- es: “Muestra, no cuentes”: cuándo mostrar y cuándo contar
select pg_temp.publish_guide_translation('show-and-tell', 'es', $json${
 "title": "“Muestra, no cuentes”: cuándo mostrar y cuándo contar",
 "summary": "Mira el mismo momento contado, mostrado y exagerado, y aprende a elegir.",
 "subtitle": "Qué significa “muestra, no cuentes”, ocho pares para comparar y un párrafo plano reescrito paso a paso.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "“Muestra, no cuentes” significa dar a quien lee algo que pueda ver u oír, y dejar que deduzca el sentimiento. “Estaba enojada” cuenta. “Puso el plato en la mesa con tanta fuerza que saltó el tenedor” muestra.\n\nQuizá sea el consejo más repetido sobre la escritura, y es la mitad de una buena idea. Los libros que la gente ama están llenos de cosas contadas. Nos cuentan que pasaron diez años, que a nadie le caía bien el tío, que el pueblo no volvió a ser el mismo.\n\nAsí que puedes hacer las dos cosas. Lo interesante es elegir, y nadie más puede elegir por tu historia. Aquí tienes una manera de probarlo en una página tuya.",
 "steps": [
  {
   "heading": "Mira a un escritor hacer las dos cosas: Cuento de Navidad",
   "body": "Charles Dickens quiere que sepamos que Scrooge es un tacaño. Casi al principio de [*Cuento de Navidad*](/s/a-christmas-carol-classic) lo dice sin más, a todo pulmón.\n\n> ¡Ay, pero qué puño tan cerrado tenía Scrooge! ¡Un viejo pecador que exprimía, retorcía, agarraba, raspaba, arrebataba y siempre codiciaba más!\n\nEso es contar, y es una maravilla. Se oye a alguien pasándolo bien.\n\nUna página después estamos en la oficina de Scrooge, una tarde helada, con el empleado que trabaja para él.\n\n> Scrooge tenía un fuego muy pequeño, pero el del empleado era tantísimo más pequeño que parecía un solo trozo de carbón.\n\nEso es mostrar. El empleado no puede echar más carbón, porque Scrooge guarda la caja en su propio cuarto. Así que se pone la bufanda e intenta calentarse con la vela.\n\nFíjate en lo que hace cada una. La primera nos da una opinión sobre Scrooge. La segunda nos da un trozo de carbón, y la opinión nos la formamos nosotros. También empieza a caernos bien el empleado, y nadie nos lo ha pedido.\n\nDickens cuenta primero, porque quiere avanzar. Luego va más despacio donde quiere que sintamos el frío."
  },
  {
   "heading": "Elige un detalle que signifique algo",
   "body": "Mostrar no es lo mismo que describir. Una lista larga de lo que hay en un cuarto puede ser tan plana como “estaba triste”. Un detalle útil hace dos cosas: lo vemos, y nos dice algo de alguien.\n\nAquí hay una cocina, de tres maneras.\n\n- **“La cocina era bonita.”** No la vemos.\n- **“La cocina tenía paredes blancas, una mesa y cuatro sillas.”** La vemos, y no hemos averiguado nada.\n- **“La mesa tenía cuatro sillas, y una estaba llena de correo viejo.”** Ahora falta alguien, o alguien ha dejado de esperar visitas.\n\nLa tercera no es más bonita. Lleva dentro una pregunta.\n\nPara encontrar un detalle así, pregunta qué notaría esta persona hoy, con este ánimo. Quien tiene hambre ve el pan. Quien está a punto de mudarse ve en el marco de la puerta las marcas donde medían a los niños.\n\nA menudo basta con uno. Si tienes tres buenos, quédate con el que recordarías mañana."
  },
  {
   "heading": "Muestra, no cuentes: ocho pares para comparar",
   "body": "Primero va lo que queremos que se sepa, y después una manera de dejarlo ver. Los tuyos serán distintos, porque tus personajes son otros.\n\n- **Estaba furioso.** Dobló la carta cada vez más pequeña, hasta que ya no se pudo doblar.\n- **Estaba nerviosa.** Leyó el letrero de la puerta y lo volvió a leer.\n- **Eran pobres.** Encendían la calefacción cuando sonaba el timbre.\n- **Se sentía solo.** Le preguntó al repartidor cómo estaban las carreteras.\n- **Estaba orgullosa de él.** Al mediodía ya lo sabían todos los vecinos.\n- **Mentía.** Le dijo la hora exacta, y ella no se la había preguntado.\n- **Hacía frío.** El perro no quería bajarse de los pies de ella.\n- **Estaban enamorados.** Los dos habían perdido el autobús, y ninguno lo había mencionado.\n\nFíjate en qué pocos usan una cara o un latido. Los puños apretados, los corazones acelerados y las lágrimas son lo primero que se nos ocurre a casi todos, y se han leído tantas veces que ya casi no se ven. Lo que alguien hace con una cosa corriente, una carta o un timbre, es solo de esa persona.\n\nUn par también puede significar otra cosa. “El perro no quería bajarse de los pies de ella” podría querer decir que el perro está preocupado por ella. Lo deciden las frases de alrededor."
  },
  {
   "heading": "Reescribe un párrafo plano, paso a paso",
   "body": "Inés tiene 14 años. Sus padres se han separado, y hoy ve por primera vez el apartamento nuevo de su padre. Este es un primer borrador.\n\n> Inés estaba nerviosa. El apartamento era pequeño y triste. Veía que su padre se esforzaba mucho, y le daba pena. Comieron pizza y ella fingió estar contenta.\n\nNos cuenta cinco sentimientos en cuatro frases. Empieza por subrayarlos: *nerviosa, triste, se esforzaba, pena, fingió*. Luego pregunta qué verías si estuvieras en el cuarto.\n\n- **Se esforzaba.** Ha comprado cosas nuevas para su visita.\n- **Triste.** Hay una de cada cosa, o dos como mucho.\n- **Fingió.** Dice algo amable que no es del todo verdad.\n\nAhora escríbelo solo con eso.\n\n> Había dos platos, dos tenedores y dos vasos. Uno de los platos todavía tenía el precio pegado por detrás.\n>\n> —No sabía qué ibas a querer —dijo su padre. Había pedido tres pizzas.\n>\n> —Está genial —dijo Inés. Puso el plato boca arriba y lo dejó rápido en la mesa, para que él no viera que lo había visto.\n\nNo se nombra ningún sentimiento, y hay más que antes. Hay incluso uno nuevo. Ella lo está protegiendo, y eso el primer borrador no lo sabía.\n\nPasa mucho. Cuando buscas algo que mostrar, descubres de qué trata la escena."
  },
  {
   "heading": "Palabras filtro: quita a la persona que mira",
   "body": "Algunas palabras ponen sin ruido una ventana entre nosotros y la escena: *vio, notó, oyó, sintió, se dio cuenta*. Se llaman palabras filtro. Ya estamos mirando por los ojos de ella, así que no hace falta decirnos que los tiene.\n\n- **Con la ventana:** Inés notó que en el plato había un precio.\n- **Sin ella:** El plato todavía tenía el precio pegado por detrás.\n\n- **Con la ventana:** Oyó que a su padre se le caía algo en la cocina, y se sintió preocupada.\n- **Sin ella:** Algo se rompió en la cocina. “No pasa nada”, gritó su padre, antes de que ella preguntara.\n\nLa segunda versión está más cerca, y suele ser más corta.\n\nQuédate con la palabra cuando lo que ocurre es justo que alguien ve. “Ella lo vio”, después de un año sin verse, es un momento entero en tres palabras, y sería una lástima mejorarlo."
  },
  {
   "heading": "Cuándo es mejor contar",
   "body": "Una historia que lo muestra todo nunca llega a la hora de comer. Contar es tu manera de viajar.\n\n- **Para cruzar el tiempo.** “Fue un fin de semana sí y otro no hasta el verano.”\n- **Para dar un dato que nadie necesita sentir.** “El apartamento quedaba a veinte minutos en tranvía.”\n- **Cuando ya lo hemos visto.** Si has mostrado una cena mala, las tres siguientes pueden ser “la cena fue igual”.\n- **Cuando es algo tan grande que las palabras sencillas son más fuertes.** “Su hermano no volvió a casa.” Una página de lágrimas lo haría más pequeño.\n- **Cuando quien narra es buena compañía.** Dickens podría mostrarnos que Scrooge es un tacaño. También le gusta contárnoslo, y a nosotros nos gusta escucharlo.\n\nPara decidir, pregunta si algo cambia en ese momento. Si una persona sale del cuarto distinta de como entró, quédate y muéstralo. Si solo va del lunes al jueves, cuéntalo y sigue.\n\nLos cuentos de hadas lo cuentan casi todo, y la gente lleva siglos pasándolos de boca en boca. Si te encanta cómo suenan, usa esa voz."
  },
  {
   "heading": "Muestra, y luego cuenta un poco",
   "body": "Las dos cosas funcionan bien juntas. Cuando ya has mostrado un momento, una sola frase sencilla puede hacerlo más grande, porque dice algo que la escena no podía.\n\n> Puso el plato boca arriba y lo dejó rápido en la mesa, para que él no viera que lo había visto. Era la primera vez que ella lo cuidaba a él, y no al revés.\n\nLa última frase cuenta. No repite lo que vimos, dice qué lugar ocupa este momento en la vida de Inés. Compárala con esta:\n\n> Puso el plato boca arriba y lo dejó rápido en la mesa, para que él no viera que lo había visto. Le daba pena y no quería herirlo.\n\nAquí la segunda frase explica la primera. Ya lo habíamos entendido, y ahora parece que quien escribía temió que no.\n\nAsí que, cuando encuentres un sentimiento justo después de un buen detalle, tápalo con la mano y lee el pasaje sin él. Si no se pierde nada, déjalo ir. Si se pierde algo, has encontrado una frase que merece quedarse."
  },
  {
   "heading": "Cómo se ve cuando muestras demasiado",
   "body": "Una vez que le tomas el gusto a mostrar, es fácil mostrarlo todo a la vez.\n\n> A Inés le martilleaba el corazón. Tenía las palmas húmedas. Tragó saliva, se mordió el labio y se enrolló la correa del bolso en los nudillos blancos mientras un escalofrío le bajaba por la espalda.\n\nSolo está tocando un timbre. Seis señales del mismo sentimiento no la ponen seis veces más nerviosa. Hacen que nos preguntemos qué hay detrás de la puerta, y es un hombre con tres pizzas.\n\nHay dos salidas.\n\n- **Quédate con una, y que sea suya.** “Inés ensayó la sonrisa delante del timbre.”\n- **Cuéntalo, y sigue.** “Inés subió nerviosa toda la escalera.”\n\nLa segunda cuenta, sin más, y no tiene nada de malo. La lleva hasta la puerta en seis palabras, y los platos esperan dentro.\n\nQuien lee mira con más atención aquello a lo que le dedicas tiempo. Si muestras una cosa pequeña durante media página, esperará que importe más adelante. A veces ese es justo el truco que quieres."
  },
  {
   "heading": "Pruébalo en una página tuya",
   "body": "Toma una página que ya hayas escrito y repásala una vez.\n\n1. Subraya cada sentimiento que se nombra.\n2. Marca el único lugar donde algo cambia para alguien.\n3. Muestra ese lugar. Deja que un detalle lleve el sentimiento que subrayaste.\n4. Mira el resto. Lo que solo nos lleva hasta allí se puede contar, y seguramente acortar.\n5. Léela en voz alta y fíjate en dónde te aburres. Eres la primera persona que te lee.\n\nSi escribes en {{productName}}, cambia la página misma, sin hacer antes una copia. El editor guarda las versiones anteriores de un capítulo durante 90 días. Abre “Historial”, elige la versión de antes de empezar, y te marca lo que añadiste y lo que quitaste. Esa comparación enseña mucho. Si la página nueva es sobre todo palabras añadidas, quizá has mostrado demasiado. Si te gustaba más la vieja, puedes restaurarla.\n\nEn papel, usa un segundo color.\n\nHazlo cuando un borrador esté terminado, no mientras lo escribes. En un primer borrador, “estaba triste” es una nota perfecta para ti. Marca el lugar al que vas a volver."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide mostrar que alguien espera noticias, sin usar la palabra. Escribe primero el tuyo, si puedes. Podría quedar así.\n\n> El señor Osei limpió el horno. Limpió el estante de encima del horno. Tomó el teléfono, lo miró por delante y por detrás, y lo dejó exactamente donde estaba.\n>\n> —Podrías salir a caminar —dijo su mujer.\n>\n> —Va a llover.\n>\n> Los dos miraron la ventana. El sol cubría todo el suelo.\n\n**¿Qué se muestra?** Una persona que no puede estarse quieta y no quiere alejarse del teléfono. El motivo que da es tan malo que sabemos que hay otro.\n\n**¿Qué se cuenta?** Todavía nada. La línea siguiente podría ser: “Era el noveno día.” Cuatro palabras que cuentan, y el horno limpio se ve distinto.\n\n**¿Qué se queda fuera?** Cuáles son las noticias. Tú lo sabes, y quien lee quiere saberlo. Es un buen lugar para terminar una primera página."
  }
 ],
 "example": {
  "title": "Cuento de Navidad",
  "author": "Charles Dickens",
  "text": "Lee las primeras páginas y detente en el fuego del empleado. Hasta ahí, Dickens sobre todo nos cuenta cosas de Scrooge: cómo es, y cómo lo evita la gente en la calle. Después la puerta de la oficina está abierta y miramos. Fíjate en qué partes recuerdas una hora más tarde, y si estaban contadas o mostradas. Quizá no sean las que esperas.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Esperando noticias",
  "text": "Alguien está en casa, esperando noticias. Muéstralo en 80 a 120 palabras. No uses las palabras *esperar*, *nervios*, *preocupación* ni *noticias*, y no digas cuáles son.\n\nDespués añade al final una frase que cuente. Tiene que decir algo que la escena no puede, por ejemplo cuánto tiempo lleva pasando esto.\n\nLee las dos versiones, con la última frase y sin ella. Quédate con la que más te guste.\n\nPara guardarla, empieza una historia nueva en {{productName}} y déjala en borrador. En la página siguiente suena el teléfono.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Muestra, no cuentes: ejemplos, y cuándo es mejor contar",
  "description": "Qué significa “muestra, no cuentes”: ocho ejemplos para comparar, un párrafo plano reescrito paso a paso y los momentos en que contar funciona mejor.",
  "hidden": false
 }
}$json$::jsonb);

-- it: “Show, don’t tell”: quando mostrare e quando raccontare
select pg_temp.publish_guide_translation('show-and-tell', 'it', $json${
 "title": "“Show, don’t tell”: quando mostrare e quando raccontare",
 "summary": "Guarda lo stesso momento raccontato, mostrato ed esagerato, e impara a scegliere.",
 "subtitle": "Che cosa vuol dire “show, don’t tell”, otto coppie da confrontare e un paragrafo piatto riscritto passo dopo passo.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "“Show, don’t tell”, mostra, non raccontare, vuol dire dare a chi legge qualcosa da vedere o da sentire, e lasciare che l’emozione la capisca da sé. “Era arrabbiata” racconta. “Posò il piatto con tanta forza che la forchetta saltò” mostra.\n\nÈ forse il consiglio più ripetuto sulla scrittura, ed è metà di una buona idea. I libri che la gente ama sono pieni di cose raccontate. Ci dicono che passarono dieci anni, che lo zio non piaceva a nessuno, che la città non fu mai più la stessa.\n\nQuindi puoi fare tutte e due le cose. La parte interessante è scegliere, e nessun altro può farlo per la tua storia. Qui trovi un modo per provarci su una pagina tua.",
 "steps": [
  {
   "heading": "Guarda uno scrittore che fa entrambe le cose: Canto di Natale",
   "body": "Charles Dickens vuole farci sapere che Scrooge è un avaro. Quasi all’inizio di [*Canto di Natale*](/s/a-christmas-carol-classic) lo dice e basta, a gran voce.\n\n> Oh, ma com’era stretto di mano, quello Scrooge! Un vecchio peccatore che spremeva, torceva, afferrava, raschiava, arraffava e non ne aveva mai abbastanza!\n\nQuesto è raccontare, ed è meraviglioso. Si sente qualcuno che si diverte.\n\nUna pagina dopo siamo nell’ufficio di Scrooge, in un pomeriggio gelido, con l’impiegato che lavora per lui.\n\n> Scrooge aveva un fuoco molto piccolo, ma quello dell’impiegato era tanto più piccolo che sembrava un solo pezzo di carbone.\n\nQuesto è mostrare. L’impiegato non può aggiungere carbone, perché Scrooge tiene la cassetta nella propria stanza. Allora si mette la sciarpa e prova a scaldarsi alla candela.\n\nGuarda che cosa fa ciascuno dei due brani. Il primo ci dà un’opinione su Scrooge. Il secondo ci dà un pezzo di carbone, e l’opinione ce la facciamo da soli. Comincia anche a piacerci l’impiegato, e nessuno ce l’ha chiesto.\n\nDickens prima racconta, perché vuole andare avanti. Poi rallenta dove vuole farci sentire il freddo."
  },
  {
   "heading": "Scegli un dettaglio che significhi qualcosa",
   "body": "Mostrare non è lo stesso che descrivere. Un lungo elenco di quello che c’è in una stanza può essere piatto come “era triste”. Un dettaglio utile fa due cose: lo vediamo, e ci dice qualcosa di qualcuno.\n\nEcco una cucina, in tre modi.\n\n- **“La cucina era carina.”** Non la vediamo.\n- **“La cucina aveva pareti bianche, un tavolo e quattro sedie.”** La vediamo, e non abbiamo scoperto niente.\n- **“Intorno al tavolo c’erano quattro sedie, e una era piena di vecchia posta.”** Adesso manca qualcuno, o qualcuno ha smesso di aspettare ospiti.\n\nLa terza non è più bella. Ha dentro una domanda.\n\nPer trovare un dettaglio così, chiediti che cosa noterebbe questa persona oggi, con questo umore. Chi ha fame vede il pane. Chi sta per traslocare vede sullo stipite della porta i segni dove misuravano i bambini.\n\nSpesso ne basta uno. Se ne hai tre buoni, tieni quello che ricorderesti domani."
  },
  {
   "heading": "Mostrare invece di raccontare: otto coppie da confrontare",
   "body": "Prima viene quello che vogliamo far sapere, poi un modo per farlo vedere. Le tue saranno diverse, perché i tuoi personaggi sono altri.\n\n- **Era furioso.** Piegò la lettera sempre più piccola, finché non si piegò più.\n- **Era nervosa.** Lesse il cartello sulla porta, poi lo rilesse.\n- **Erano poveri.** Accendevano il riscaldamento quando suonavano alla porta.\n- **Si sentiva solo.** Chiese al corriere com’erano le strade.\n- **Era fiera di lui.** A mezzogiorno lo sapevano già tutti i vicini.\n- **Mentiva.** Le disse l’ora esatta, e lei non gliel’aveva chiesta.\n- **Faceva freddo.** Il cane non voleva più scendere dai piedi di lei.\n- **Erano innamorati.** Avevano perso l’autobus tutti e due, e nessuno dei due ne aveva parlato.\n\nNota quante poche usano un viso o un battito del cuore. Pugni stretti, cuori che corrono e lacrime sono la prima cosa che viene in mente a quasi tutti, e le abbiamo lette così spesso che non le vediamo quasi più. Quello che una persona fa con una cosa qualunque, una lettera o un campanello, è soltanto suo.\n\nUna coppia può anche voler dire altro. “Il cane non voleva più scendere dai piedi di lei” potrebbe significare che il cane è preoccupato per lei. Lo decidono le frasi intorno."
  },
  {
   "heading": "Riscrivi un paragrafo piatto, passo dopo passo",
   "body": "Ines ha 14 anni. I suoi genitori si sono separati, e oggi vede per la prima volta il nuovo appartamento del padre. Ecco una prima bozza.\n\n> Ines era nervosa. L’appartamento era piccolo e triste. Vedeva che suo padre ce la metteva tutta, e le faceva pena. Mangiarono la pizza e lei finse di essere contenta.\n\nCi racconta cinque sentimenti in quattro frasi. Comincia sottolineandoli: *nervosa, triste, ce la metteva tutta, pena, finse*. Poi chiediti che cosa vedresti se fossi in quella stanza.\n\n- **Ce la metteva tutta.** Ha comprato delle cose nuove per la sua visita.\n- **Triste.** C’è una cosa sola di tutto, o al massimo due.\n- **Finse.** Dice una cosa gentile che non è del tutto vera.\n\nAdesso riscrivilo solo con queste.\n\n> C’erano due piatti, due forchette e due bicchieri. Uno dei piatti aveva ancora il prezzo attaccato dietro.\n>\n> “Non sapevo che cosa volessi”, disse suo padre. Aveva ordinato tre pizze.\n>\n> “È fantastico”, disse Ines. Girò il piatto dal verso giusto e lo posò in fretta, perché lui non vedesse che lei aveva visto.\n\nNessun sentimento viene nominato, e ce ne sono più di prima. Ce n’è perfino uno nuovo. Lei lo sta proteggendo, e la prima bozza non lo sapeva.\n\nSuccede spesso. Quando cerchi qualcosa da mostrare, scopri di che cosa parla la scena."
  },
  {
   "heading": "Parole filtro: togli la persona che guarda",
   "body": "Certe parole mettono una finestra tra noi e la scena senza farsi notare: *vide, notò, sentì, provò, si rese conto*. Si chiamano parole filtro. Stiamo già guardando con i suoi occhi, quindi non serve dirci che li ha.\n\n- **Con la finestra:** Ines notò che sul piatto c’era un prezzo.\n- **Senza:** Il piatto aveva ancora il prezzo attaccato dietro.\n\n- **Con la finestra:** Sentì che a suo padre cadeva qualcosa in cucina, e si sentì preoccupata.\n- **Senza:** In cucina si ruppe qualcosa. “Tutto bene”, gridò suo padre, prima che lei chiedesse.\n\nLa seconda versione è più vicina, e di solito più corta.\n\nTieni la parola quando l’evento è proprio il vedere. “Lei lo vide”, dopo un anno lontani, è un momento intero in tre parole, e sarebbe un peccato migliorarlo."
  },
  {
   "heading": "Quando è meglio raccontare",
   "body": "Una storia che mostra tutto non arriva mai all’ora di pranzo. Raccontare è il tuo modo di viaggiare.\n\n- **Per attraversare il tempo.** “Ci andò un fine settimana sì e uno no, fino all’estate.”\n- **Per dare un fatto che nessuno ha bisogno di sentire.** “L’appartamento era a venti minuti di tram.”\n- **Quando l’abbiamo già visto.** Se hai mostrato una brutta cena, le tre successive possono essere “la cena fu uguale”.\n- **Quando la cosa è così grande che le parole semplici sono più forti.** “Suo fratello non tornò a casa.” Una pagina di lacrime la renderebbe più piccola.\n- **Quando chi racconta è una buona compagnia.** Dickens potrebbe mostrarci che Scrooge è avaro. Gli piace anche dircelo, e a noi piace ascoltarlo.\n\nPer decidere, chiediti se in quel momento cambia qualcosa. Se una persona esce dalla stanza diversa da come è entrata, fermati e mostralo. Se deve solo arrivare da lunedì a giovedì, raccontalo e vai avanti.\n\nLe fiabe raccontano quasi tutto, e la gente se le tramanda da secoli. Se ami quel suono, usalo."
  },
  {
   "heading": "Mostra, poi racconta un poco",
   "body": "Le due cose lavorano bene insieme. Dopo che hai mostrato un momento, una sola frase semplice può renderlo più grande, perché dice qualcosa che la scena non poteva dire.\n\n> Girò il piatto dal verso giusto e lo posò in fretta, perché lui non vedesse che lei aveva visto. Era la prima volta che era lei a prendersi cura di lui, e non il contrario.\n\nL’ultima frase racconta. Non ripete quello che abbiamo visto, dice che posto ha questo momento nella sua vita. Confrontala con questa:\n\n> Girò il piatto dal verso giusto e lo posò in fretta, perché lui non vedesse che lei aveva visto. Le faceva pena e non voleva ferirlo.\n\nQui la seconda frase spiega la prima. Avevamo già capito, e adesso sembra che chi scriveva avesse paura di no.\n\nPerciò, quando trovi un sentimento subito dopo un buon dettaglio, coprilo con la mano e leggi il brano senza. Se non si perde niente, lascialo andare. Se si perde qualcosa, hai trovato una frase che merita di restare."
  },
  {
   "heading": "Che aspetto ha una scena che mostra troppo",
   "body": "Quando si prende gusto a mostrare, è facile mostrare tutto insieme.\n\n> Il cuore di Ines martellava. Aveva i palmi umidi. Deglutì, si morse il labbro e si attorcigliò la tracolla della borsa intorno alle nocche bianche, mentre un brivido le scendeva lungo la schiena.\n\nSta solo suonando un campanello. Sei segni dello stesso sentimento non la rendono sei volte più nervosa. Ci fanno chiedere che cosa ci sia dietro la porta, ed è un uomo con tre pizze.\n\nEcco due vie d’uscita.\n\n- **Tienine uno, e fallo diventare suo.** “Ines provò il sorriso davanti al campanello.”\n- **Raccontalo, e vai avanti.** “Ines fu nervosa per tutte le scale.”\n\nLa seconda racconta e basta, e non c’è niente di male. Bastano sette parole per arrivare alla porta, e dentro i piatti aspettano.\n\nChi legge guarda con più attenzione le cose a cui dedichi tempo. Se mostri una cosa piccola per mezza pagina, si aspetterà che conti più avanti. A volte è proprio il trucco che vuoi."
  },
  {
   "heading": "Prova su una pagina tua",
   "body": "Prendi una pagina che hai già scritto e ripassala una volta.\n\n1. Sottolinea ogni sentimento nominato.\n2. Segna l’unico punto in cui per qualcuno cambia qualcosa.\n3. Mostra quel punto. Lascia che un dettaglio porti il sentimento che hai sottolineato.\n4. Guarda il resto. Quello che serve solo ad arrivarci si può raccontare, e probabilmente accorciare.\n5. Leggi ad alta voce e nota dove ti annoi. La prima persona che ti legge sei tu.\n\nSe scrivi su {{productName}}, cambia la pagina stessa, senza farne prima una copia. L’editor conserva le versioni precedenti di un capitolo per 90 giorni. Apri “Cronologia”, scegli la versione precedente alle tue modifiche, e ti segna quello che hai aggiunto e quello che hai tolto. Quel confronto insegna molto. Se la pagina nuova è fatta soprattutto di parole aggiunte, forse hai mostrato troppo. Se ti piaceva di più quella vecchia, puoi ripristinarla.\n\nSu carta, usa un secondo colore.\n\nFallo quando una bozza è finita, non mentre la scrivi. In una prima bozza “era triste” è un’ottima nota per te. Segna il punto in cui tornerai."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di mostrare che qualcuno aspetta notizie, senza usare la parola. Scrivi prima il tuo, se puoi. Potrebbe andare così.\n\n> Il signor Osei pulì il forno. Pulì la mensola sopra il forno. Prese il telefono, lo guardò davanti, lo guardò dietro e lo rimise esattamente dov’era.\n>\n> “Potresti andare a fare due passi”, disse sua moglie.\n>\n> “Sta per piovere.”\n>\n> Guardarono tutti e due la finestra. Il sole copriva tutto il pavimento.\n\n**Che cosa viene mostrato?** Una persona che non riesce a stare ferma e non vuole allontanarsi dal telefono. Il motivo che dà è così debole che sappiamo che ce n’è un altro.\n\n**Che cosa viene raccontato?** Ancora niente. La riga dopo potrebbe essere: “Era il nono giorno.” Quattro parole che raccontano, e il forno pulito ha un altro aspetto.\n\n**Che cosa resta fuori?** Quali sono le notizie. Tu lo sai, e chi legge vuole saperlo. È un buon punto in cui chiudere una prima pagina."
  }
 ],
 "example": {
  "title": "Canto di Natale",
  "author": "Charles Dickens",
  "text": "Leggi le prime pagine e fermati al fuoco dell’impiegato. Fin lì Dickens soprattutto ci racconta di Scrooge: com’è fatto, e come la gente per strada lo evita. Poi la porta dell’ufficio è aperta e guardiamo. Nota quali parti ricordi un’ora dopo, e se erano raccontate o mostrate. Forse non sono quelle che ti aspetti.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "In attesa di notizie",
  "text": "Qualcuno è a casa e aspetta notizie. Mostralo in 80-120 parole. Non usare le parole *aspettare*, *nervosismo*, *preoccupazione* o *notizie*, e non dire quali sono.\n\nPoi aggiungi alla fine una frase che racconta. Deve dire qualcosa che la scena non può dire, per esempio da quanto tempo va avanti.\n\nLeggi le due versioni, con l’ultima frase e senza. Tieni quella che ti piace di più.\n\nPer conservarla, comincia una nuova storia su {{productName}} e lasciala in bozza. Nella pagina dopo squilla il telefono.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Show, don’t tell: esempi, e quando è meglio raccontare",
  "description": "Che cosa vuol dire “show, don’t tell”: otto esempi da confrontare, un paragrafo riscritto passo dopo passo e quando invece è meglio raccontare.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: “Mostre, não conte”: quando mostrar e quando contar
select pg_temp.publish_guide_translation('show-and-tell', 'pt', $json${
 "title": "“Mostre, não conte”: quando mostrar e quando contar",
 "summary": "Veja o mesmo momento contado, mostrado e exagerado, e aprenda a escolher.",
 "subtitle": "O que quer dizer “mostre, não conte”, oito pares para comparar e um parágrafo sem vida reescrito passo a passo.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 2,
 "minutes": 13,
 "intro": "“Mostre, não conte” quer dizer dar a quem lê algo para ver ou ouvir, e deixar que a pessoa descubra o sentimento. “Ela estava com raiva” conta. “Ela pôs o prato na mesa com tanta força que o garfo pulou” mostra.\n\nÉ provavelmente o conselho mais repetido sobre escrita, e é metade de uma boa ideia. Os livros que as pessoas amam estão cheios de coisas contadas. Eles contam que dez anos se passaram, que ninguém gostava do tio, que a cidade nunca mais foi a mesma.\n\nEntão você pode fazer as duas coisas. A parte interessante é escolher, e ninguém mais pode escolher pela sua história. Aqui está um jeito de experimentar numa página sua.",
 "steps": [
  {
   "heading": "Veja um escritor fazer as duas coisas: Um conto de Natal",
   "body": "Charles Dickens quer que a gente saiba que Scrooge é avarento. Quase no começo de [*Um conto de Natal*](/s/a-christmas-carol-classic), ele simplesmente diz isso, a plenos pulmões.\n\n> Ah, mas que mão fechada tinha aquele Scrooge! Um velho pecador que espremia, torcia, agarrava, raspava, arrancava e sempre cobiçava mais!\n\nIsso é contar, e é maravilhoso. Dá para ouvir alguém se divertindo.\n\nUma página depois estamos no escritório de Scrooge, numa tarde gelada, com o empregado que trabalha para ele.\n\n> Scrooge tinha um fogo muito pequeno, mas o do empregado era tão menor que parecia um único pedaço de carvão.\n\nIsso é mostrar. O empregado não pode pôr mais carvão, porque Scrooge guarda a caixa na própria sala. Então ele põe o cachecol e tenta se aquecer na vela.\n\nVeja o que cada trecho faz. O primeiro nos dá uma opinião sobre Scrooge. O segundo nos dá um pedaço de carvão, e a opinião quem forma somos nós. Também começamos a gostar do empregado, e ninguém pediu isso.\n\nDickens primeiro conta, porque quer seguir em frente. Depois vai mais devagar onde quer que a gente sinta o frio."
  },
  {
   "heading": "Escolha um detalhe que signifique alguma coisa",
   "body": "Mostrar não é o mesmo que descrever. Uma lista comprida do que há numa sala pode ser tão sem vida quanto “ela estava triste”. Um detalhe útil faz duas coisas: dá para vê-lo, e ele diz algo sobre alguém.\n\nAqui está uma cozinha, de três jeitos.\n\n- **“A cozinha era bonita.”** Não dá para ver.\n- **“A cozinha tinha paredes brancas, uma mesa e quatro cadeiras.”** Dá para ver, e não descobrimos nada.\n- **“A mesa tinha quatro cadeiras, e uma delas estava cheia de correspondência velha.”** Agora falta alguém, ou alguém deixou de esperar visitas.\n\nA terceira não é mais bonita. Ela tem uma pergunta dentro.\n\nPara achar um detalhe assim, pergunte o que essa pessoa notaria hoje, com esse humor. Quem está com fome vê o pão. Quem está prestes a se mudar vê, no batente da porta, os riscos onde mediam as crianças.\n\nMuitas vezes um só basta. Se tiver três bons, fique com aquele de que você se lembraria amanhã."
  },
  {
   "heading": "Mostre, não conte: oito pares para comparar",
   "body": "Primeiro vem o que queremos que se saiba, depois um jeito de deixar ver. Os seus serão diferentes, porque os seus personagens são outros.\n\n- **Ele estava furioso.** Dobrou a carta cada vez menor, até ela não dobrar mais.\n- **Ela estava nervosa.** Leu o aviso na porta, depois leu de novo.\n- **Eles eram pobres.** Ligavam o aquecedor quando a campainha tocava.\n- **Ele se sentia sozinho.** Perguntou ao entregador como estavam as estradas.\n- **Ela tinha orgulho dele.** Ao meio-dia, os vizinhos todos já sabiam.\n- **Ele estava mentindo.** Disse a ela a hora exata, e ela não tinha perguntado.\n- **Fazia frio.** O cachorro não queria sair de cima dos pés dela.\n- **Eles estavam apaixonados.** Os dois tinham perdido o ônibus, e nenhum tinha comentado.\n\nRepare como poucos usam um rosto ou uma batida de coração. Punhos cerrados, corações disparados e lágrimas são a primeira ideia de quase todo mundo, e já foram lidos tantas vezes que mal se veem. O que alguém faz com uma coisa comum, uma carta ou uma campainha, é só daquela pessoa.\n\nUm par também pode querer dizer outra coisa. “O cachorro não queria sair de cima dos pés dela” pode significar que o cachorro está preocupado com ela. Quem decide são as frases em volta."
  },
  {
   "heading": "Reescreva um parágrafo sem vida, passo a passo",
   "body": "Inês tem 14 anos. Os pais se separaram, e hoje ela vê pela primeira vez o apartamento novo do pai. Aqui está um primeiro rascunho.\n\n> Inês estava nervosa. O apartamento era pequeno e triste. Ela via que o pai estava se esforçando muito e sentiu pena dele. Eles comeram pizza, e ela fingiu que estava feliz.\n\nEle conta cinco sentimentos em quatro frases. Comece sublinhando cada um: *nervosa, triste, se esforçando, pena, fingiu*. Depois pergunte o que você veria se estivesse naquela sala.\n\n- **Se esforçando.** Ele comprou coisas novas para a visita dela.\n- **Triste.** Há uma coisa só de cada, ou duas no máximo.\n- **Fingiu.** Ela diz uma coisa gentil que não é bem verdade.\n\nAgora escreva só com isso.\n\n> Havia dois pratos, dois garfos e dois copos. Um dos pratos ainda tinha o preço colado atrás.\n>\n> — Eu não sabia o que você ia querer — disse o pai. Ele tinha pedido três pizzas.\n>\n> — Está ótimo — disse Inês. Ela virou o prato para o lado certo e o pôs depressa na mesa, para ele não ver que ela tinha visto.\n\nNenhum sentimento é nomeado, e há mais deles do que antes. Há até um novo. Ela está protegendo o pai, e disso o primeiro rascunho não sabia.\n\nAcontece muito. Quando você procura algo para mostrar, descobre do que trata a cena."
  },
  {
   "heading": "Palavras-filtro: tire quem está olhando",
   "body": "Algumas palavras põem, sem barulho, uma janela entre nós e a cena: *ela viu, ele notou, ela ouviu, ele sentiu, ela percebeu*. São chamadas de palavras-filtro. Já estamos olhando pelos olhos dela, então ninguém precisa nos dizer que ela tem olhos.\n\n- **Com a janela:** Inês notou que havia um preço no prato.\n- **Sem ela:** O prato ainda tinha o preço colado atrás.\n\n- **Com a janela:** Ela ouviu o pai deixar cair alguma coisa na cozinha e se sentiu preocupada.\n- **Sem ela:** Alguma coisa se quebrou na cozinha. “Está tudo bem”, gritou o pai, antes que ela perguntasse.\n\nA segunda versão fica mais perto e costuma ser mais curta.\n\nFique com a palavra quando o acontecimento é justamente ver. “Ela o viu”, depois de um ano longe, é um momento inteiro em três palavras, e seria uma pena melhorá-lo."
  },
  {
   "heading": "Quando é melhor contar",
   "body": "Uma história que mostra tudo nunca chega à hora do almoço. Contar é o seu jeito de viajar.\n\n- **Para atravessar o tempo.** “Ela foi lá um fim de semana sim, outro não, até o verão.”\n- **Para dar um fato que ninguém precisa sentir.** “O apartamento ficava a vinte minutos de bonde.”\n- **Quando já vimos.** Se você mostrou um jantar ruim, os três seguintes podem ser “o jantar foi igual”.\n- **Quando a coisa é tão grande que palavras simples são mais fortes.** “O irmão dele não voltou para casa.” Uma página de lágrimas a deixaria menor.\n- **Quando quem narra é boa companhia.** Dickens poderia nos mostrar que Scrooge é avarento. Ele também gosta de contar, e nós gostamos de ouvir.\n\nPara decidir, pergunte se alguma coisa muda nesse momento. Se uma pessoa sai da sala diferente de como entrou, fique e mostre. Se ela só vai de segunda a quinta, conte e siga em frente.\n\nOs contos de fadas contam quase tudo, e as pessoas os passam adiante há séculos. Se você ama esse som, use-o."
  },
  {
   "heading": "Mostre, depois conte um pouco",
   "body": "As duas coisas funcionam bem juntas. Depois de mostrar um momento, uma única frase simples pode deixá-lo maior, porque diz algo que a cena não podia dizer.\n\n> Ela virou o prato para o lado certo e o pôs depressa na mesa, para ele não ver que ela tinha visto. Era a primeira vez que ela cuidava dele, e não o contrário.\n\nA última frase conta. Ela não repete o que vimos, diz que lugar esse momento tem na vida dela. Compare com esta:\n\n> Ela virou o prato para o lado certo e o pôs depressa na mesa, para ele não ver que ela tinha visto. Sentia pena dele e não queria magoá-lo.\n\nAqui a segunda frase explica a primeira. Já tínhamos entendido, e agora parece que quem escreveu teve medo de que não.\n\nEntão, quando encontrar um sentimento logo depois de um bom detalhe, cubra-o com a mão e leia o trecho sem ele. Se nada se perder, deixe-o ir. Se alguma coisa se perder, você achou uma frase que vale a pena guardar."
  },
  {
   "heading": "Como fica quando se mostra demais",
   "body": "Quando se pega gosto por mostrar, é fácil mostrar tudo de uma vez.\n\n> O coração de Inês martelava. As palmas das mãos estavam úmidas. Ela engoliu em seco, mordeu o lábio e enrolou a alça da bolsa nos dedos brancos, enquanto um arrepio lhe descia pelas costas.\n\nEla só está tocando uma campainha. Seis sinais do mesmo sentimento não a deixam seis vezes mais nervosa. Eles nos fazem imaginar o que há atrás da porta, e é um homem com três pizzas.\n\nAqui estão duas saídas.\n\n- **Fique com um, e que seja dela.** “Inês ensaiou o sorriso na frente da campainha.”\n- **Conte, e siga em frente.** “Inês subiu a escada inteira nervosa.”\n\nA segunda só conta, e não há nada de errado nisso. Ela chega à porta em seis palavras, e os pratos estão esperando lá dentro.\n\nQuem lê olha com mais atenção para aquilo em que você gasta tempo. Se você mostrar uma coisa pequena por meia página, vão esperar que ela importe mais adiante. Às vezes é exatamente esse o truque que você quer."
  },
  {
   "heading": "Experimente numa página sua",
   "body": "Pegue uma página que você já escreveu e passe por ela uma vez.\n\n1. Sublinhe cada sentimento que é nomeado.\n2. Marque o único lugar em que alguma coisa muda para alguém.\n3. Mostre esse lugar. Deixe um detalhe levar o sentimento que você sublinhou.\n4. Olhe o resto. O que só nos leva até lá pode ser contado, e provavelmente encurtado.\n5. Leia em voz alta e veja onde dá tédio. A primeira pessoa que lê o seu texto é você.\n\nSe você escreve no {{productName}}, mude a própria página, sem fazer uma cópia antes. O editor guarda as versões anteriores de um capítulo por 90 dias. Abra “Histórico”, escolha a versão de antes de você começar, e ele marca o que você acrescentou e o que tirou. Essa comparação ensina muito. Se a página nova tiver principalmente palavras acrescentadas, talvez você tenha mostrado demais. Se gostava mais da antiga, pode restaurá-la.\n\nNo papel, use uma segunda cor.\n\nFaça isso quando o rascunho estiver pronto, não enquanto escreve. Num primeiro rascunho, “ela estava triste” é uma ótima anotação para você. Ela marca o lugar aonde você vai voltar."
  },
  {
   "heading": "Uma resposta possível ao exercício",
   "body": "O exercício abaixo pede que você mostre que alguém está esperando uma notícia, sem usar a palavra. Escreva o seu primeiro, se puder. Poderia ficar assim.\n\n> O senhor Osei limpou o forno. Limpou a prateleira acima do forno. Pegou o telefone, olhou a frente, olhou a parte de trás e o pôs exatamente onde estava.\n>\n> — Você podia sair para dar uma volta — disse a mulher dele.\n>\n> — Vai chover.\n>\n> Os dois olharam para a janela. O sol cobria o chão inteiro.\n\n**O que é mostrado?** Uma pessoa que não consegue ficar parada e não quer se afastar do telefone. O motivo que ele dá é tão ruim que a gente sabe que existe outro.\n\n**O que é contado?** Nada ainda. A linha seguinte poderia ser: “Era o nono dia.” Quatro palavras que contam, e o forno limpo ganha outro aspecto.\n\n**O que fica de fora?** Qual é a notícia. Você sabe, e quem lê quer saber. É um bom lugar para terminar uma primeira página."
  }
 ],
 "example": {
  "title": "Um conto de Natal",
  "author": "Charles Dickens",
  "text": "Leia as primeiras páginas e pare no fogo do empregado. Até ali, Dickens principalmente conta sobre Scrooge: como ele é, e como as pessoas o evitam na rua. Depois a porta do escritório está aberta, e nós olhamos. Repare de que partes você se lembra uma hora depois, e se elas foram contadas ou mostradas. Talvez não sejam as que você espera.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "À espera de uma notícia",
  "text": "Alguém está em casa, esperando uma notícia. Mostre isso em 80 a 120 palavras. Não use as palavras *esperar*, *nervoso*, *preocupado* ou *notícia*, e não diga qual é.\n\nDepois acrescente no fim uma frase que conta. Ela deve dizer algo que a cena não pode, como há quanto tempo isso está acontecendo.\n\nLeia as duas versões, com a última frase e sem ela. Fique com a que você preferir.\n\nPara guardar, comece uma história nova no {{productName}} e deixe em rascunho. Na página seguinte, o telefone toca.",
  "minutes": 15
 },
 "related": [
  "writing-dialogue",
  "making-characters-people-care-about",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Mostre, não conte: exemplos, e quando é melhor contar",
  "description": "O que quer dizer “mostre, não conte”: oito exemplos para comparar, um parágrafo reescrito passo a passo e os momentos em que contar funciona melhor.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum creezi un personaj de care cititorilor le pasă
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'ro', $json${
 "title": "Cum creezi un personaj de care cititorilor le pasă",
 "summary": "Dă-i cuiva o dorință, o frică și o calitate care îl bagă în bucluc.",
 "subtitle": "Vezi din ce e făcută Anne de la Green Gables, apoi construiește un personaj, de la o listă plată la o scenă, cu o dorință, o nevoie și un secret.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Ca să ne pese de un personaj, dă-i ceva ce își dorește, ceva de care îi e frică și un motiv pentru care nu poate cere pur și simplu ajutor. Culoarea părului și mâncarea preferată pot aștepta. Începe să ne pese când cineva vrea ceva și vedem ce l-ar putea costa.\n\nNu trebuie să fie simpatic. Mergem după mincinoși, lași și lăudăroși îngrozitori cărți întregi, cât timp înțelegem de ce fac ce fac.\n\nMai jos, un personaj trece de la o listă plictisitoare la o scenă. Împrumută ce îl ajută pe al tău. Oamenii de pe hârtie, ca și ceilalți, nu se nasc de fiecare dată în aceeași ordine.",
 "steps": [
  {
   "heading": "Uită-te din ce e făcut un personaj celebru: Anne Shirley",
   "body": "În [*Anne de la Green Gables*](/s/anne-of-green-gables-agiggc) de L. M. Montgomery, un fermier timid, pe nume Matthew, se duce la gară să ia un băiat orfan, care o să ajute la fermă. În locul lui așteaptă o fată de unsprezece ani. Ea nu știe că s-a făcut o greșeală. Uite ce spune în primele minute.\n\n- **„Începusem să mă tem că nu mai veniți după mine.”** Îi spune unui străin de ce îi e frică, aproape imediat.\n- **„M-aș fi dus de-a lungul șinelor până la cireșul acela mare, sălbatic, de la cotitură și m-aș fi urcat în el să stau toată noaptea.”** Avea un plan pentru cazul în care o uită. E un plan minunat și trist, pentru că un copil îl face doar dacă se așteaptă să aibă nevoie de el.\n- **„E în ea tot ce am pe lume, dar nu e grea.”** Vorbește despre geanta ei. Pare veselă, iar partea tristă o deducem singuri.\n- **„N-am fost niciodată a nimănui, nu cu adevărat.”** Asta e, lucrul pe care îl vrea.\n\nNu ne-a spus nimeni că Anne e curajoasă, singură sau plină de imaginație. Ne-am dat seama noi, iar la ce descoperi singur ții.\n\nUită-te apoi la Matthew. Știe că ceruseră un băiat și nu se îndură să spună asta. Acum vrem și noi ceva. Vrem să nu-i spună."
  },
  {
   "heading": "Începe cu ce își dorește",
   "body": "Așa ne facem mulți dintre noi primul personaj.\n\n> Vlad are 16 ani. E înalt și are ochi căprui. E bun la suflet, puțin timid și îi place muzica. Înainte de școală duce pâine cu bicicleta.\n\nAi putea trece pe lângă el pe stradă și l-ai uita. Poate că fiecare cuvânt e adevărat, dar niciunul nu-l pune să facă ceva. Așa că dă-i o dorință și fă din ea ceva ce s-ar putea filma.\n\n- *Vlad vrea să fie fericit.* Nu se vede, așa că nu știm când reușește.\n- *Vlad vrea să fie muzician.* Mai bine, dar azi nu trebuie să se întâmple nimic.\n- *Vlad vrea să cumpere înapoi, până vineri, chitara din vitrina consignației.* Acum are unde să se ducă, un preț de plătit și un ceas care merge.\n\nCând ai o dorință, întreabă de ce trebuie să fie acum și de ce tocmai el. Răspunsurile aduc de obicei și povestea. De ce vineri? Pentru că vineri vine fratele lui acasă. De ce Vlad? Pentru că e chitara fratelui, iar cel care a vândut-o e Vlad.\n\nMerge și o dorință tăcută. Cineva își poate petrece o poveste întreagă încercând să treacă de o cină fără să i se pună o anumită întrebare."
  },
  {
   "heading": "Ce vrea și de ce are nevoie nu e același lucru",
   "body": "Ce vrea un personaj e ce ți-ar spune el. De ce are nevoie e ce ar prefera să nu audă. Multe povești trăiesc în spațiul dintre cele două.\n\n- **Vlad vrea** chitara înapoi în husă înainte ca fratele lui să deschidă ușa.\n- **Vlad are nevoie** să-i spună fratelui ce a făcut.\n- **Îi e frică** să nu-și piardă de tot încrederea fratelui.\n\nUite ce face frica. Ea explică de ce aleargă prin oraș o săptămână, când ar ajunge o propoziție sinceră. Dacă știi de ce îi e frică unui om, știi pe lângă ce ușă o să tot treacă.\n\nTot acolo e și finalul. Vlad poate să recapete chitara și să nu spună niciodată nimic, sau s-o piardă și să spună adevărul, sau amândouă. Sunt povești diferite, iar tu alegi.\n\nDacă scrii pe {{productName}}, fiecare personaj are o pagină în Atlasul poveștii, planul privat care vine cu fiecare poveste. Deschide grupul „Pe dinăuntru” și găsești „Ce își dorește”, „De ce are nevoie” și „Frică sau rană”, unul sub altul. Completează-le pe primele două și compară-le. Dacă spun același lucru, poate că personajul tău obține prea ușor ce vrea, și e bine să afli asta înainte de capitolul zece. Trei rânduri într-un caiet fac aceeași treabă.\n\nUnele personaje nu află niciodată de ce au nevoie. Poate fi varianta cea mai tristă sau cea mai amuzantă."
  },
  {
   "heading": "Defecte: o calitate care îl bagă în bucluc",
   "body": "Poate ai auzit că un personaj are nevoie de un defect. E un sfat bun, dar de multe ori iese un om drăguț cu un obicei prost lipit deasupra, de exemplu „împiedicat”. Ia-o din partea cealaltă. Pornește de la ce are mai bun și întreabă când iese prost.\n\nVlad nu știe să spună nu. Uite cum întâi îl ajută, apoi îl costă.\n\n- O clientă în vârstă îl roagă să-i urce cumpărăturile patru etaje. Le urcă, iar ea povestește pe toată strada ce băiat bun e.\n- Brutarul îl roagă să mai facă o tură. O face și mai câștigă ceva pentru chitară.\n- Un prieten îi cere niște bani împrumut, doar până săptămâna viitoare. Sunt banii de chitară și e miercuri.\n\nE aceeași calitate de fiecare dată. Ne plăcea la el, așa că nu ne putem supăra cu adevărat când strică totul. Ne vine doar să țipăm la carte.\n\nMerge cu aproape orice. O prietenă loială minte pentru cine nu trebuie. Un om prevăzător verifică harta în timp ce pleacă ultimul autobuz. Imaginația lui Anne te face să te simți bine lângă ea și tot imaginația o ține atât de ocupată cu visatul, că se ard lucrurile în cuptor.\n\nMerge și cu oamenii dificili. Ia ce au mai rău și găsește ziua în care asta salvează pe cineva."
  },
  {
   "heading": "De la plat la viu: un paragraf rescris",
   "body": "Pune-l acum într-o scenă. Varianta asta ne spune tot.\n\n> Vlad s-a oprit în fața magazinului. Se simțea vinovat pentru că vânduse chitara fratelui său. Era un băiat bun, dar îi era frică de ce o să spună fratele lui. A intrat și a întrebat-o pe patroană cât costă chitara.\n\nAvem datele și niciun motiv să ne aplecăm spre pagină. Scoate deci ce simte și pune-l să facă ceva ce ar face un om care simte asta.\n\n> Vlad și-a rezemat bicicleta unde patroana nu putea vedea numele brutăriei.\n>\n> Chitara era tot în vitrină. O ștersese cineva de praf. Abțibildul pus de fratele lui pe spate, cel cu balena, nu mai era.\n>\n> – Cât costă aia? a întrebat el, de parcă ar fi fost mai multe.\n>\n> – Ar trebui să știi, a zis patroana. Erai aici când am cumpărat-o.\n\nAscunde bicicleta. Caută abțibildul. Se preface că e străin. Ne dăm seama că îi e rușine și nimeni n-a folosit cuvântul.\n\nȘi detaliile sunt alese. Ochii căprui i se potrivesc oricui. Abțibildul cu balena poate fi doar al chitarei ăsteia și al acestor doi frați. Când descrii pe cineva, caută lucrul care nu i s-ar potrivi nimănui altcuiva din poveste.\n\nUn simplu „îi era rușine” e uneori exact ce trebuie, de exemplu când ai de trecut o săptămână întreagă într-un rând. Tu hotărăști ce momente merită varianta lentă."
  },
  {
   "heading": "Lasă-l să spună una și să facă alta",
   "body": "Oamenii se contrazic și după asta îi recunoaștem. Cineva zice „sunt bine” și spală aceeași cană de două ori. Cineva zice că nu-i pasă cine vine la petrecere și ridică ochii de fiecare dată când se deschide ușa.\n\nDă-i personajului tău o asemenea fisură.\n\n- **Ce spune:** „E doar o chitară.”\n- **Ce face:** în fiecare dimineață o ia pe drumul mai lung spre școală, pe lângă vitrină.\n\nCititorul le vede pe amândouă și o crede pe a doua. N-ai avut nimic de explicat.\n\nO surpriză funcționează la fel, dacă are o rădăcină. Când ajunge Anne, sora lui Matthew, Marilla, întreabă la ce le-ar folosi o fată la fermă. Matthew, care nu vorbește aproape niciodată, răspunde: „Poate i-am folosi noi ei la ceva.” Nu se aștepta nimeni și e întru totul el. A tăcut atâta vreme, că nu observaserăm cât se gândea.\n\nAșa că, atunci când personajul tău face ceva neașteptat, uită-te înapoi și caută un semn mic dinainte. Dacă nu există, poți să te întorci și să pui unul. Cititorii o să creadă că ai plănuit totul de la început."
  },
  {
   "heading": "Cum faci un personaj original",
   "body": "Personajele originale vin rar dintr-un păr ciudat, un nume neobișnuit sau un trecut tragic. Vin din al doilea sau al treilea răspuns, nu din primul. Ia un tip pe care îl știe toată lumea și întreabă la ce ne așteptăm. Apoi schimbă unul dintre lucrurile astea și află de ce e așa.\n\n- **Profesoara severă.** Ne așteptăm să urască gălăgia. De fapt, lasă ușa clasei deschisă, pentru că nu suportă liniștea. De când?\n- **Clovnul clasei.** Ne așteptăm să vrea atenție. De fapt, e amuzant doar când e de față sora lui mai mică. Ce acoperă?\n- **Bătrânul care nu iese niciodată.** Ne așteptăm să fie singur. De fapt, are mai mulți musafiri decât oricine de pe stradă, mereu după ce se întunecă. Cine sunt?\n\nÎntrebarea de la sfârșit contează mai mult decât răsturnarea. O răsturnare fără motiv e un costum. Cu un motiv, e un om.\n\nTe pot ajuta oamenii pe care îi știi. Ia felul în care unchiul tău împăturește ziarul, obiceiul unei prietene de a răspunde înainte să termini și un râs auzit în autobuz. Amestecă trei oameni într-unul, schimbă ce i-ar da de gol și ai pe cineva nou. E mai frumos decât să pui un om adevărat în poveste și ești liber să-l lași să se poarte urât."
  },
  {
   "heading": "Dă-le un motiv și personajelor mici",
   "body": "Patroana consignației apare doar pe două pagini din povestea lui Vlad. Ar putea fi un perete care spune prețul. Dă-i o singură dorință a ei și scena se trezește.\n\n- **Vrea să vândă chitara azi**, pentru că trebuie să plătească chiria. Acum Vlad are concurență.\n- **Vrea să știe de ce a vândut-o.** Acum el trebuie să mintă și nu se pricepe.\n- **Vrea să stea de vorbă cu cineva.** Acum el nu poate pleca, iar brutarul așteaptă.\n\nAlege una. Nu trebuie s-o explici, iar cititorul poate nu află niciodată de chirie. Tu știi, așa că ea o să vorbească precum un om care mai are și altă treabă.\n\nAsta ajută cel mai mult la cei care stau în calea personajului principal. Din locul ei, un băiat i-a vândut o chitară, ea a plătit-o, iar acum el o vrea înapoi. Are dreptate. Doi oameni care au amândoi dreptate îți dau o scenă mai bună decât un erou și cineva nepoliticos.\n\nUn chelner care aduce supa poate doar să aducă supa. Păstrează asta pentru cei care schimbă ceva."
  },
  {
   "heading": "Cât trebuie să știi despre un personaj înainte să scrii?",
   "body": "Mai puțin decât cer cele mai multe chestionare. Poți răspunde la o sută de întrebări despre culoarea preferată a cuiva și animalele din copilărie și tot să nu știi ce ar face cu un portofel găsit pe stradă.\n\nDacă îți place să plănuiești, atât ajunge ca să începi:\n\n- Ce vrea săptămâna asta?\n- De ce îi e frică?\n- La ce se pricepe și când iese prost?\n- Ce ascunde și de cine?\n\nDacă nu-ți place să plănuiești, scrie o pagină în care personajul tău vrea ceva mic și cineva îi spune nu. Pagina aceea o să-ți spună mai multe decât un formular. După aceea notează ce ai aflat, pentru că la capitolul șase n-o să mai știi dacă fratele e mai mare sau mai mic. Ghidul despre [cum rămâne un personaj același](/guides/characters/keeping-a-character-consistent) îți arată o metodă.\n\nÎn ambele cazuri, la un moment dat personajul o să te facă să te răzgândești. Ai plănuit ca Vlad să mărturisească, iar el deschide gura și mai spune o minciună. Mergi după el o pagină și vezi. Planul era o presupunere despre cineva pe care încă nu-l cunoscuseși."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere un personaj care vrea ceva mic și nu poate să spună. Scrie-l întâi pe al tău, dacă poți. Ar putea ieși așa.\n\n> – Stați dumneavoastră la geam, a zis Ilinca. Mie mi-e totuna.\n>\n> Bărbatul i-a mulțumit și s-a așezat. A scos un ziar și l-a deschis peste tot geamul.\n>\n> Ilinca s-a uitat la spatele ziarului. Mai erau unsprezece minute până la pod. A citit o reclamă la scaune de grădină. A mai citit-o o dată.\n>\n> – Coborâți curând? a întrebat ea.\n>\n> – La capăt.\n>\n> – Ce bine, a zis Ilinca și a scos aparatul foto din geantă, apoi l-a pus la loc.\n\n**Ce vrea?** Să vadă ceva de pe pod și să-i facă o poză. Nu spune asta niciodată.\n\n**Ce îi stă în cale?** Buna-creștere. Ea i-a oferit locul, așa că o costă tocmai ce are mai bun.\n\n**Ce facem noi, cititorii?** Ne vine să-i smulgem omului ziarul din mână. Așa e când îți pasă de un personaj și au fost de ajuns mai puțin de o sută de cuvinte.\n\nNu știm ce e la pod. Dacă vrei să afli, ăla e capitolul unu."
  }
 ],
 "example": {
  "title": "Anne de la Green Gables",
  "author": "L. M. Montgomery",
  "text": "Anne nu se oprește niciodată din vorbit și asta face parte din meșteșug. Fiecare vorbă veselă are înăuntru un lucru mic și trist, ca o geantă care nu e grea sau o noapte într-un copac. Citește în capitolul doi drumul de la gară la fermă și caută lucrurile astea. Apoi observă ce nu spune Matthew și cât de multe știi despre el când ajung.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Cineva care nu poate să spună",
  "text": "Alege un om și dă-i ceva mic de dorit în următoarele zece minute: un loc, un răspuns, ultima bucată de prăjitură. Apoi hotărăște de ce nu poate pur și simplu să ceară.\n\nScrie între 100 și 150 de cuvinte. Mai pune în scenă un om, care vrea altceva. Nu numi niciun sentiment.\n\nCând termini, roagă pe cineva să citească și să-ți spună ce voia personajul tău. Dacă știe, ai reușit. Dacă nu, adaugă un lucru pe care personajul îl face cu mâinile.\n\nPoți s-o începi ca poveste nouă pe {{productName}} și s-o ții ca ciornă. Dacă vezi că vrei să știi ce urmează, ai deja personajul.",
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
  "title": "Cum creezi un personaj de care cititorilor le pasă",
  "description": "Cum creezi un personaj: ce vrea, de ce are nevoie, de ce îi e frică. Vezi cum un personaj plat devine o scenă, apoi scrie-o pe a ta.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Skapa en karaktär som läsaren bryr sig om
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'sv', $json${
 "title": "Skapa en karaktär som läsaren bryr sig om",
 "summary": "Ge någon en vilja, en rädsla och en god egenskap som ställer till det.",
 "subtitle": "Plocka isär Anne på Grönkulla och bygg sedan en karaktär från en platt lista till en scen, med något hon vill, något hon behöver och en hemlighet.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Ska läsaren bry sig om en karaktär behöver hon vilja något, vara rädd för något och ha en anledning till att inte bara kunna be om hjälp. Hårfärg och favoritmat kan komma senare. Läsaren börjar bry sig när någon vill något och vi ser vad det kan kosta.\n\nKaraktären måste inte vara snäll. Vi följer lögnare, fegisar och hopplösa skrytmånsar genom hela böcker, så länge vi förstår varför de gör som de gör.\n\nHär nedanför går en karaktär från en tråkig lista till en scen. Låna de delar som hjälper din. Människor på papper blir inte till i samma ordning varje gång, precis som alla andra.",
 "steps": [
  {
   "heading": "Plocka isär en berömd karaktär: Anne Shirley",
   "body": "I [*Anne på Grönkulla*](/s/anne-of-green-gables-agiggc) av L. M. Montgomery kör en blyg bonde som heter Matthew till stationen för att hämta en föräldralös pojke, som ska hjälpa till på gården. Där väntar i stället en flicka på elva år. Hon vet inte att det har blivit fel. Titta på vad hon säger under de första minuterna.\n\n- **”Jag började bli rädd att ni inte skulle komma och hämta mig.”** Hon berättar för en främling vad hon är rädd för, nästan med en gång.\n- **”Då hade jag gått längs spåret till det stora vildkörsbärsträdet i kurvan och klättrat upp och stannat där hela natten.”** Hon hade en plan för att bli bortglömd. Det är en underbar plan och en sorglig, för ett barn gör den bara om hon tror att den kommer att behövas.\n- **”Jag har allt jag äger i den, men den är inte tung.”** Hon menar sin väska. Hon låter glad, och det sorgliga får vi räkna ut själva.\n- **”Jag har aldrig hört ihop med någon, inte på riktigt.”** Där är det, det hon vill ha.\n\nIngen har sagt till oss att Anne är modig, ensam eller full av fantasi. Vi räknade ut det, och det man räknar ut själv håller man fast vid.\n\nTitta sedan på Matthew. Han vet att de hade bett om en pojke, och han förmår inte säga det. Nu vill vi också något. Vi vill att han ska låta bli att berätta."
  },
  {
   "heading": "Börja med vad de vill",
   "body": "Så här gör många av oss en första karaktär.\n\n> Milo är 16. Han är lång och har bruna ögon. Han är snäll, lite blyg och älskar musik. Han kör ut bröd på cykel före skolan.\n\nDu skulle kunna möta honom på gatan och glömma honom. Vartenda ord kan vara sant, och inget av dem får honom att göra något. Ge honom alltså en vilja, och gör den till något man skulle kunna filma.\n\n- *Milo vill bli lycklig.* Det syns inte, så vi märker inte när han blir det.\n- *Milo vill bli musiker.* Bättre, men inget måste hända i dag.\n- *Milo vill köpa tillbaka gitarren i skyltfönstret på second hand-butiken före fredag.* Nu har han någonstans att gå, ett pris att betala och en klocka som tickar.\n\nNär du har en vilja frågar du varför det måste vara nu, och varför det måste vara just han. Svaren brukar ha berättelsen med sig. Varför fredag? För att hans bror kommer hem på fredag. Varför Milo? För att det är broderns gitarr, och det var Milo som sålde den.\n\nEn stillsam vilja går lika bra. Någon kan ägna en hel berättelse åt att ta sig igenom en enda middag utan att få en viss fråga."
  },
  {
   "heading": "Vilja och behov är inte samma sak",
   "body": "Det en karaktär vill är det hon skulle berätta för dig. Det hon behöver är det hon helst slipper höra. Många berättelser bor i mellanrummet.\n\n- **Milo vill** att gitarren ligger i sitt fodral igen innan hans bror öppnar dörren.\n- **Milo behöver** berätta för sin bror vad han gjorde.\n- **Han är rädd** att hans bror aldrig mer ska lita på honom.\n\nLägg märke till vad rädslan gör. Den förklarar varför han springer runt i stan en hel vecka när det räcker med en ärlig mening. Vet du vad någon är rädd för, vet du vilken dörr hon kommer att gå förbi, gång på gång.\n\nSlutet finns där också. Milo kan få tag på gitarren och aldrig säga ett ord, eller förlora den och berätta sanningen, eller göra båda. Det är olika berättelser, och du får välja.\n\nSkriver du på {{productName}} har varje karaktär en sida i Story Atlas, den privata planen som följer med varje berättelse. Öppna gruppen ”Det inre”, så står ”Vad karaktären vill ha”, ”Vad karaktären behöver” och ”Rädsla eller sår” under varandra. Fyll i de två första och jämför dem. Säger de samma sak får karaktären kanske det hon vill för lätt, och det är bra att veta före kapitel tio. Tre rader i ett anteckningsblock gör samma jobb.\n\nEn del karaktärer kommer aldrig på vad de behöver. Det kan bli den sorgligaste versionen, eller den roligaste."
  },
  {
   "heading": "Brister: en god egenskap som ställer till det",
   "body": "Du har kanske hört att en karaktär behöver en brist. Det är ett bra råd, men ofta får vi då en trevlig person med en dålig vana påklistrad, som ”klumpig”. Prova från andra hållet. Ta det bästa med henne och fråga när det går fel.\n\nMilo kan inte säga nej. Se hur det först hjälper honom och sedan kostar.\n\n- En gammal kund ber honom bära upp hennes matkassar fyra trappor. Han gör det, och hon berättar för hela gatan vilken fin pojke han är.\n- Bagaren ber honom ta en runda till. Han gör det och tjänar lite mer till gitarren.\n- En kompis vill låna pengar, bara till nästa vecka. Det är gitarrpengarna, och det är onsdag.\n\nDet är samma egenskap varje gång. Vi tyckte om den hos honom, så vi kan inte riktigt bli arga när den förstör allt. Vi vill bara skrika åt boken.\n\nDet här går att göra med nästan vad som helst. En lojal vän ljuger för fel person. En försiktig kollar kartan medan sista bussen går. Annes fantasi gör henne till gott sällskap, och den får henne också att drömma så mycket att saker bränns vid i ugnen.\n\nDet fungerar för besvärliga människor också. Ta det sämsta med dem och hitta dagen då det räddar någon."
  },
  {
   "heading": "Från platt till levande: ett stycke, omskrivet",
   "body": "Ställ honom nu i en scen. Den här versionen berättar allt.\n\n> Milo stannade utanför butiken. Han hade dåligt samvete för att han hade sålt sin brors gitarr. Han var en snäll pojke, men han var rädd för vad hans bror skulle säga. Han gick in och frågade ägaren vad den kostade.\n\nVi har fått fakta och ingen anledning att luta oss fram. Ta alltså bort det han känner, och låt honom göra något som en person med den känslan skulle göra.\n\n> Milo ställde cykeln där ägaren inte kunde se bageriets namn på den.\n>\n> Gitarren stod kvar i fönstret. Någon hade putsat den. Klistermärket som hans bror hade satt på baksidan, det med valen, var borta.\n>\n> ”Vad kostar den där?” frågade han, som om det fanns flera.\n>\n> ”Det borde du veta”, sa ägaren. ”Du var här när jag köpte den.”\n\nHan gömmer cykeln. Han letar efter klistermärket. Han låtsas vara främling. Vi märker att han skäms, och ingen använde ordet.\n\nDetaljerna är också valda. Bruna ögon passar vem som helst. Klistermärket med valen kan bara höra till den här gitarren och de här två bröderna. När du beskriver någon, leta efter det som inte skulle passa på någon annan i berättelsen.\n\nEtt enkelt ”han skämdes” är ibland precis rätt, till exempel när du ska ta dig förbi en hel vecka på en rad. Du bestämmer vilka ögonblick som förtjänar den långsamma versionen."
  },
  {
   "heading": "Låt dem säga en sak och göra en annan",
   "body": "Människor säger emot sig själva, och det är så vi känner igen dem. Någon säger ”det är bra” och diskar samma kopp två gånger. Någon säger att det är strunt samma vem som kommer på festen och tittar upp varje gång dörren öppnas.\n\nGe din karaktär ett sådant glapp.\n\n- **Vad han säger:** ”Det är bara en gitarr.”\n- **Vad han gör:** han tar omvägen till skolan, förbi skyltfönstret, varje morgon.\n\nLäsaren ser båda och tror på det andra. Du behövde inte förklara något.\n\nEn överraskning fungerar likadant, om den har en rot. När Anne kommer frågar Matthews syster Marilla vad de skulle ha för nytta av en flicka på gården. Matthew, som nästan aldrig säger något, svarar: ”Hon kanske kan ha lite nytta av oss.” Ingen såg det komma, och det är precis han. Han har varit tyst så länge att vi inte märkte hur mycket han tänkte.\n\nSå när din karaktär gör något oväntat, titta bakåt och se om det finns ett litet tecken tidigare. Finns det inte kan du gå tillbaka och lägga dit ett. Läsaren tror att du hade planerat det från början."
  },
  {
   "heading": "Så blir en karaktär sin egen",
   "body": "En karaktär blir sällan egen av konstigt hår, ett ovanligt namn eller ett tragiskt förflutet. Det egna kommer med det andra eller tredje svaret i stället för det första. Ta en typ som alla känner till och fråga vad vi väntar oss. Ändra sedan en av de sakerna, och ta reda på varför det är så.\n\n- **Den stränga läraren.** Vi tror att hon hatar oväsen. Egentligen låter hon dörren till klassrummet stå öppen för att hon inte står ut med tystnad. Sedan när?\n- **Klassens clown.** Vi tror att han vill ha uppmärksamhet. Egentligen är han bara rolig när hans lillasyster är i rummet. Vad är det han döljer?\n- **Den gamle mannen som aldrig går ut.** Vi tror att han är ensam. Egentligen har han fler besökare än någon annan på gatan, alltid när det har blivit mörkt. Vilka är de?\n\nFrågan på slutet är viktigare än vändningen. En vändning utan anledning är en utklädnad. Med en anledning är det en människa.\n\nFolk du känner kan hjälpa till. Ta din morbrors sätt att vika en tidning, en väns vana att svara innan man pratat klart och ett skratt från bussen. Blanda ihop tre människor till en och ändra det som skulle peka ut dem, så har du någon ny. Det är snällare än att sätta in en verklig person i berättelsen, och du får låta dem bära sig illa åt."
  },
  {
   "heading": "Ge de små karaktärerna en anledning också",
   "body": "Butiksägaren är bara med i Milos berättelse i två sidor. Hon skulle kunna vara en vägg som säger priset. Ge henne en enda egen vilja, så vaknar scenen.\n\n- **Hon vill sälja gitarren i dag**, för hyran ska betalas. Nu har Milo konkurrens.\n- **Hon vill veta varför han sålde den.** Nu måste han ljuga, och det är han dålig på.\n- **Hon vill ha någon att prata med.** Nu kommer han inte därifrån, och bagaren väntar.\n\nVälj en. Du behöver inte förklara den, och läsaren får kanske aldrig höra om hyran. Du vet, och därför pratar hon som någon som har annat att göra.\n\nDet här hjälper mest med dem som står i vägen för huvudpersonen. Från hennes håll är det en pojke som sålde en gitarr, hon betalade för den, och nu vill han ha tillbaka den. Hon har rätt. Två personer som båda har rätt ger en bättre scen än en hjälte och någon otrevlig.\n\nEn servitör som kommer med soppan får bara komma med soppan. Spara det här till dem som förändrar något."
  },
  {
   "heading": "Hur mycket måste du veta om karaktären innan du skriver?",
   "body": "Mindre än de flesta frågeformulär vill ha. Man kan svara på hundra frågor om någons favoritfärg och barndomens husdjur och ändå inte veta vad hon skulle göra med en plånbok hon hittade på gatan.\n\nTycker du om att planera räcker det här för att börja:\n\n- Vad vill hon den här veckan?\n- Vad är hon rädd för?\n- Vad är hon bra på, och när går det fel?\n- Vad döljer hon, och för vem?\n\nTycker du inte om att planera, skriv en sida där din karaktär vill något litet och någon säger nej. Den sidan berättar mer än ett formulär. Skriv efteråt ner vad du fick veta, för i kapitel sex minns du inte om hans bror är äldre eller yngre. Guiden om att [hålla en karaktär konsekvent](/guides/characters/keeping-a-character-consistent) visar ett sätt.\n\nI båda fallen kommer karaktären att få dig att ändra dig någon gång. Du planerar att Milo ska erkänna, och så öppnar han munnen och drar en lögn till. Följ med honom en sida och se. Planen var en gissning om någon du inte hade träffat än."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför handlar om en karaktär som vill något litet och inte kan säga det. Skriv din först om du kan. Så här skulle det kunna bli.\n\n> ”Ta fönsterplatsen du”, sa Edda. ”Det gör inget.”\n>\n> Mannen tackade och satte sig. Han tog fram en tidning och vecklade ut den över hela rutan.\n>\n> Edda tittade på tidningens baksida. Det var elva minuter kvar till bron. Hon läste en annons om trädgårdsstolar. Hon läste den en gång till.\n>\n> ”Ska du av snart?” frågade hon.\n>\n> ”Slutstationen.”\n>\n> ”Vad trevligt”, sa Edda och tog upp kameran ur väskan och lade tillbaka den.\n\n**Vad vill hon?** Se något från bron och ta en bild av det. Hon säger det aldrig.\n\n**Vad är i vägen?** Hennes goda uppförande. Hon erbjöd platsen själv, så det är det fina med henne som kostar.\n\n**Vad gör vi som läser?** Vi vill rycka tidningen ur händerna på honom. Så känns det att bry sig om en karaktär, och det tog mindre än hundra ord.\n\nVi vet inte vad som finns vid bron. Vill du veta det har du kapitel ett."
  }
 ],
 "example": {
  "title": "Anne på Grönkulla",
  "author": "L. M. Montgomery",
  "text": "Anne slutar aldrig prata, och det är en del av hantverket. I varje glatt litet tal ligger en liten sorglig uppgift, som en väska som inte är tung eller en natt i ett träd. Läs åkturen från stationen till gården i kapitel två och leta efter dem. Lägg sedan märke till vad Matthew inte säger, och hur mycket du vet om honom när de är framme.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Någon som inte kan säga det",
  "text": "Välj en person och ge henne något litet att vilja ha de närmaste tio minuterna: en plats, ett svar, den sista kakbiten. Bestäm sedan varför hon inte bara kan be om det.\n\nSkriv 100 till 150 ord. Ta med en person till, som vill något annat. Nämn inte en enda känsla.\n\nNär du är klar ber du någon läsa och berätta vad din karaktär ville. Vet de det har du lyckats. Annars lägger du till en sak som karaktären gör med händerna.\n\nDu kan börja den som en ny berättelse på {{productName}} och ha den kvar som utkast. Märker du att du vill veta vad som händer sedan har du redan din karaktär.",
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
  "title": "Skapa en karaktär som läsaren bryr sig om, steg för steg",
  "description": "Så skapar du en karaktär: vad den vill, vad den behöver och vad den är rädd för. Se en platt karaktär bli en scen och skriv sedan din egen.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Skap en karakter leseren bryr seg om
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'nb', $json${
 "title": "Skap en karakter leseren bryr seg om",
 "summary": "Gi noen et ønske, en frykt og en god egenskap som skaper trøbbel.",
 "subtitle": "Plukk Anne fra Bjørkely fra hverandre, og bygg så én karakter fra en flat liste til en scene, med noe hun vil, noe hun trenger, og en hemmelighet.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Skal leseren bry seg om en karakter, må hun ville noe, være redd for noe og ha en grunn til at hun ikke bare kan be om hjelp. Hårfarge og yndlingsmat kan komme senere. Leseren begynner å bry seg når noen vil noe, og vi ser hva det kan koste.\n\nKarakteren trenger ikke å være snill. Vi følger løgnere, feiginger og håpløse skrytepaver gjennom hele bøker, så lenge vi forstår hvorfor de gjør som de gjør.\n\nNedenfor går én karakter fra en kjedelig liste til en scene. Lån de delene som hjelper din. Folk på papiret blir ikke til i samme rekkefølge hver gang, akkurat som folk ellers.",
 "steps": [
  {
   "heading": "Plukk en berømt karakter fra hverandre: Anne Shirley",
   "body": "I [*Anne fra Bjørkely*](/s/anne-of-green-gables-agiggc) av L. M. Montgomery kjører en sjenert bonde som heter Matthew, til stasjonen for å hente en foreldreløs gutt, som skal hjelpe til på gården. Der venter det i stedet en jente på elleve år. Hun vet ikke at det har skjedd en feil. Se på hva hun sier de første minuttene.\n\n- **«Jeg begynte å bli redd for at du ikke kom og hentet meg.»** Hun forteller en fremmed hva hun er redd for, nesten med en gang.\n- **«Da ville jeg ha gått bortover sporet til det store villkirsebærtreet i svingen og klatret opp og blitt der hele natten.»** Hun hadde en plan for å bli glemt. Det er en nydelig plan og en trist en, for et barn lager den bare hvis hun regner med å få bruk for den.\n- **«Jeg har alt jeg eier i den, men den er ikke tung.»** Hun snakker om veska si. Hun høres blid ut, og det triste får vi finne ut selv.\n- **«Jeg har aldri hørt til hos noen, ikke på ordentlig.»** Der er det, det hun vil ha.\n\nIngen har fortalt oss at Anne er modig, ensom eller full av fantasi. Vi fant det ut, og det vi finner ut selv, holder vi fast på.\n\nSe så på Matthew. Han vet at de hadde bedt om en gutt, og han klarer ikke å si det. Nå vil vi også noe. Vi vil at han skal la være å fortelle det."
  },
  {
   "heading": "Begynn med hva de vil",
   "body": "Slik lager mange av oss en første karakter.\n\n> Milo er 16. Han er høy og har brune øyne. Han er snill, litt sjenert og elsker musikk. Han kjører ut brød på sykkel før skolen.\n\nDu kunne ha gått forbi ham på gata og glemt ham. Hvert ord kan være sant, og ingen av dem får ham til å gjøre noe. Så gi ham et ønske, og gjør det til noe du kunne ha filmet.\n\n- *Milo vil bli lykkelig.* Det vises ikke, så vi merker ikke når han blir det.\n- *Milo vil bli musiker.* Bedre, men ingenting må skje i dag.\n- *Milo vil kjøpe tilbake gitaren i vinduet på bruktbutikken før fredag.* Nå har han et sted å gå, en pris å betale og en klokke som tikker.\n\nNår du har et ønske, spør du hvorfor det må være nå, og hvorfor det må være ham. Svarene har gjerne fortellingen med seg. Hvorfor fredag? Fordi broren hans kommer hjem på fredag. Hvorfor Milo? Fordi det er brorens gitar, og det var Milo som solgte den.\n\nEt stille ønske fungerer like godt. Noen kan bruke en hel fortelling på å komme seg gjennom én middag uten å få et bestemt spørsmål."
  },
  {
   "heading": "Ønske og behov er ikke det samme",
   "body": "Det en karakter vil, er det hun ville ha fortalt deg. Det hun trenger, er det hun helst vil slippe å høre. Mange fortellinger bor i rommet mellom de to.\n\n- **Milo vil** ha gitaren tilbake i kassen før broren åpner døra.\n- **Milo trenger** å fortelle broren hva han gjorde.\n- **Han er redd** for at broren aldri mer skal stole på ham.\n\nLegg merke til hva frykten gjør. Den forklarer hvorfor han løper rundt i byen en hel uke når det hadde holdt med én ærlig setning. Vet du hva noen er redd for, vet du hvilken dør hun kommer til å gå forbi, igjen og igjen.\n\nSlutten ligger der også. Milo kan få tak i gitaren og aldri si et ord, eller miste den og fortelle sannheten, eller gjøre begge deler. Det er ulike fortellinger, og du kan velge.\n\nSkriver du på {{productName}}, har hver karakter en side i Story Atlas, den private planen som følger med hver fortelling. Åpne gruppen «Det indre», så står «Hva karakteren vil», «Hva karakteren trenger» og «Frykt eller sår» under hverandre. Fyll ut de to første og sammenlign dem. Sier de det samme, får karakteren kanskje det hun vil for lett, og det er greit å vite før kapittel ti. Tre linjer i en notatbok gjør samme nytten.\n\nNoen karakterer finner aldri ut hva de trenger. Det kan bli den tristeste versjonen, eller den morsomste."
  },
  {
   "heading": "Svakheter: en god egenskap som skaper trøbbel",
   "body": "Du har kanskje hørt at en karakter trenger en svakhet. Det er et godt råd, men ofte får vi da en hyggelig person med en dårlig vane klistret på, som «klønete». Prøv fra den andre enden. Ta det beste ved henne og spør når det går galt.\n\nMilo klarer ikke å si nei. Se hvordan det først hjelper ham og så koster.\n\n- En gammel kunde ber ham bære handleposene hennes opp fire etasjer. Han gjør det, og hun forteller hele gata for en fin gutt han er.\n- Bakeren ber ham ta en runde til. Han gjør det og tjener litt mer til gitaren.\n- En venn vil låne penger, bare til neste uke. Det er gitarpengene, og det er onsdag.\n\nDet er samme egenskap hver gang. Vi likte den hos ham, så vi kan ikke bli ordentlig sinte når den ødelegger alt. Vi har bare lyst til å rope til boka.\n\nDette kan du gjøre med nesten hva som helst. En lojal venn lyver for feil person. En forsiktig en sjekker kartet mens siste buss går. Fantasien til Anne gjør henne til godt selskap, og den får henne også til å drømme så mye at ting brenner seg i ovnen.\n\nDet virker på vanskelige folk også. Ta det verste ved dem og finn den dagen det redder noen."
  },
  {
   "heading": "Fra flat til levende: ett avsnitt, skrevet om",
   "body": "Sett ham nå i en scene. Denne versjonen forteller alt.\n\n> Milo stoppet utenfor butikken. Han hadde dårlig samvittighet fordi han hadde solgt brorens gitar. Han var en snill gutt, men han var redd for hva broren ville si. Han gikk inn og spurte eieren hva den kostet.\n\nVi har fått fakta og ingen grunn til å lene oss fram. Så ta bort det han føler, og la ham gjøre noe som en person med den følelsen ville ha gjort.\n\n> Milo satte sykkelen der eieren ikke kunne se navnet på bakeriet.\n>\n> Gitaren sto fortsatt i vinduet. Noen hadde pusset den. Klistremerket broren hadde satt på baksiden, det med hvalen, var borte.\n>\n> «Hva koster den der?» spurte han, som om det var flere.\n>\n> «Det burde du vite», sa eieren. «Du var her da jeg kjøpte den.»\n\nHan gjemmer sykkelen. Han ser etter klistremerket. Han later som om han er en fremmed. Vi skjønner at han skammer seg, og ingen brukte ordet.\n\nDetaljene er også valgt. Brune øyne passer til hvem som helst. Klistremerket med hvalen kan bare høre til denne gitaren og disse to brødrene. Når du beskriver noen, se etter det som ikke ville ha passet på noen andre i fortellingen.\n\nEt enkelt «han skammet seg» er noen ganger helt riktig, for eksempel når du må forbi en hel uke på én linje. Du bestemmer hvilke øyeblikk som fortjener den langsomme versjonen."
  },
  {
   "heading": "La dem si én ting og gjøre en annen",
   "body": "Folk motsier seg selv, og det er slik vi kjenner dem igjen. Noen sier «det går fint» og vasker den samme koppen to ganger. Noen sier at det er det samme hvem som kommer på festen, og ser opp hver gang døra går.\n\nGi karakteren din et slikt sprik.\n\n- **Hva han sier:** «Det er bare en gitar.»\n- **Hva han gjør:** Han tar omveien til skolen, forbi vinduet, hver morgen.\n\nLeseren ser begge deler og tror på det andre. Du trengte ikke å forklare noe.\n\nEn overraskelse virker på samme måte, hvis den har en rot. Når Anne kommer, spør Matthews søster Marilla hva slags nytte de skulle ha av en jente på gården. Matthew, som nesten aldri sier noe, svarer: «Kanskje hun kan ha litt nytte av oss.» Ingen så det komme, og det er helt ham. Han har vært stille så lenge at vi ikke merket hvor mye han tenkte.\n\nSå når karakteren din gjør noe uventet, ser du bakover og sjekker om det finnes et lite tegn tidligere. Gjør det ikke det, kan du gå tilbake og legge inn ett. Leseren tror at du hadde planlagt det fra starten."
  },
  {
   "heading": "Slik blir en karakter original",
   "body": "Originale karakterer kommer sjelden av rart hår, et uvanlig navn eller en tragisk fortid. De kommer av det andre eller tredje svaret i stedet for det første. Ta en type alle kjenner, og spør hva vi venter oss. Endre så én av de tingene, og finn ut hvorfor det er slik.\n\n- **Den strenge læreren.** Vi tror hun hater bråk. Egentlig lar hun døra til klasserommet stå åpen fordi hun ikke holder ut stillhet. Siden når?\n- **Klasseklovnen.** Vi tror han vil ha oppmerksomhet. Egentlig er han bare morsom når lillesøsteren er i rommet. Hva er det han dekker over?\n- **Den gamle mannen som aldri går ut.** Vi tror han er ensom. Egentlig har han flere gjester enn noen annen i gata, alltid etter at det er blitt mørkt. Hvem er de?\n\nSpørsmålet på slutten er viktigere enn vrien. En vri uten grunn er et kostyme. Med en grunn er det et menneske.\n\nFolk du kjenner, kan hjelpe. Ta måten onkelen din bretter avisen på, en venns vane med å svare før du er ferdig, og latteren til en på bussen. Bland tre mennesker til ett, endre det som ville ha pekt på dem, og du har en ny. Det er snillere enn å sette en virkelig person inn i fortellingen, og du kan la dem oppføre seg dårlig."
  },
  {
   "heading": "Gi de små karakterene en grunn også",
   "body": "Eieren av bruktbutikken er bare med i to sider av Milos fortelling. Hun kunne ha vært en vegg som sier prisen. Gi henne ett eget ønske, og scenen våkner.\n\n- **Hun vil selge gitaren i dag**, for husleia skal betales. Nå har Milo konkurranse.\n- **Hun vil vite hvorfor han solgte den.** Nå må han lyve, og det er han dårlig til.\n- **Hun vil ha noen å snakke med.** Nå kommer han seg ikke av gårde, og bakeren venter.\n\nVelg ett. Du trenger ikke å forklare det, og leseren får kanskje aldri høre om husleia. Du vet det, og derfor snakker hun som en som har annet å gjøre.\n\nDette hjelper mest med dem som står i veien for hovedpersonen. Fra der hun står, er det en gutt som solgte henne en gitar, hun betalte for den, og nå vil han ha den tilbake. Hun har rett. To mennesker som begge har rett, gir en bedre scene enn en helt og en som er ufin.\n\nEn kelner som kommer med suppa, kan bare komme med suppa. Spar dette til dem som forandrer noe."
  },
  {
   "heading": "Hvor mye må du vite om karakteren før du skriver?",
   "body": "Mindre enn de fleste spørreskjemaer vil ha. Du kan svare på hundre spørsmål om noens yndlingsfarge og kjæledyr i barndommen og fortsatt ikke vite hva hun ville ha gjort med en lommebok hun fant på gata.\n\nLiker du å planlegge, er dette nok til å begynne:\n\n- Hva vil hun denne uka?\n- Hva er hun redd for?\n- Hva er hun god til, og når går det galt?\n- Hva skjuler hun, og for hvem?\n\nLiker du ikke å planlegge, skriver du en side der karakteren din vil ha noe lite, og noen sier nei. Den siden forteller deg mer enn et skjema. Skriv ned etterpå hva du fant ut, for i kapittel seks husker du ikke om broren er eldre eller yngre. Guiden om å [holde en karakter konsekvent](/guides/characters/keeping-a-character-consistent) viser én måte å gjøre det på.\n\nUansett kommer karakteren til å få deg på andre tanker en eller annen gang. Du planlegger at Milo skal tilstå, og så åpner han munnen og kommer med en løgn til. Følg ham en side og se. Planen var en gjetning om en du ikke hadde møtt ennå."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om en karakter som vil ha noe lite og ikke kan si det. Skriv din først hvis du kan. Slik kunne det ha blitt.\n\n> «Ta vindusplassen, du», sa Edda. «Det gjør ingenting.»\n>\n> Mannen takket og satte seg. Han tok fram en avis og brettet den ut over hele ruta.\n>\n> Edda så på baksiden av avisen. Det var elleve minutter til brua. Hun leste en annonse for hagestoler. Hun leste den en gang til.\n>\n> «Skal du av snart?» spurte hun.\n>\n> «Endestasjonen.»\n>\n> «Så fint», sa Edda, tok kameraet opp av veska og la det tilbake.\n\n**Hva vil hun?** Se noe fra brua og ta et bilde av det. Det sier hun aldri.\n\n**Hva står i veien?** Den gode oppførselen hennes. Hun tilbød plassen selv, så det er det fine ved henne som koster.\n\n**Hva gjør vi som leser?** Vi har lyst til å rive avisen ut av hendene på ham. Slik kjennes det å bry seg om en karakter, og det tok under hundre ord.\n\nVi vet ikke hva som er ved brua. Vil du vite det, har du kapittel én."
  }
 ],
 "example": {
  "title": "Anne fra Bjørkely",
  "author": "L. M. Montgomery",
  "text": "Anne slutter aldri å snakke, og det er en del av håndverket. I hver blide lille tale ligger det én liten trist opplysning, som en veske som ikke er tung, eller en natt i et tre. Les kjøreturen fra stasjonen til gården i kapittel to og se etter dem. Legg så merke til hva Matthew ikke sier, og hvor mye du vet om ham når de er framme.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "En som ikke kan si det",
  "text": "Velg en person og gi henne noe lite å ønske seg de neste ti minuttene: en plass, et svar, det siste kakestykket. Bestem så hvorfor hun ikke bare kan be om det.\n\nSkriv 100 til 150 ord. Ta med én person til, som vil noe annet. Ikke nevn en eneste følelse.\n\nNår du er ferdig, ber du noen lese og fortelle hva karakteren din ville. Vet de det, har du klart det. Hvis ikke legger du til én ting karakteren gjør med hendene.\n\nDu kan begynne den som en ny fortelling på {{productName}} og la den ligge som utkast. Merker du at du vil vite hva som skjer videre, har du allerede karakteren din.",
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
  "title": "Skap en karakter leseren bryr seg om, steg for steg",
  "description": "Slik skaper du en karakter: hva den vil, hva den trenger, og hva den er redd for. Se en flat karakter bli til en scene, og skriv så din egen.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Skab en karakter, læseren holder af
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'da', $json${
 "title": "Skab en karakter, læseren holder af",
 "summary": "Giv nogen et ønske, en frygt og en god egenskab, der skaber problemer.",
 "subtitle": "Pil Anne fra Grønnebakken fra hinanden, og byg så én karakter fra en flad liste til en scene, med noget hun vil, noget hun har brug for, og en hemmelighed.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Skal læseren holde af en karakter, skal hun ville noget, være bange for noget og have en grund til, at hun ikke bare kan bede om hjælp. Hårfarve og livret kan komme senere. Læseren begynder at holde af nogen, når hun vil noget, og vi kan se, hvad det kan koste.\n\nKarakteren behøver ikke at være sød. Vi følger løgnere, krystere og håbløse pralhalse gennem hele bøger, så længe vi forstår, hvorfor de gør, som de gør.\n\nHerunder går én karakter fra en kedelig liste til en scene. Lån de dele, der hjælper din. Folk på papiret bliver ikke til i samme rækkefølge hver gang, præcis som alle andre.",
 "steps": [
  {
   "heading": "Pil en berømt karakter fra hinanden: Anne Shirley",
   "body": "I [*Anne fra Grønnebakken*](/s/anne-of-green-gables-agiggc) af L. M. Montgomery kører en genert landmand, der hedder Matthew, til stationen for at hente en forældreløs dreng, som skal hjælpe til på gården. I stedet venter der en pige på elleve år. Hun ved ikke, at der er sket en fejl. Se, hvad hun siger i de første minutter.\n\n- **»Jeg var begyndt at blive bange for, at De ikke kom og hentede mig.«** Hun fortæller en fremmed, hvad hun er bange for, næsten med det samme.\n- **»Så ville jeg være gået hen ad sporet til det store vilde kirsebærtræ i svinget og være klatret op og blevet der hele natten.«** Hun havde en plan for at blive glemt. Det er en dejlig plan og en trist en, for et barn lægger den kun, hvis hun regner med at få brug for den.\n- **»Jeg har alt, hvad jeg ejer, i den, men den er ikke tung.«** Hun taler om sin taske. Hun lyder glad, og det triste må vi selv regne ud.\n- **»Jeg har aldrig hørt til hos nogen, ikke rigtigt.«** Der er det, det hun vil have.\n\nIngen har fortalt os, at Anne er modig, ensom eller fuld af fantasi. Vi regnede det ud, og det, man selv regner ud, holder man fast i.\n\nSe så på Matthew. Han ved, at de havde bedt om en dreng, og han kan ikke få sig selv til at sige det. Nu vil vi også noget. Vi vil have ham til at lade være med at fortælle det."
  },
  {
   "heading": "Begynd med det, de vil",
   "body": "Sådan laver mange af os en første karakter.\n\n> Milo er 16. Han er høj og har brune øjne. Han er sød, lidt genert og elsker musik. Han kører ud med brød på cykel før skole.\n\nDu kunne gå forbi ham på gaden og glemme ham. Hvert ord kan være sandt, og ingen af dem får ham til at gøre noget. Så giv ham et ønske, og gør det til noget, man kunne filme.\n\n- *Milo vil være lykkelig.* Det kan man ikke se, så vi opdager ikke, når han bliver det.\n- *Milo vil være musiker.* Bedre, men der behøver ikke at ske noget i dag.\n- *Milo vil købe guitaren i genbrugsbutikkens vindue tilbage før fredag.* Nu har han et sted at gå hen, en pris at betale og et ur, der tikker.\n\nNår du har et ønske, så spørg, hvorfor det skal være nu, og hvorfor det skal være ham. Svarene plejer at have fortællingen med. Hvorfor fredag? Fordi hans bror kommer hjem på fredag. Hvorfor Milo? Fordi det er broderens guitar, og det var Milo, der solgte den.\n\nEt stille ønske virker lige så godt. Nogen kan bruge en hel fortælling på at komme igennem én middag uden at få et bestemt spørgsmål."
  },
  {
   "heading": "Ønske og behov er ikke det samme",
   "body": "Det, en karakter vil, er det, hun ville fortælle dig. Det, hun har brug for, er det, hun helst er fri for at høre. Mange fortællinger bor i rummet mellem de to.\n\n- **Milo vil** have guitaren tilbage i kassen, før hans bror åbner døren.\n- **Milo har brug for** at fortælle sin bror, hvad han gjorde.\n- **Han er bange for**, at hans bror aldrig mere vil stole på ham.\n\nLæg mærke til, hvad frygten gør. Den forklarer, hvorfor han løber rundt i byen en hel uge, når én ærlig sætning var nok. Ved du, hvad nogen er bange for, ved du, hvilken dør hun bliver ved med at gå forbi.\n\nSlutningen ligger der også. Milo kan få fat i guitaren og aldrig sige et ord, eller miste den og fortælle sandheden, eller begge dele. Det er forskellige fortællinger, og du vælger.\n\nSkriver du på {{productName}}, har hver karakter en side i Story Atlas, den private plan, der følger med hver fortælling. Åbn gruppen »Indeni«, så står »Det, karakteren vil have«, »Det, karakteren har brug for« og »Frygt eller sår« under hinanden. Udfyld de to første, og sammenlign dem. Siger de det samme, får karakteren måske det, hun vil, for let, og det er rart at vide før kapitel ti. Tre linjer i en notesbog kan det samme.\n\nNogle karakterer finder aldrig ud af, hvad de har brug for. Det kan blive den tristeste version eller den sjoveste."
  },
  {
   "heading": "Svagheder: en god egenskab, der skaber problemer",
   "body": "Du har måske hørt, at en karakter skal have en svaghed. Det er et godt råd, men tit får vi så en flink person med en dårlig vane klistret på, for eksempel »kluntet«. Prøv fra den anden ende. Tag det bedste ved hende, og spørg, hvornår det går galt.\n\nMilo kan ikke sige nej. Se, hvordan det først hjælper ham og så koster.\n\n- En gammel kunde beder ham bære hendes indkøb op på fjerde sal. Han gør det, og hun fortæller hele gaden, hvor flink en dreng han er.\n- Bageren beder ham tage en tur mere. Han gør det og tjener lidt mere til guitaren.\n- En ven vil låne nogle penge, kun til næste uge. Det er guitarpengene, og det er onsdag.\n\nDet er den samme egenskab hver gang. Vi kunne lide den hos ham, så vi kan ikke rigtig blive vrede, når den ødelægger det hele. Vi har bare lyst til at råbe ad bogen.\n\nDet kan man gøre med næsten hvad som helst. En loyal ven lyver for den forkerte. En forsigtig tjekker kortet, mens den sidste bus kører. Annes fantasi gør hende til godt selskab, og den får hende også til at drømme så meget, at ting brænder på i ovnen.\n\nDet virker også på besværlige mennesker. Tag det værste ved dem, og find den dag, det redder nogen."
  },
  {
   "heading": "Fra flad til levende: ét afsnit, skrevet om",
   "body": "Sæt ham nu ind i en scene. Den her version fortæller os det hele.\n\n> Milo standsede uden for butikken. Han havde dårlig samvittighed, fordi han havde solgt sin brors guitar. Han var en sød dreng, men han var bange for, hvad hans bror ville sige. Han gik ind og spurgte ejeren, hvad den kostede.\n\nVi har fået fakta og ingen grund til at læne os frem. Så tag det væk, han føler, og lad ham gøre noget, som en person med den følelse ville gøre.\n\n> Milo stillede cyklen dér, hvor ejeren ikke kunne se bageriets navn på den.\n>\n> Guitaren stod stadig i vinduet. Nogen havde pudset den. Klistermærket, som hans bror havde sat på bagsiden, det med hvalen, var væk.\n>\n> »Hvad koster den der?« spurgte han, som om der var flere.\n>\n> »Det burde du vide,« sagde ejeren. »Du var her, da jeg købte den.«\n\nHan gemmer cyklen. Han kigger efter klistermærket. Han lader, som om han er en fremmed. Vi kan mærke, at han skammer sig, og ingen brugte ordet.\n\nDetaljerne er også valgt. Brune øjne passer til hvem som helst. Klistermærket med hvalen kan kun høre til den her guitar og de her to brødre. Når du beskriver nogen, så find det, der ikke ville passe til andre i fortællingen.\n\nEt enkelt »han skammede sig« er nogle gange helt rigtigt, for eksempel når du skal forbi en hel uge på én linje. Du bestemmer, hvilke øjeblikke der fortjener den langsomme version."
  },
  {
   "heading": "Lad dem sige ét og gøre noget andet",
   "body": "Mennesker modsiger sig selv, og det er sådan, vi kender dem igen. En siger »jeg har det fint« og vasker den samme kop op to gange. En siger, at det er lige meget, hvem der kommer til festen, og kigger op, hver gang døren går.\n\nGiv din karakter sådan en sprække.\n\n- **Det, han siger:** »Det er bare en guitar.«\n- **Det, han gør:** Han tager omvejen til skole, forbi vinduet, hver morgen.\n\nLæseren ser begge dele og tror på det sidste. Du behøvede ikke at forklare noget.\n\nEn overraskelse virker på samme måde, hvis den har en rod. Da Anne kommer, spørger Matthews søster Marilla, hvad gavn de skulle have af en pige på gården. Matthew, der næsten aldrig siger noget, svarer: »Måske kunne hun få lidt gavn af os.« Ingen så det komme, og det er helt ham. Han har været stille så længe, at vi ikke havde lagt mærke til, hvor meget han tænkte.\n\nSå når din karakter gør noget uventet, så kig tilbage, og se, om der er et lille tegn på det tidligere. Er der ikke det, kan du gå tilbage og sætte et ind. Læseren tror, du havde planlagt det fra begyndelsen."
  },
  {
   "heading": "Sådan bliver en karakter original",
   "body": "Originale karakterer kommer sjældent af mærkeligt hår, et sjældent navn eller en tragisk fortid. De kommer af det andet eller tredje svar i stedet for det første. Tag en type, alle kender, og spørg, hvad vi venter os. Lav så én af de ting om, og find ud af, hvorfor det er sådan.\n\n- **Den strenge lærer.** Vi tror, hun hader larm. I virkeligheden lader hun døren til klassen stå åben, fordi hun ikke kan holde stilhed ud. Siden hvornår?\n- **Klassens klovn.** Vi tror, han vil have opmærksomhed. I virkeligheden er han kun sjov, når hans lillesøster er i rummet. Hvad dækker han over?\n- **Den gamle mand, der aldrig går ud.** Vi tror, han er ensom. I virkeligheden får han flere gæster end nogen anden på gaden, altid efter mørkets frembrud. Hvem er de?\n\nSpørgsmålet til sidst betyder mere end twistet. Et twist uden grund er en udklædning. Med en grund er det et menneske.\n\nFolk, du kender, kan hjælpe. Tag din onkels måde at folde en avis på, en vens vane med at svare, før du er færdig, og en latter fra bussen. Bland tre mennesker til ét, lav det om, der ville pege på dem, og du har en ny. Det er venligere end at sætte en virkelig person ind i din fortælling, og du kan frit lade dem opføre sig dårligt."
  },
  {
   "heading": "Giv også de små karakterer en grund",
   "body": "Ejeren af genbrugsbutikken er kun med på to sider af Milos fortælling. Hun kunne være en væg, der siger prisen. Giv hende ét ønske, der er hendes eget, og scenen vågner.\n\n- **Hun vil sælge guitaren i dag**, for huslejen skal betales. Nu har Milo konkurrence.\n- **Hun vil vide, hvorfor han solgte den.** Nu er han nødt til at lyve, og det er han dårlig til.\n- **Hun vil have nogen at snakke med.** Nu kan han ikke slippe væk, og bageren venter.\n\nVælg ét. Du behøver ikke at forklare det, og læseren hører måske aldrig om huslejen. Du ved det, og derfor taler hun som en, der har andet at lave.\n\nDet hjælper mest med dem, der står i vejen for hovedpersonen. Fra hendes plads har en dreng solgt hende en guitar, hun har betalt for den, og nu vil han have den tilbage. Hun har ret. To mennesker, der begge har ret, giver en bedre scene end en helt og en, der er ubehagelig.\n\nEn tjener, der kommer med suppen, må godt bare komme med suppen. Gem det her til dem, der ændrer noget."
  },
  {
   "heading": "Hvor meget skal du vide om karakteren, før du skriver?",
   "body": "Mindre, end de fleste spørgeskemaer vil have. Man kan svare på hundrede spørgsmål om nogens yndlingsfarve og kæledyr i barndommen og stadig ikke vide, hvad hun ville gøre med en pung, hun fandt på gaden.\n\nKan du lide at planlægge, er det her nok til at begynde:\n\n- Hvad vil hun i denne uge?\n- Hvad er hun bange for?\n- Hvad er hun god til, og hvornår går det galt?\n- Hvad skjuler hun, og for hvem?\n\nKan du ikke lide at planlægge, så skriv en side, hvor din karakter vil have noget småt, og nogen siger nej. Den side fortæller dig mere end et skema. Skriv bagefter ned, hvad du fandt ud af, for i kapitel seks kan du ikke huske, om hans bror er ældre eller yngre. Guiden om at [holde en karakter konsekvent](/guides/characters/keeping-a-character-consistent) viser én måde.\n\nUanset hvad får din karakter dig på andre tanker på et tidspunkt. Du planlægger, at Milo skal tilstå, og så åbner han munden og lyver en gang til. Følg ham en side, og se. Planen var et gæt om en, du ikke havde mødt endnu."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om en karakter, der vil have noget småt og ikke kan sige det. Skriv din først, hvis du kan. Sådan kunne det blive.\n\n> »Tag du bare vinduespladsen,« sagde Edda. »Det gør ikke noget.«\n>\n> Manden takkede og satte sig. Han fandt en avis frem og foldede den ud hen over hele ruden.\n>\n> Edda så på bagsiden af avisen. Der var elleve minutter til broen. Hun læste en annonce for havestole. Hun læste den en gang til.\n>\n> »Skal De snart af?« spurgte hun.\n>\n> »Endestationen.«\n>\n> »Hvor dejligt,« sagde Edda, tog kameraet op af tasken og lagde det tilbage.\n\n**Hvad vil hun?** Se noget fra broen og tage et billede af det. Det siger hun aldrig.\n\n**Hvad står i vejen?** Hendes gode manerer. Hun tilbød selv pladsen, så det er det gode ved hende, der koster.\n\n**Hvad gør vi, der læser?** Vi har lyst til at rive avisen ud af hænderne på ham. Sådan føles det at holde af en karakter, og det tog under hundrede ord.\n\nVi ved ikke, hvad der er ved broen. Vil du vide det, har du kapitel et."
  }
 ],
 "example": {
  "title": "Anne fra Grønnebakken",
  "author": "L. M. Montgomery",
  "text": "Anne holder aldrig op med at snakke, og det er en del af håndværket. I hver glad lille tale ligger der én lille trist oplysning, som en taske, der ikke er tung, eller en nat i et træ. Læs køreturen fra stationen til gården i kapitel to, og led efter dem. Læg så mærke til, hvad Matthew ikke siger, og hvor meget du ved om ham, når de er fremme.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "En, der ikke kan sige det",
  "text": "Vælg en person, og giv hende noget småt at ønske sig de næste ti minutter: en plads, et svar, det sidste stykke kage. Bestem så, hvorfor hun ikke bare kan bede om det.\n\nSkriv 100 til 150 ord. Tag én person mere med, som vil noget andet. Nævn ikke en eneste følelse.\n\nNår du er færdig, beder du nogen læse det og fortælle, hvad din karakter ville. Ved de det, er det lykkedes. Ved de det ikke, tilføjer du én ting, som karakteren gør med hænderne.\n\nDu kan begynde den som en ny fortælling på {{productName}} og lade den ligge som kladde. Opdager du, at du vil vide, hvad der så sker, har du allerede din karakter.",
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
  "title": "Skab en karakter, læseren holder af, trin for trin",
  "description": "Sådan skaber du en karakter: hvad den vil, har brug for og er bange for. Se en flad karakter blive til en scene, og skriv så din egen.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Eine Figur erfinden, an der man hängt
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'de', $json${
 "title": "Eine Figur erfinden, an der man hängt",
 "summary": "Gib jemandem einen Wunsch, eine Angst und eine gute Eigenschaft, die ihn in Schwierigkeiten bringt.",
 "subtitle": "Nimm Anne auf Green Gables auseinander und bau dann eine Figur von der flachen Liste bis zur Szene, mit einem Wunsch, einem Bedürfnis und einem Geheimnis.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Damit uns eine Figur etwas bedeutet, braucht sie etwas, das sie will, etwas, wovor sie Angst hat, und einen Grund, warum sie nicht einfach um Hilfe bitten kann. Haarfarbe und Lieblingsessen haben Zeit. Uns wird jemand wichtig, sobald er etwas will und wir sehen, was es ihn kosten kann.\n\nNett sein muss die Figur nicht. Wir folgen Lügnern, Feiglingen und furchtbaren Angebern durch ganze Bücher, solange wir verstehen, warum sie tun, was sie tun.\n\nHier wird aus einer langweiligen Liste Schritt für Schritt eine Szene. Leih dir, was deiner Figur hilft. Menschen auf dem Papier entstehen nicht jedes Mal in derselben Reihenfolge, genau wie alle anderen.",
 "steps": [
  {
   "heading": "Nimm eine berühmte Figur auseinander: Anne Shirley",
   "body": "In [*Anne auf Green Gables*](/s/anne-of-green-gables-agiggc) von L. M. Montgomery fährt ein schüchterner Farmer namens Matthew zum Bahnhof, um einen Waisenjungen abzuholen, der auf der Farm helfen soll. Stattdessen wartet dort ein elfjähriges Mädchen. Es weiß nichts von dem Irrtum. Schau dir an, was Anne in den ersten Minuten sagt.\n\n- **„Ich hatte schon Angst, dass Sie mich nicht abholen kommen.“** Sie erzählt einem Fremden fast sofort, wovor sie Angst hat.\n- **„Dann wäre ich die Gleise entlanggegangen, bis zu dem großen wilden Kirschbaum an der Kurve, und wäre hinaufgeklettert und die ganze Nacht geblieben.“** Sie hatte einen Plan für den Fall, dass man sie vergisst. Es ist ein schöner Plan und ein trauriger, denn ein Kind macht ihn nur, wenn es damit rechnet, ihn zu brauchen.\n- **„Da ist alles drin, was ich auf der Welt besitze, aber schwer ist sie nicht.“** Sie spricht von ihrer Tasche. Sie klingt fröhlich, und das Traurige reimen wir uns selbst zusammen.\n- **„Ich habe nie zu jemandem gehört, nicht richtig.“** Da ist es, das, was sie will.\n\nNiemand hat uns gesagt, dass Anne mutig, einsam oder voller Fantasie ist. Wir sind selbst darauf gekommen, und daran hält man fest.\n\nDann schau auf Matthew. Er weiß, dass sie einen Jungen wollten, und er bringt es nicht über sich, das zu sagen. Jetzt wollen auch wir etwas. Wir wollen, dass er es ihr nicht sagt."
  },
  {
   "heading": "Fang mit dem an, was sie wollen",
   "body": "So sehen bei vielen von uns die ersten Figuren aus.\n\n> Milo ist 16. Er ist groß und hat braune Augen. Er ist nett, ein bisschen schüchtern und liebt Musik. Vor der Schule fährt er mit dem Rad Brot aus.\n\nMan könnte auf der Straße an ihm vorbeigehen und ihn vergessen. Jedes Wort mag stimmen, und keins bringt ihn dazu, etwas zu tun. Gib ihm also einen Wunsch, und zwar einen, den man filmen könnte.\n\n- *Milo will glücklich sein.* Das sieht man nicht, also merken wir nicht, wann er es ist.\n- *Milo will Musiker werden.* Besser, aber heute muss nichts passieren.\n- *Milo will die Gitarre aus dem Schaufenster des Secondhandladens vor Freitag zurückkaufen.* Jetzt hat er einen Ort und einen Preis, und die Zeit läuft.\n\nWenn du einen Wunsch hast, frag, warum es jetzt sein muss und warum gerade er. Die Antworten bringen meistens die Geschichte mit. Warum Freitag? Weil am Freitag sein Bruder nach Hause kommt. Warum Milo? Weil es die Gitarre seines Bruders ist, und Milo hat sie verkauft.\n\nEin stiller Wunsch geht genauso. Jemand kann eine ganze Geschichte lang versuchen, ein Abendessen zu überstehen, ohne eine bestimmte Frage gestellt zu bekommen."
  },
  {
   "heading": "Wollen und brauchen ist nicht dasselbe",
   "body": "Was eine Figur will, würde sie dir erzählen. Was sie braucht, will sie lieber nicht hören. Viele Geschichten spielen genau dazwischen.\n\n- **Milo will**, dass die Gitarre wieder in ihrem Koffer liegt, bevor sein Bruder die Tür aufmacht.\n- **Milo braucht** ein ehrliches Gespräch mit seinem Bruder.\n- **Er hat Angst**, dass sein Bruder ihm nie wieder etwas anvertraut.\n\nAchte darauf, was die Angst bewirkt. Sie erklärt, warum er eine Woche lang durch die Stadt rennt, wo ein ehrlicher Satz genügen würde. Wenn du weißt, wovor jemand Angst hat, weißt du, an welcher Tür er immer wieder vorbeigeht.\n\nAuch das Ende steckt schon darin. Milo kann die Gitarre bekommen und nie ein Wort sagen, oder sie verlieren und die Wahrheit sagen, oder beides. Das sind lauter verschiedene Geschichten, und du hast die Wahl.\n\nWenn du auf {{productName}} schreibst, hat jede Figur eine Seite im Story Atlas, dem privaten Plan, der zu jeder Geschichte gehört. Öffne die Gruppe „Innenleben“, dort stehen „Was die Figur will“, „Was die Figur braucht“ und „Angst oder Wunde“ untereinander. Füll die ersten beiden aus und vergleich sie. Steht da dasselbe, bekommt deine Figur vielleicht zu leicht, was sie will, und das weiß man besser vor Kapitel zehn. Drei Zeilen im Notizbuch tun es auch.\n\nManche Figuren finden nie heraus, was sie brauchen. Das kann die traurigste Fassung sein oder die lustigste."
  },
  {
   "heading": "Schwächen: eine gute Eigenschaft, die Ärger macht",
   "body": "Vielleicht hast du gehört, dass eine Figur eine Schwäche braucht. Der Rat ist gut, aber oft kommt dabei ein netter Mensch mit aufgeklebter schlechter Angewohnheit heraus, zum Beispiel „tollpatschig“. Geh es vom anderen Ende an. Nimm das Beste an ihr und frag, wann es schiefgeht.\n\nMilo kann nicht Nein sagen. Schau zu, wie ihm das erst hilft und dann etwas kostet.\n\n- Eine alte Kundin bittet ihn, ihre Einkäufe vier Stockwerke hochzutragen. Er macht es, und sie erzählt der ganzen Straße, was für ein guter Junge er ist.\n- Der Bäcker bittet ihn um eine zweite Runde. Er macht es und verdient etwas mehr für die Gitarre.\n- Ein Freund will sich Geld leihen, nur bis nächste Woche. Es ist das Gitarrengeld, und es ist Mittwoch.\n\nEs ist jedes Mal dieselbe Eigenschaft. Wir mochten sie an ihm, also können wir nicht richtig böse sein, wenn sie alles kaputt macht. Wir möchten nur ins Buch hineinrufen.\n\nDas geht mit fast allem. Eine treue Freundin lügt für den Falschen. Ein Vorsichtiger prüft die Karte, während der letzte Bus abfährt. Annes Fantasie macht sie zu einer guten Gesellschaft, und vor lauter Träumen brennt ihr auch das Essen im Ofen an.\n\nEs klappt auch bei schwierigen Menschen. Nimm das Schlimmste an ihnen und finde den Tag, an dem es jemanden rettet."
  },
  {
   "heading": "Von flach zu lebendig: ein Absatz, neu geschrieben",
   "body": "Stell ihn jetzt in eine Szene. Diese Fassung sagt uns alles.\n\n> Milo blieb vor dem Laden stehen. Er hatte ein schlechtes Gewissen, weil er die Gitarre seines Bruders verkauft hatte. Er war ein netter Junge, aber er hatte Angst davor, was sein Bruder sagen würde. Er ging hinein und fragte die Besitzerin, was die Gitarre kostete.\n\nWir haben die Fakten und keinen Grund, näher heranzurücken. Nimm also heraus, was er fühlt, und lass ihn etwas tun, was jemand mit diesem Gefühl tun würde.\n\n> Milo stellte sein Rad so ab, dass die Besitzerin den Namen der Bäckerei darauf nicht sehen konnte.\n>\n> Die Gitarre stand noch im Schaufenster. Jemand hatte sie geputzt. Der Aufkleber, den sein Bruder hinten draufgeklebt hatte, der mit dem Wal, war weg.\n>\n> „Was kostet die da?“, fragte er, als gäbe es mehrere.\n>\n> „Das müsstest du wissen“, sagte die Besitzerin. „Du warst dabei, als ich sie gekauft habe.“\n\nEr versteckt das Rad. Er sucht den Aufkleber. Er tut, als wäre er ein Fremder. Wir merken, dass er sich schämt, und niemand hat das Wort benutzt.\n\nAuch die Einzelheiten sind ausgesucht. Braune Augen passen zu jedem. Der Aufkleber mit dem Wal kann nur zu dieser Gitarre und zu diesen beiden Brüdern gehören. Wenn du jemanden beschreibst, such das, was zu niemand anderem in der Geschichte passen würde.\n\nEin schlichtes „er schämte sich“ ist manchmal genau richtig, etwa wenn du in einer Zeile über eine ganze Woche hinwegmusst. Du entscheidest, welche Augenblicke die langsame Fassung verdienen."
  },
  {
   "heading": "Lass sie das eine sagen und das andere tun",
   "body": "Menschen widersprechen sich, und genau daran erkennen wir sie. Jemand sagt „Mir geht’s gut“ und spült dieselbe Tasse zweimal. Jemand sagt, es sei ihm egal, wer zur Party kommt, und schaut jedes Mal auf, wenn die Tür aufgeht.\n\nGib deiner Figur so eine Lücke.\n\n- **Was er sagt:** „Ist doch nur eine Gitarre.“\n- **Was er tut:** Er nimmt jeden Morgen den Umweg zur Schule, am Schaufenster vorbei.\n\nBeim Lesen sieht man beides und glaubt dem Zweiten. Erklären musstest du nichts.\n\nEine Überraschung funktioniert genauso, wenn sie eine Wurzel hat. Als Anne ankommt, fragt Matthews Schwester Marilla, was ihnen ein Mädchen auf der Farm denn nützen sollte. Matthew, der fast nie etwas sagt, antwortet: „Vielleicht könnten wir ihr ein bisschen nützen.“ Damit hat niemand gerechnet, und es ist ganz und gar er. Er war so lange still, dass uns gar nicht aufgefallen ist, wie viel er nachdenkt.\n\nWenn deine Figur also etwas Unerwartetes tut, schau zurück, ob es vorher schon ein kleines Zeichen gibt. Wenn nicht, geh zurück und setz eins hinein. Alle werden glauben, du hättest es von Anfang an geplant."
  },
  {
   "heading": "So wird eine Figur unverwechselbar",
   "body": "Unverwechselbar wird eine Figur selten durch seltsame Haare, einen ausgefallenen Namen oder eine tragische Vergangenheit. Sie wird es durch die zweite oder dritte Antwort statt der ersten. Nimm einen Typ, den alle kennen, und frag, was wir erwarten. Dann ändere eins davon und finde heraus, warum es so ist.\n\n- **Die strenge Lehrerin.** Wir erwarten, dass sie Lärm hasst. In Wahrheit lässt sie die Klassentür offen, weil sie Stille nicht erträgt. Seit wann?\n- **Der Klassenclown.** Wir erwarten, dass er Aufmerksamkeit will. In Wahrheit ist er nur lustig, wenn seine kleine Schwester im Raum ist. Was überspielt er?\n- **Der alte Mann, der nie ausgeht.** Wir erwarten, dass er einsam ist. In Wahrheit bekommt er mehr Besuch als alle anderen in der Straße, immer nach Einbruch der Dunkelheit. Wer sind diese Leute?\n\nDie Frage am Ende zählt mehr als die Wendung. Eine Wendung ohne Grund ist ein Kostüm. Mit Grund ist sie ein Mensch.\n\nLeute, die du kennst, können helfen. Nimm die Art, wie dein Onkel die Zeitung faltet, die Angewohnheit einer Freundin, zu antworten, bevor man fertig ist, und ein Lachen aus dem Bus. Misch drei Menschen zu einem, ändere, was auf sie hinweisen würde, und du hast jemand Neuen. Das ist freundlicher, als einen echten Menschen in die Geschichte zu setzen, und er darf sich ruhig schlecht benehmen."
  },
  {
   "heading": "Gib auch den Nebenfiguren einen Grund",
   "body": "Die Ladenbesitzerin kommt in Milos Geschichte nur auf zwei Seiten vor. Sie könnte eine Wand sein, die den Preis nennt. Gib ihr einen einzigen eigenen Wunsch, und die Szene wacht auf.\n\n- **Sie will die Gitarre heute verkaufen**, weil die Miete fällig ist. Jetzt hat Milo Konkurrenz.\n- **Sie will wissen, warum er sie verkauft hat.** Jetzt muss er lügen, und darin ist er schlecht.\n- **Sie will jemanden zum Reden.** Jetzt kommt er nicht weg, und der Bäcker wartet.\n\nNimm eins davon. Erklären musst du es nicht, und von der Miete erfährt vielleicht nie jemand. Aber du weißt es, und deshalb redet sie wie ein Mensch, der noch etwas anderes vorhat.\n\nAm meisten hilft das bei denen, die deiner Hauptfigur im Weg stehen. Von ihrem Platz aus hat ein Junge ihr eine Gitarre verkauft, sie hat dafür bezahlt, und jetzt will er sie zurück. Sie hat recht. Zwei Menschen, die beide recht haben, geben eine bessere Szene als ein Held und jemand Unfreundliches.\n\nEin Kellner, der die Suppe bringt, darf einfach die Suppe bringen. Heb dir das hier für die auf, die etwas verändern."
  },
  {
   "heading": "Wie viel musst du über deine Figur wissen, bevor du schreibst?",
   "body": "Weniger, als die meisten Fragebögen wollen. Man kann hundert Fragen zu Lieblingsfarbe und Haustieren der Kindheit beantworten und trotzdem nicht wissen, was jemand mit einem gefundenen Portemonnaie machen würde.\n\nWenn du gern planst, reicht das für den Anfang:\n\n- Was will die Figur diese Woche?\n- Wovor hat sie Angst?\n- Was kann sie gut, und wann geht es schief?\n- Was verbirgt sie, und vor wem?\n\nWenn du nicht gern planst, schreib eine Seite, auf der deine Figur etwas Kleines will und jemand Nein sagt. Diese Seite verrät dir mehr als ein Formular. Schreib danach auf, was du erfahren hast, denn in Kapitel sechs weißt du nicht mehr, ob sein Bruder älter oder jünger ist. Wie das gehen kann, zeigt der Ratgeber dazu, [wie eine Figur sich treu bleibt](/guides/characters/keeping-a-character-consistent).\n\nSo oder so bringt dich deine Figur irgendwann auf andere Gedanken. Du planst, dass Milo gesteht, und er macht den Mund auf und lügt noch einmal. Geh eine Seite lang mit und schau. Der Plan war eine Vermutung über jemanden, den du noch gar nicht kanntest."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "In der Übung unten geht es um eine Figur, die etwas Kleines will und es nicht sagen kann. Schreib deine zuerst, wenn du kannst. So könnte es aussehen.\n\n> „Nehmen Sie ruhig den Fensterplatz“, sagte Edda. „Mir macht das nichts.“\n>\n> Der Mann bedankte sich und setzte sich. Er holte eine Zeitung heraus und schlug sie vor der ganzen Scheibe auf.\n>\n> Edda betrachtete die Rückseite der Zeitung. Noch elf Minuten bis zur Brücke. Sie las eine Anzeige für Gartenstühle. Sie las sie noch einmal.\n>\n> „Steigen Sie bald aus?“, fragte sie.\n>\n> „Endstation.“\n>\n> „Wie schön“, sagte Edda, nahm die Kamera aus der Tasche und steckte sie wieder ein.\n\n**Was will sie?** Von der Brücke aus etwas sehen und ein Foto davon machen. Sie sagt es nie.\n\n**Was steht im Weg?** Ihre guten Manieren. Sie hat den Platz selbst angeboten, also kostet sie gerade das Gute an ihr etwas.\n\n**Was tun wir beim Lesen?** Wir möchten ihm die Zeitung aus der Hand reißen. So fühlt es sich an, wenn einem eine Figur wichtig ist, und es hat keine hundert Wörter gebraucht.\n\nWas es an der Brücke gibt, wissen wir nicht. Wenn du es wissen willst, ist das Kapitel eins."
  }
 ],
 "example": {
  "title": "Anne auf Green Gables",
  "author": "L. M. Montgomery",
  "text": "Anne hört nie auf zu reden, und das gehört zum Handwerk. In jeder fröhlichen kleinen Rede steckt eine kleine traurige Tatsache, etwa eine Tasche, die nicht schwer ist, oder eine Nacht im Baum. Lies in Kapitel zwei die Fahrt vom Bahnhof zur Farm und such nach ihnen. Achte dann darauf, was Matthew nicht sagt und wie viel du über ihn weißt, wenn sie ankommen.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Jemand, der es nicht sagen kann",
  "text": "Such dir einen Menschen aus und gib ihm etwas Kleines, das er in den nächsten zehn Minuten will: einen Platz, eine Antwort, das letzte Stück Kuchen. Dann entscheide, warum er nicht einfach darum bitten kann.\n\nSchreib 100 bis 150 Wörter. Nimm eine zweite Person dazu, die etwas anderes will. Nenn kein einziges Gefühl.\n\nLass es danach jemanden lesen und dir sagen, was deine Figur wollte. Kommt die richtige Antwort, hast du es geschafft. Wenn nicht, füg eine Sache hinzu, die deine Figur mit den Händen tut.\n\nDu kannst es auf {{productName}} als neue Geschichte anfangen und als Entwurf liegen lassen. Wenn du merkst, dass du wissen willst, wie es weitergeht, hast du deine Figur schon.",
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
  "title": "Figuren entwickeln, an denen man hängt, Schritt für Schritt",
  "description": "Eine Figur entwickeln: was sie will, was sie braucht, wovor sie Angst hat. Sieh, wie aus einer flachen Figur eine Szene wird, und schreib deine eigene.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Créer un personnage auquel on s’attache
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'fr', $json${
 "title": "Créer un personnage auquel on s’attache",
 "summary": "Donne à quelqu’un une envie, une peur et une qualité qui lui attire des ennuis.",
 "subtitle": "Démonte Anne, celle des pignons verts, puis construis un personnage, d’une liste plate à une scène, avec une envie, un besoin et un secret.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Pour qu’on s’attache à un personnage, donne-lui quelque chose à vouloir, quelque chose à craindre et une raison de ne pas pouvoir demander de l’aide. La couleur des cheveux et le plat préféré peuvent attendre. On commence à s’attacher quand quelqu’un veut une chose et qu’on voit ce que ça peut lui coûter.\n\nLe personnage n’a pas besoin d’être gentil. On suit des menteurs, des lâches et de terribles frimeurs pendant des livres entiers, tant qu’on comprend pourquoi ils font ce qu’ils font.\n\nPlus bas, un personnage passe d’une liste ennuyeuse à une scène. Prends ce qui peut aider le tien. Les gens de papier, comme les autres, ne se construisent pas toujours dans le même ordre.",
 "steps": [
  {
   "heading": "Démonte un personnage célèbre : Anne Shirley",
   "body": "Dans [*Anne… la maison aux pignons verts*](/s/anne-of-green-gables-agiggc) de L. M. Montgomery, un fermier timide, Matthew, va chercher à la gare un orphelin qui doit aider à la ferme. À sa place attend une fille de onze ans. Elle ne sait pas qu’il y a eu une erreur. Regarde ce qu’elle dit dans les premières minutes.\n\n- **« Je commençais à avoir peur que vous ne veniez pas me chercher. »** Presque tout de suite, elle dit sa peur à un inconnu.\n- **« J’aurais suivi la voie jusqu’au grand cerisier sauvage du tournant, et j’y aurais grimpé pour passer la nuit. »** Elle avait un plan au cas où on l’oublierait. C’est un plan ravissant et triste, parce qu’un enfant ne le fait que s’il s’attend à en avoir besoin.\n- **« Il y a dedans tout ce que je possède au monde, mais il n’est pas lourd. »** Elle parle de son sac. Elle a l’air gaie, et la partie triste, on la devine tout seul.\n- **« Je n’ai jamais été à personne, pas vraiment. »** La voilà, la chose qu’elle veut.\n\nPersonne ne nous a dit qu’Anne était courageuse, seule ou pleine d’imagination. On l’a compris nous-mêmes, et ce qu’on comprend soi-même, on y tient.\n\nRegarde ensuite Matthew. Il sait que la ferme avait demandé un garçon, et il n’arrive pas à le dire. Maintenant, nous aussi, on veut quelque chose. On veut qu’il ne lui dise rien."
  },
  {
   "heading": "Commence par ce que veut le personnage",
   "body": "Voici comment beaucoup d’entre nous créent un premier personnage.\n\n> Milo a 16 ans. Il est grand, avec des yeux marron. Il est gentil, un peu timide et il adore la musique. Avant les cours, il livre du pain à vélo.\n\nTu pourrais le croiser dans la rue et l’oublier. Chaque mot est peut-être vrai, et aucun ne le fait agir. Donne-lui donc une envie, et choisis-en une qu’on pourrait filmer.\n\n- *Milo veut être heureux.* Ça ne se voit pas, donc on ne sait pas quand il y arrive.\n- *Milo veut être musicien.* C’est mieux, mais rien ne presse aujourd’hui.\n- *Milo veut racheter la guitare dans la vitrine de la boutique d’occasion avant vendredi.* Maintenant, il a un endroit où aller, un prix à payer et le temps qui presse.\n\nQuand tu as une envie, demande-toi pourquoi maintenant, et pourquoi lui. Les réponses amènent souvent l’histoire avec elles. Pourquoi vendredi ? Parce que son frère rentre vendredi. Pourquoi Milo ? Parce que c’est la guitare de son frère, et que c’est Milo qui l’a vendue.\n\nUne envie discrète marche aussi. Quelqu’un peut passer toute une histoire à essayer de tenir jusqu’au dessert sans qu’on lui pose une certaine question."
  },
  {
   "heading": "Vouloir et avoir besoin, ce n’est pas pareil",
   "body": "Ce qu’un personnage veut, il te le dirait. Ce dont il a besoin, il préfère ne pas l’entendre. Beaucoup d’histoires vivent entre les deux.\n\n- **Milo veut** que la guitare soit dans son étui avant que son frère ouvre la porte.\n- **Milo a besoin** de dire à son frère ce qu’il a fait.\n- **Il a peur** que son frère ne lui fasse plus jamais confiance.\n\nRemarque ce que fait la peur. Elle explique pourquoi il court dans toute la ville pendant une semaine alors qu’une phrase honnête suffirait. Si tu sais de quoi quelqu’un a peur, tu sais devant quelle porte il passera sans s’arrêter.\n\nLa fin est là aussi. Milo peut récupérer la guitare et ne jamais rien dire, ou la perdre et dire la vérité, ou faire les deux. Ce sont autant d’histoires différentes, et tu peux choisir.\n\nSi tu écris sur {{productName}}, chaque personnage a une page dans Story Atlas, le plan privé qui accompagne chaque histoire. Ouvre le groupe « À l’intérieur » : tu y trouveras « Ce que veut le personnage », « Ce qu’il lui faut » et « Peur ou blessure », l’un sous l’autre. Remplis les deux premiers et compare-les. S’ils disent la même chose, ton personnage risque d’obtenir trop facilement ce qu’il veut, et mieux vaut le savoir avant le chapitre dix. Trois lignes dans un carnet font aussi bien.\n\nCertains personnages ne découvrent jamais ce qu’il leur faut. Ça peut donner la version la plus triste, ou la plus drôle."
  },
  {
   "heading": "Les défauts : une qualité qui attire des ennuis",
   "body": "On t’a peut-être dit qu’un personnage a besoin d’un défaut. Le conseil est bon, mais il donne souvent quelqu’un de gentil avec une mauvaise habitude collée dessus, comme « maladroit ». Prends-le par l’autre bout. Pars de ce qu’il a de meilleur et demande-toi quand ça tourne mal.\n\nMilo ne sait pas dire non. Regarde comme ça l’aide, puis ce que ça lui coûte.\n\n- Une vieille cliente lui demande de monter ses courses au quatrième. Il le fait, et elle raconte à toute la rue quel bon garçon il est.\n- Le boulanger lui demande une deuxième tournée. Il la fait, et gagne un peu plus pour la guitare.\n- Un ami veut lui emprunter de l’argent, juste jusqu’à la semaine prochaine. C’est l’argent de la guitare, et on est mercredi.\n\nC’est chaque fois la même qualité. On l’aimait chez lui, alors on ne peut pas vraiment lui en vouloir quand elle gâche tout. On a seulement envie de crier sur la page.\n\nÇa marche avec presque tout. Une amie loyale ment pour la mauvaise personne. Un prudent vérifie le plan pendant que le dernier bus s’en va. L’imagination d’Anne en fait une compagnie délicieuse, et elle la fait tellement rêver que les plats brûlent au four.\n\nÇa marche aussi avec les gens difficiles. Prends ce qu’ils ont de pire et trouve le jour où ça sauve quelqu’un."
  },
  {
   "heading": "De plat à vivant : un paragraphe réécrit",
   "body": "Mets-le maintenant dans une scène. Cette version nous dit tout.\n\n> Milo s’arrêta devant la boutique. Il se sentait coupable d’avoir vendu la guitare de son frère. C’était un gentil garçon, mais il avait peur de ce que son frère allait dire. Il entra et demanda à la patronne combien coûtait la guitare.\n\nOn a les faits, et aucune raison de s’approcher. Enlève donc ce qu’il ressent, et fais-lui faire ce que ferait quelqu’un qui ressent ça.\n\n> Milo appuya son vélo là où la patronne ne pouvait pas voir le nom de la boulangerie.\n>\n> La guitare était toujours en vitrine. Quelqu’un l’avait nettoyée. L’autocollant que son frère avait mis au dos, celui avec la baleine, avait disparu.\n>\n> — Elle coûte combien, celle-là ? demanda-t-il, comme s’il y en avait plusieurs.\n>\n> — Tu devrais le savoir, dit la patronne. Tu étais là quand je l’ai achetée.\n\nIl cache le vélo. Il cherche l’autocollant. Il joue les inconnus. On voit qu’il a honte, et personne n’a employé le mot.\n\nLes détails aussi sont choisis. Des yeux marron vont à n’importe qui. L’autocollant de la baleine ne peut appartenir qu’à cette guitare et à ces deux frères. Quand tu décris quelqu’un, cherche ce qui n’irait à personne d’autre dans l’histoire.\n\nUn simple « il avait honte » est parfois exactement ce qu’il faut, par exemple pour traverser une semaine en une ligne. À toi de décider quels moments méritent la version lente."
  },
  {
   "heading": "Fais-lui dire une chose et en faire une autre",
   "body": "Les gens se contredisent, et c’est à ça qu’on les reconnaît. Quelqu’un dit « ça va » et lave deux fois la même tasse. Quelqu’un dit qu’il se moque de savoir qui vient à la fête, et lève les yeux chaque fois que la porte s’ouvre.\n\nDonne à ton personnage un écart comme ceux-là.\n\n- **Ce qu’il dit :** « Ce n’est qu’une guitare. »\n- **Ce qu’il fait :** tous les matins, il rallonge son chemin pour passer devant la vitrine.\n\nOn voit les deux et on croit le second. Tu n’as rien eu à expliquer.\n\nUne surprise marche de la même façon, si elle a une racine. Quand Anne arrive, Marilla, la sœur de Matthew, demande à quoi une fille pourrait bien leur servir à la ferme. Matthew, qui ne parle presque jamais, répond : « C’est peut-être nous qui pourrions lui servir à quelque chose. » Personne ne l’a vu venir, et c’est tout à fait lui. Il se tait depuis si longtemps qu’on n’avait pas remarqué à quel point il réfléchissait.\n\nAlors, quand ton personnage fait une chose inattendue, regarde en arrière et cherche un petit signe plus tôt. S’il n’y en a pas, tu peux revenir en glisser un. On croira que tu avais tout prévu depuis le début."
  },
  {
   "heading": "Rendre un personnage original",
   "body": "Un personnage original vient rarement de cheveux étranges, d’un prénom rare ou d’un passé tragique. Il vient de la deuxième ou de la troisième réponse, pas de la première. Prends un type que tout le monde connaît et demande-toi ce qu’on attend. Change ensuite une de ces choses, et trouve pourquoi c’est comme ça.\n\n- **La prof sévère.** On s’attend à ce qu’elle déteste le bruit. En fait, elle laisse la porte de la classe ouverte parce qu’elle ne supporte pas le silence. Depuis quand ?\n- **Le clown de la classe.** On s’attend à ce qu’il veuille se faire remarquer. En fait, il n’est drôle que quand sa petite sœur est dans la pièce. Qu’est-ce qu’il cache ?\n- **Le vieux monsieur qui ne sort jamais.** On s’attend à ce qu’il soit seul. En fait, il reçoit plus de visites que toute la rue, toujours à la nuit tombée. Qui sont ces gens ?\n\nLa question de la fin compte plus que la surprise. Une surprise sans raison est un déguisement. Avec une raison, c’est une personne.\n\nLes gens que tu connais peuvent t’aider. Prends la façon dont ton oncle plie le journal, l’habitude d’une amie de répondre avant qu’on ait fini et un rire entendu dans le bus. Mélange trois personnes en une, change ce qui les ferait reconnaître, et tu as quelqu’un de nouveau. C’est plus gentil que de mettre une vraie personne dans ton histoire, et tu es libre de la laisser mal se conduire."
  },
  {
   "heading": "Donne aussi une raison aux petits personnages",
   "body": "La patronne de la boutique n’apparaît que deux pages dans l’histoire de Milo. Elle pourrait être un mur qui annonce le prix. Donne-lui une envie à elle, une seule, et la scène se réveille.\n\n- **Elle veut vendre la guitare aujourd’hui**, parce que le loyer tombe. Milo a maintenant de la concurrence.\n- **Elle veut savoir pourquoi il l’a vendue.** Il doit mentir, et il ment mal.\n- **Elle a envie de parler à quelqu’un.** Il ne peut plus s’échapper, et le boulanger attend.\n\nChoisis-en une. Tu n’as pas à l’expliquer, et on n’entendra peut-être jamais parler du loyer. Toi, tu le sauras, et elle parlera comme quelqu’un qui a autre chose à faire.\n\nÇa aide surtout avec ceux qui barrent la route à ton personnage principal. De là où elle est, un garçon lui a vendu une guitare, elle l’a payée, et maintenant il veut la reprendre. Elle a raison. Deux personnes qui ont toutes les deux raison te donneront une meilleure scène qu’un héros et quelqu’un de malpoli.\n\nUn serveur qui apporte la soupe peut se contenter d’apporter la soupe. Garde ça pour ceux qui changent quelque chose."
  },
  {
   "heading": "Que faut-il savoir d’un personnage avant d’écrire ?",
   "body": "Moins que ce que demandent la plupart des questionnaires. On peut répondre à cent questions sur la couleur préférée de quelqu’un et ses animaux d’enfance sans savoir ce qu’il ferait d’un portefeuille trouvé dans la rue.\n\nSi tu aimes préparer, ceci suffit pour commencer :\n\n- Que veut le personnage cette semaine ?\n- De quoi a-t-il peur ?\n- Pour quoi est-il doué, et quand est-ce que ça tourne mal ?\n- Que cache-t-il, et à qui ?\n\nSi tu n’aimes pas préparer, écris une page où ton personnage veut une petite chose et où quelqu’un lui dit non. Cette page t’en apprendra plus qu’un formulaire. Note ensuite ce que tu as découvert, parce qu’au chapitre six tu ne sauras plus si son frère est l’aîné ou le cadet. Le guide pour [garder un personnage cohérent](/guides/characters/keeping-a-character-consistent) montre une façon de faire.\n\nDans les deux cas, ton personnage te fera changer d’avis à un moment. Tu prévois que Milo avoue, il ouvre la bouche et sort un nouveau mensonge. Suis-le une page, pour voir. Le plan était une supposition sur quelqu’un que tu n’avais pas encore rencontré."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande un personnage qui veut une petite chose et ne peut pas le dire. Écris d’abord le tien, si tu peux. Voici une façon de faire.\n\n> — Prenez la place près de la fenêtre, dit Elsa. Ça ne me dérange pas.\n>\n> L’homme la remercia et s’assit. Il sortit un journal et l’ouvrit devant toute la vitre.\n>\n> Elsa regarda le dos du journal. Le pont était à onze minutes. Elle lut une publicité pour des chaises de jardin. Elle la relut.\n>\n> — Vous descendez bientôt ? demanda-t-elle.\n>\n> — Au terminus.\n>\n> — Très bien, dit Elsa, et elle sortit son appareil photo de son sac, puis le rangea.\n\n**Que veut-elle ?** Voir quelque chose depuis le pont, et le prendre en photo. Elle ne le dit jamais.\n\n**Qu’est-ce qui l’en empêche ?** Sa politesse. Elle a offert la place elle-même, donc c’est sa qualité qui lui coûte.\n\n**Et nous, qu’est-ce qu’on fait en lisant ?** On a envie d’arracher le journal des mains de cet homme. S’attacher à un personnage, c’est ça, et il a fallu moins de cent mots.\n\nOn ne sait pas ce qu’il y a au pont. Si tu as envie de le savoir, c’est le chapitre un."
  }
 ],
 "example": {
  "title": "Anne… la maison aux pignons verts",
  "author": "L. M. Montgomery",
  "text": "Anne n’arrête jamais de parler, et ça fait partie du savoir-faire. Dans chaque petit discours joyeux se cache un petit fait triste, comme un sac qui n’est pas lourd ou une nuit dans un arbre. Lis le trajet de la gare à la ferme, au chapitre deux, et cherche ces faits. Remarque ensuite ce que Matthew ne dit pas, et tout ce que tu sais de lui quand ils arrivent.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Quelqu’un qui ne peut pas le dire",
  "text": "Choisis une personne et donne-lui une petite chose à vouloir dans les dix minutes : une place, une réponse, la dernière part de gâteau. Décide ensuite pourquoi elle ne peut pas simplement la demander.\n\nÉcris 100 à 150 mots. Mets dans la scène une autre personne, qui veut autre chose. Ne nomme aucune émotion.\n\nQuand tu as fini, fais lire ta scène et demande ce que voulait ton personnage. Si on te répond juste, c’est réussi. Sinon, ajoute une chose que ton personnage fait avec ses mains.\n\nTu peux commencer une nouvelle histoire sur {{productName}} et la garder en brouillon. Si tu as envie de savoir la suite, tu tiens déjà ton personnage.",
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
  "title": "Créer un personnage attachant, étape par étape",
  "description": "Créer un personnage : ce qu’il veut, ce qu’il lui faut, ce qui lui fait peur. Vois un personnage plat devenir une scène, puis écris la tienne.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo crear un personaje que importe
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'es', $json${
 "title": "Cómo crear un personaje que importe",
 "summary": "Dale a alguien un deseo, un miedo y una buena cualidad que le traiga problemas.",
 "subtitle": "Desmonta a Ana de las Tejas Verdes y luego construye un personaje, de una lista plana a una escena, con un deseo, una necesidad y un secreto.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Para crear un personaje que nos importe, dale algo que quiera, algo que le dé miedo y una razón por la que no pueda pedir ayuda sin más. El color del pelo y la comida favorita pueden esperar. Alguien empieza a importarnos cuando quiere algo y vemos lo que puede costarle.\n\nNo hace falta que sea buena persona. Seguimos a mentirosos, cobardes y presumidos terribles durante libros enteros, siempre que entendamos por qué hacen lo que hacen.\n\nAquí abajo, un personaje pasa de una lista aburrida a una escena. Toma prestado lo que le sirva al tuyo. La gente de papel, como la otra, no se construye siempre en el mismo orden.",
 "steps": [
  {
   "heading": "Desmonta un personaje famoso: Ana Shirley",
   "body": "En [*Ana de las Tejas Verdes*](/s/anne-of-green-gables-agiggc), de L. M. Montgomery, un granjero tímido llamado Matthew va a la estación a recoger a un niño huérfano que ayudará en la granja. En su lugar espera una niña de once años. Ella no sabe que ha habido un error. Fíjate en lo que dice en los primeros minutos.\n\n- **“Empezaba a tener miedo de que no viniera a buscarme.”** Le cuenta su miedo a un desconocido casi enseguida.\n- **“Habría ido por la vía hasta ese cerezo silvestre tan grande de la curva y me habría subido a pasar la noche.”** Tenía un plan por si se olvidaban de ella. Es un plan precioso y triste, porque una niña solo lo hace si cree que va a necesitarlo.\n- **“Llevo dentro todo lo que tengo en el mundo, pero no pesa.”** Habla de su bolso. Suena alegre, y la parte triste la deducimos nosotros.\n- **“Nunca he sido de nadie, no de verdad.”** Ahí está lo que quiere.\n\nNadie nos ha dicho que Ana sea valiente, que se sienta sola o que tenga mucha imaginación. Lo dedujimos, y a lo que uno deduce por su cuenta se le tiene apego.\n\nMira ahora a Matthew. Sabe que habían pedido un niño y no es capaz de decirlo. Ahora nosotros también queremos algo. Queremos que no se lo diga."
  },
  {
   "heading": "Empieza por lo que quiere",
   "body": "Así hacemos muchos nuestro primer personaje.\n\n> Milo tiene 16 años. Es alto y tiene los ojos marrones. Es amable, un poco tímido y le encanta la música. Reparte pan en bicicleta antes de ir a clase.\n\nPodrías cruzártelo por la calle y olvidarlo. Puede que cada palabra sea verdad, y ninguna lo obliga a hacer nada. Dale un deseo, y que sea algo que se pueda filmar.\n\n- *Milo quiere ser feliz.* No se ve, así que no sabremos cuándo lo consigue.\n- *Milo quiere ser músico.* Mejor, pero hoy no tiene que pasar nada.\n- *Milo quiere recuperar, antes del viernes, la guitarra del escaparate de la tienda de segunda mano.* Ahora tiene un sitio adonde ir, un precio que pagar y el tiempo en contra.\n\nCuando tengas un deseo, pregunta por qué tiene que ser ahora y por qué tiene que ser él. Las respuestas suelen traer la historia consigo. ¿Por qué el viernes? Porque el viernes vuelve su hermano. ¿Por qué Milo? Porque la guitarra es de su hermano, y fue Milo quien la vendió.\n\nUn deseo callado también funciona. Alguien puede pasarse una historia entera intentando llegar al final de una cena sin que le hagan cierta pregunta."
  },
  {
   "heading": "Querer y necesitar no son lo mismo",
   "body": "Lo que un personaje quiere es lo que te contaría. Lo que necesita es lo que preferiría no oír. Muchas historias viven en el espacio que hay entre las dos cosas.\n\n- **Milo quiere** que la guitarra esté en su funda antes de que su hermano abra la puerta.\n- **Milo necesita** contarle a su hermano lo que hizo.\n- **Tiene miedo** de que su hermano no vuelva a confiar en él.\n\nFíjate en lo que hace el miedo. Explica por qué corre una semana por toda la ciudad cuando bastaría una frase sincera. Si sabes a qué le tiene miedo alguien, sabes por delante de qué puerta va a pasar de largo una y otra vez.\n\nEl final también está ahí. Milo puede conseguir la guitarra y no decir nunca nada, o perderla y contar la verdad, o hacer las dos cosas. Cada una es una historia distinta, y tú eliges.\n\nSi escribes en {{productName}}, cada personaje tiene una página en Story Atlas, el plan privado que acompaña a cada historia. Abre el grupo “Por dentro” y verás “Qué quiere”, “Qué necesita” y “Miedo o herida”, uno debajo del otro. Rellena los dos primeros y compáralos. Si dicen lo mismo, quizá tu personaje consiga lo que quiere con demasiada facilidad, y conviene saberlo antes del capítulo diez. Tres líneas en un cuaderno sirven igual.\n\nAlgunos personajes nunca descubren qué necesitan. Puede ser la versión más triste, o la más divertida."
  },
  {
   "heading": "Los defectos: una buena cualidad que trae problemas",
   "body": "Quizá te han dicho que un personaje necesita un defecto. Es un buen consejo, pero a menudo nos da una persona simpática con una mala costumbre pegada encima, como “torpe”. Prueba por el otro lado. Toma lo mejor que tiene y pregunta cuándo sale mal.\n\nMilo no sabe decir que no. Mira cómo le ayuda, y luego lo que le cuesta.\n\n- Una clienta mayor le pide que le suba la compra cuatro pisos. Lo hace, y ella le cuenta a toda la calle lo buen chico que es.\n- El panadero le pide que haga otra ronda. La hace, y gana un poco más para la guitarra.\n- Un amigo le pide dinero prestado, solo hasta la semana que viene. Es el dinero de la guitarra, y es miércoles.\n\nEs siempre la misma cualidad. Nos gustaba en él, así que no podemos enfadarnos del todo cuando lo arruina. Solo nos dan ganas de gritarle a la página.\n\nSe puede hacer con casi cualquier cosa. Una amiga leal miente por la persona equivocada. Alguien prudente revisa el mapa mientras se va el último autobús. La imaginación de Ana la convierte en muy buena compañía, y también la tiene tan ocupada soñando que se le quema la comida en el horno.\n\nFunciona además con la gente difícil. Toma lo peor que tienen y encuentra el día en que eso salva a alguien."
  },
  {
   "heading": "De plano a vivo: un párrafo reescrito",
   "body": "Ponlo ahora en una escena. Esta versión nos lo cuenta todo.\n\n> Milo se detuvo delante de la tienda. Se sentía culpable porque había vendido la guitarra de su hermano. Era un buen chico, pero tenía miedo de lo que diría su hermano. Entró y le preguntó a la dueña cuánto costaba la guitarra.\n\nTenemos los datos y ningún motivo para acercarnos más. Quita lo que siente y haz que haga algo que haría una persona que se siente así.\n\n> Milo apoyó la bici donde la dueña no pudiera ver el nombre de la panadería.\n>\n> La guitarra seguía en el escaparate. Alguien la había limpiado. La pegatina que su hermano le había puesto por detrás, la de la ballena, ya no estaba.\n>\n> —¿Cuánto cuesta esa? —preguntó, como si hubiera varias.\n>\n> —Deberías saberlo —dijo la dueña—. Estabas aquí cuando la compré.\n\nEsconde la bici. Busca la pegatina. Hace como si no supiera nada. Notamos que siente vergüenza, y nadie ha usado la palabra.\n\nLos detalles también están elegidos. Los ojos marrones le sirven a cualquiera. La pegatina de la ballena solo puede ser de esta guitarra y de estos dos hermanos. Cuando describas a alguien, busca lo que no le serviría a nadie más de la historia.\n\nUn simple “sentía vergüenza” es a veces justo lo que hace falta, por ejemplo para cruzar una semana entera en una línea. Tú decides qué momentos merecen la versión lenta."
  },
  {
   "heading": "Que diga una cosa y haga otra",
   "body": "La gente no es coherente, y en eso la reconocemos. Alguien dice “estoy bien” y lava dos veces la misma taza. Alguien dice que le da igual quién venga a la fiesta y levanta la vista cada vez que se abre la puerta.\n\nDale a tu personaje una de esas grietas.\n\n- **Lo que dice:** “Es solo una guitarra.”\n- **Lo que hace:** todas las mañanas va a clase por el camino largo, el que pasa por el escaparate.\n\nQuien lee ve las dos cosas y se cree la segunda. No has tenido que explicar nada.\n\nUna sorpresa funciona igual, si tiene raíz. Cuando llega Ana, Marilla, la hermana de Matthew, pregunta de qué les serviría una niña en la granja. Matthew, que casi nunca habla, responde: “A lo mejor le servimos nosotros de algo a ella.” Nadie se lo esperaba, y es completamente él. Lleva tanto tiempo callado que no nos habíamos dado cuenta de cuánto pensaba.\n\nAsí que, cuando tu personaje haga algo inesperado, mira hacia atrás y busca una pequeña señal anterior. Si no la hay, puedes volver y ponerla. Todo el mundo creerá que lo tenías planeado desde el principio."
  },
  {
   "heading": "Cómo hacer que un personaje sea original",
   "body": "Un personaje original casi nunca sale de un pelo raro, un nombre poco común o un pasado trágico. Sale de la segunda o la tercera respuesta, no de la primera. Toma un tipo que todo el mundo conozca y pregunta qué esperamos. Luego cambia una de esas cosas y averigua por qué es así.\n\n- **La profesora estricta.** Damos por hecho que odia el ruido. En realidad deja abierta la puerta del aula porque no soporta el silencio. ¿Desde cuándo?\n- **El payaso de la clase.** Damos por hecho que quiere llamar la atención. En realidad solo es gracioso cuando su hermana pequeña está delante. ¿Qué está tapando?\n- **El anciano que nunca sale.** Damos por hecho que está solo. En realidad recibe más visitas que nadie en la calle, siempre de noche. ¿Quiénes son?\n\nLa pregunta del final importa más que el giro. Un giro sin razón es un disfraz. Con una razón, es una persona.\n\nLa gente que conoces puede ayudar. Toma la manera en que tu tío dobla el periódico, la costumbre de una amiga de contestar antes de que termines y una risa oída en el autobús. Mezcla a tres personas en una, cambia lo que las delataría, y tienes a alguien nuevo. Es más amable que meter a una persona real en tu historia, y te deja libertad para que se porte mal."
  },
  {
   "heading": "Dales un motivo también a los personajes pequeños",
   "body": "La dueña de la tienda solo sale en dos páginas de la historia de Milo. Podría ser una pared que dice el precio. Dale un deseo propio, uno solo, y la escena despierta.\n\n- **Quiere vender la guitarra hoy**, porque hay que pagar el alquiler. Ahora Milo tiene competencia.\n- **Quiere saber por qué la vendió.** Ahora él tiene que mentir, y se le da mal.\n- **Quiere hablar con alguien.** Ahora él no puede irse, y el panadero está esperando.\n\nElige uno. No tienes que explicarlo, y puede que nadie llegue a saber lo del alquiler. Lo sabrás tú, y por eso ella hablará como alguien que tiene otras cosas que hacer.\n\nEsto ayuda sobre todo con quienes estorban a tu protagonista. Desde donde ella está, un chico le vendió una guitarra, ella la pagó y ahora él la quiere de vuelta. Tiene razón. Dos personas que tienen razón te darán una escena mejor que un héroe y alguien maleducado.\n\nUn camarero que trae la sopa puede limitarse a traer la sopa. Guarda esto para quienes cambian algo."
  },
  {
   "heading": "¿Cuánto hay que saber de un personaje antes de escribir?",
   "body": "Menos de lo que piden casi todos los cuestionarios. Se pueden responder cien preguntas sobre el color favorito y las mascotas de alguien y seguir sin saber qué haría con una cartera encontrada en la calle.\n\nSi te gusta planear, con esto basta para empezar:\n\n- ¿Qué quiere esta semana?\n- ¿De qué tiene miedo?\n- ¿Qué se le da bien, y cuándo le sale mal?\n- ¿Qué esconde, y a quién?\n\nSi no te gusta planear, escribe una página en la que tu personaje quiera algo pequeño y alguien le diga que no. Esa página te contará más que un formulario. Después apunta lo que has averiguado, porque en el capítulo seis no recordarás si su hermano es mayor o menor. La guía para [que un personaje no se contradiga](/guides/characters/keeping-a-character-consistent) enseña una manera de hacerlo.\n\nEn los dos casos, tu personaje te hará cambiar de idea en algún momento. Planeas que Milo confiese, y él abre la boca y suelta otra mentira. Síguelo una página, a ver qué pasa. El plan era una suposición sobre alguien a quien aún no conocías."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide un personaje que quiere algo pequeño y no puede decirlo. Escribe primero el tuyo, si puedes. Podría quedar así.\n\n> —Siéntese usted junto a la ventana —dijo Elsa—. A mí no me importa.\n>\n> El hombre le dio las gracias y se sentó. Sacó un periódico y lo abrió delante de todo el cristal.\n>\n> Elsa miró la parte de atrás del periódico. Faltaban once minutos para el puente. Leyó un anuncio de sillas de jardín. Lo leyó otra vez.\n>\n> —¿Se baja pronto? —preguntó.\n>\n> —En la última.\n>\n> —Qué bien —dijo Elsa, y sacó la cámara del bolso, y la volvió a guardar.\n\n**¿Qué quiere?** Ver algo desde el puente y hacerle una foto. No lo dice nunca.\n\n**¿Qué se lo impide?** Su buena educación. Fue ella quien ofreció el asiento, así que lo que le cuesta es lo bueno que tiene.\n\n**¿Qué hacemos nosotros al leer?** Queremos arrancarle el periódico de las manos. Eso es lo que se siente cuando un personaje te importa, y han bastado menos de cien palabras.\n\nNo sabemos qué hay en el puente. Si quieres saberlo, ese es el capítulo uno."
  }
 ],
 "example": {
  "title": "Ana de las Tejas Verdes",
  "author": "L. M. Montgomery",
  "text": "Ana no para de hablar, y eso es parte del oficio. Cada discurso alegre lleva dentro un pequeño dato triste, como un bolso que no pesa o una noche en un árbol. Lee en el capítulo dos el camino de la estación a la granja y busca esos datos. Luego fíjate en lo que Matthew no dice, y en cuánto sabes de él cuando llegan.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Alguien que no puede decirlo",
  "text": "Elige a una persona y dale algo pequeño que querer en los próximos diez minutos: un asiento, una respuesta, el último trozo de pastel. Después decide por qué no puede pedirlo sin más.\n\nEscribe entre 100 y 150 palabras. Pon en la escena a otra persona, que quiera otra cosa. No nombres ni un solo sentimiento.\n\nCuando termines, pide a alguien que lo lea y te diga qué quería tu personaje. Si acierta, lo has conseguido. Si no, añade algo que tu personaje haga con las manos.\n\nPuedes empezarla como historia nueva en {{productName}} y dejarla en borrador. Si descubres que quieres saber qué pasa después, ya tienes a tu personaje.",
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
  "title": "Cómo crear un personaje que importe, paso a paso",
  "description": "Cómo crear un personaje: qué quiere, qué necesita y qué teme. Mira cómo un personaje plano se convierte en una escena y escribe la tuya.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come creare un personaggio a cui ci si affeziona
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'it', $json${
 "title": "Come creare un personaggio a cui ci si affeziona",
 "summary": "Dai a qualcuno un desiderio, una paura e una buona qualità che lo mette nei guai.",
 "subtitle": "Smonta Anna dai capelli rossi, poi costruisci un personaggio, da un elenco piatto a una scena, con un desiderio, un bisogno e un segreto.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Per creare un personaggio a cui ci si affeziona, dagli qualcosa che vuole, qualcosa di cui ha paura e un motivo per cui non può semplicemente chiedere aiuto. Il colore dei capelli e il piatto preferito possono aspettare. Ci si affeziona quando qualcuno vuole una cosa e vediamo che cosa può costargli.\n\nNon deve essere per forza simpatico. Seguiamo bugiardi, vigliacchi e tremendi sbruffoni per libri interi, purché si capisca perché fanno quello che fanno.\n\nQui sotto un personaggio passa da un elenco noioso a una scena. Prendi in prestito quello che serve al tuo. Le persone sulla carta, come quelle fuori, non nascono sempre nello stesso ordine.",
 "steps": [
  {
   "heading": "Smonta un personaggio famoso: Anna Shirley",
   "body": "In [*Anna dai capelli rossi*](/s/anne-of-green-gables-agiggc) di L. M. Montgomery un contadino timido, Matthew, va alla stazione a prendere un orfano che dovrà aiutare alla fattoria. Al suo posto aspetta una bambina di undici anni. Lei non sa che c’è stato un errore. Guarda che cosa dice nei primi minuti.\n\n- **“Cominciavo ad avere paura che non venisse a prendermi.”** Racconta la sua paura a uno sconosciuto, quasi subito.\n- **“Sarei andata lungo i binari fino a quel grande ciliegio selvatico alla curva, e ci sarei salita per restarci tutta la notte.”** Aveva un piano nel caso si dimenticassero di lei. È un piano bellissimo e triste, perché una bambina lo fa solo se si aspetta di averne bisogno.\n- **“C’è dentro tutto quello che ho al mondo, ma non è pesante.”** Parla della sua borsa. Sembra allegra, e la parte triste la capiamo da soli.\n- **“Non sono mai stata di nessuno, non davvero.”** Eccola, la cosa che vuole.\n\nNessuno ci ha detto che Anna è coraggiosa, sola o piena di fantasia. L’abbiamo capito noi, e a quello che si capisce da soli ci si tiene.\n\nPoi guarda Matthew. Sa che avevano chiesto un maschio, e non riesce a dirlo. Adesso vogliamo qualcosa anche noi. Vogliamo che non glielo dica."
  },
  {
   "heading": "Comincia da quello che vuole",
   "body": "Ecco come molti di noi fanno il primo personaggio.\n\n> Milo ha 16 anni. È alto, con gli occhi castani. È gentile, un po’ timido e ama la musica. Prima di scuola consegna il pane in bicicletta.\n\nPotresti incrociarlo per strada e dimenticarlo. Ogni parola sarà anche vera, e nessuna gli fa fare qualcosa. Allora dagli un desiderio, e fa’ che sia qualcosa che si potrebbe filmare.\n\n- *Milo vuole essere felice.* Non si vede, quindi non sappiamo quando ci riesce.\n- *Milo vuole fare il musicista.* Meglio, ma oggi non deve succedere niente.\n- *Milo vuole ricomprare entro venerdì la chitarra nella vetrina del negozio dell’usato.* Adesso ha un posto dove andare, un prezzo da pagare e il tempo che stringe.\n\nQuando hai un desiderio, chiediti perché proprio adesso e perché proprio lui. Le risposte di solito si portano dietro la storia. Perché venerdì? Perché venerdì torna suo fratello. Perché Milo? Perché la chitarra è di suo fratello, e a venderla è stato Milo.\n\nVa bene anche un desiderio silenzioso. Qualcuno può passare un’intera storia a cercare di arrivare in fondo a una cena senza che gli facciano una certa domanda."
  },
  {
   "heading": "Volere e avere bisogno non sono la stessa cosa",
   "body": "Quello che un personaggio vuole, te lo direbbe. Quello di cui ha bisogno, preferirebbe non sentirlo. Tante storie vivono nello spazio in mezzo.\n\n- **Milo vuole** che la chitarra sia nella custodia prima che suo fratello apra la porta.\n- **Milo ha bisogno** di dire a suo fratello che cosa ha fatto.\n- **Ha paura** che suo fratello non si fidi mai più di lui.\n\nNota che cosa fa la paura. Spiega perché corre per la città una settimana intera quando basterebbe una frase onesta. Se sai di che cosa ha paura qualcuno, sai davanti a quale porta continuerà a passare senza fermarsi.\n\nLì dentro c’è anche il finale. Milo può riavere la chitarra e non dire mai una parola, o perderla e dire la verità, o fare tutte e due le cose. Sono storie diverse, e scegli tu.\n\nSe scrivi su {{productName}}, ogni personaggio ha una pagina in Story Atlas, il piano privato che accompagna ogni storia. Apri il gruppo “Dentro” e troverai “Che cosa vuole”, “Di che cosa ha bisogno” e “Paura o ferita”, uno sotto l’altro. Compila i primi due e confrontali. Se dicono la stessa cosa, forse il tuo personaggio ottiene quello che vuole troppo facilmente, ed è meglio saperlo prima del capitolo dieci. Tre righe su un quaderno vanno altrettanto bene.\n\nCerti personaggi non scoprono mai di che cosa hanno bisogno. Può essere la versione più triste, o la più divertente."
  },
  {
   "heading": "I difetti: una buona qualità che mette nei guai",
   "body": "Forse hai sentito dire che un personaggio ha bisogno di un difetto. È un buon consiglio, ma spesso ne esce una persona carina con una cattiva abitudine appiccicata sopra, come “goffo”. Prova dall’altra parte. Prendi la cosa migliore che ha e chiediti quando va storta.\n\nMilo non sa dire di no. Guarda come prima lo aiuta e poi gli costa.\n\n- Una vecchia cliente gli chiede di portarle la spesa al quarto piano. Lui lo fa, e lei racconta a tutta la via che bravo ragazzo è.\n- Il panettiere gli chiede di fare un secondo giro. Lui lo fa, e guadagna qualcosa in più per la chitarra.\n- Un amico gli chiede dei soldi in prestito, solo fino alla settimana prossima. Sono i soldi della chitarra, ed è mercoledì.\n\nLa qualità è sempre la stessa. Ci piaceva in lui, quindi non riusciamo ad arrabbiarci davvero quando rovina tutto. Ci viene solo voglia di gridare alla pagina.\n\nSi può fare quasi con tutto. Un’amica leale mente per la persona sbagliata. Un tipo prudente controlla la mappa mentre parte l’ultimo autobus. La fantasia di Anna la rende una bella compagnia, e la fa anche sognare tanto che le cose bruciano nel forno.\n\nFunziona anche con le persone difficili. Prendi la loro cosa peggiore e trova il giorno in cui salva qualcuno."
  },
  {
   "heading": "Da piatto a vivo: un paragrafo riscritto",
   "body": "Adesso mettilo in una scena. Questa versione ci dice tutto.\n\n> Milo si fermò davanti al negozio. Si sentiva in colpa perché aveva venduto la chitarra di suo fratello. Era un ragazzo gentile, ma aveva paura di quello che suo fratello avrebbe detto. Entrò e chiese alla proprietaria quanto costava la chitarra.\n\nAbbiamo i fatti e nessun motivo per avvicinarci. Allora togli quello che prova e fagli fare qualcosa che farebbe una persona che si sente così.\n\n> Milo appoggiò la bici dove la proprietaria non potesse vedere il nome del panificio.\n>\n> La chitarra era ancora in vetrina. Qualcuno l’aveva pulita. L’adesivo che suo fratello aveva messo dietro, quello con la balena, non c’era più.\n>\n> “Quanto costa quella?” chiese, come se ce ne fossero diverse.\n>\n> “Dovresti saperlo”, disse la proprietaria. “C’eri anche tu quando l’ho comprata.”\n\nNasconde la bici. Cerca l’adesivo. Fa finta di non saperne niente. Si capisce che si vergogna, e nessuno ha usato la parola.\n\nAnche i dettagli sono scelti. Gli occhi castani vanno bene a chiunque. L’adesivo con la balena può essere solo di questa chitarra e di questi due fratelli. Quando descrivi qualcuno, cerca la cosa che non andrebbe bene a nessun altro nella storia.\n\nUn semplice “si vergognava” a volte è proprio quello che ci vuole, per esempio quando devi attraversare un’intera settimana in una riga. Decidi tu quali momenti meritano la versione lenta."
  },
  {
   "heading": "Fagli dire una cosa e farne un’altra",
   "body": "Le persone si contraddicono, ed è da questo che le riconosciamo. Qualcuno dice “sto bene” e lava due volte la stessa tazza. Qualcuno dice che non gli importa chi viene alla festa e alza gli occhi ogni volta che si apre la porta.\n\nDai al tuo personaggio una crepa così.\n\n- **Che cosa dice:** “È solo una chitarra.”\n- **Che cosa fa:** ogni mattina va a scuola per la strada più lunga, quella che passa davanti alla vetrina.\n\nChi legge vede tutte e due le cose e crede alla seconda. Non hai dovuto spiegare niente.\n\nUna sorpresa funziona allo stesso modo, se ha una radice. Quando arriva Anna, Marilla, la sorella di Matthew, chiede a che cosa mai potrebbe servirgli una bambina alla fattoria. Matthew, che non parla quasi mai, risponde: “Magari potremmo servire noi a lei.” Nessuno se lo aspettava, ed è lui in tutto e per tutto. Sta zitto da così tanto tempo che non ci eravamo accorti di quanto pensasse.\n\nPerciò, quando il tuo personaggio fa una cosa inattesa, guarda indietro e cerca un piccolo segno prima. Se non c’è, puoi tornare e metterlo. Tutti crederanno che l’avessi previsto dall’inizio."
  },
  {
   "heading": "Come rendere originale un personaggio",
   "body": "Un personaggio originale nasce di rado da capelli strani, da un nome insolito o da un passato tragico. Nasce dalla seconda o dalla terza risposta, invece che dalla prima. Prendi un tipo che conoscono tutti e chiediti che cosa ci aspettiamo. Poi cambia una di quelle cose e scopri perché è così.\n\n- **La prof severa.** Ci aspettiamo che odi il rumore. In realtà lascia aperta la porta dell’aula perché non sopporta il silenzio. Da quando?\n- **Il buffone della classe.** Ci aspettiamo che voglia attirare l’attenzione. In realtà fa ridere solo quando c’è la sua sorellina. Che cosa sta coprendo?\n- **Il vecchio che non esce mai.** Ci aspettiamo che sia solo. In realtà riceve più visite di chiunque altro nella via, sempre dopo il tramonto. Chi sono?\n\nLa domanda alla fine conta più della sorpresa. Una sorpresa senza motivo è un travestimento. Con un motivo è una persona.\n\nLe persone che conosci possono aiutarti. Prendi il modo in cui tuo zio piega il giornale, l’abitudine di un’amica di rispondere prima che tu abbia finito e una risata sentita in autobus. Mescola tre persone in una, cambia quello che le farebbe riconoscere, e hai qualcuno di nuovo. È più gentile che mettere una persona vera nella tua storia, e ti lascia la libertà di farla comportare male."
  },
  {
   "heading": "Dai un motivo anche ai personaggi piccoli",
   "body": "La proprietaria del negozio compare solo in due pagine della storia di Milo. Potrebbe essere un muro che dice il prezzo. Dalle un desiderio tutto suo, uno solo, e la scena si sveglia.\n\n- **Vuole vendere la chitarra oggi**, perché c’è l’affitto da pagare. Adesso Milo ha concorrenza.\n- **Vuole sapere perché l’ha venduta.** Adesso lui deve mentire, e non è capace.\n- **Vuole qualcuno con cui parlare.** Adesso lui non riesce ad andarsene, e il panettiere aspetta.\n\nScegline uno. Non devi spiegarlo, e forse chi legge non saprà mai dell’affitto. Lo saprai tu, e così lei parlerà come una persona che ha altro da fare.\n\nServe soprattutto con chi ostacola il tuo protagonista. Dal suo punto di vista un ragazzo le ha venduto una chitarra, lei l’ha pagata e adesso lui la rivuole. Ha ragione. Due persone che hanno entrambe ragione ti daranno una scena migliore di un eroe e qualcuno di maleducato.\n\nUn cameriere che porta la minestra può limitarsi a portare la minestra. Tieni questo per chi cambia qualcosa."
  },
  {
   "heading": "Quanto devi sapere di un personaggio prima di scrivere?",
   "body": "Meno di quanto chiede la maggior parte dei questionari. Si può rispondere a cento domande sul colore preferito di qualcuno e sugli animali che aveva da piccolo, e non sapere ancora che cosa farebbe con un portafoglio trovato per strada.\n\nSe ti piace pianificare, per cominciare basta questo:\n\n- Che cosa vuole questa settimana?\n- Di che cosa ha paura?\n- In che cosa è bravo, e quando va storto?\n- Che cosa nasconde, e a chi?\n\nSe non ti piace pianificare, scrivi una pagina in cui il tuo personaggio vuole una cosa piccola e qualcuno gli dice di no. Quella pagina ti dirà più di un modulo. Dopo annota quello che hai scoperto, perché al capitolo sei non ricorderai se suo fratello è più grande o più piccolo. La guida su [come non far contraddire un personaggio](/guides/characters/keeping-a-character-consistent) mostra un modo per farlo.\n\nIn entrambi i casi, prima o poi il tuo personaggio ti farà cambiare idea. Hai previsto che Milo confessi, e lui apre la bocca e dice un’altra bugia. Seguilo per una pagina e guarda. Il piano era un’ipotesi su qualcuno che non avevi ancora incontrato."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede un personaggio che vuole una cosa piccola e non può dirlo. Scrivi prima il tuo, se puoi. Potrebbe andare così.\n\n> “Si sieda pure lei al finestrino”, disse Edda. “Per me è lo stesso.”\n>\n> L’uomo ringraziò e si sedette. Tirò fuori un giornale e lo aprì davanti a tutto il vetro.\n>\n> Edda guardò il retro del giornale. Mancavano undici minuti al ponte. Lesse una pubblicità di sedie da giardino. La rilesse.\n>\n> “Scende tra poco?” chiese.\n>\n> “Al capolinea.”\n>\n> “Che bello”, disse Edda, e tirò fuori dalla borsa la macchina fotografica, e la rimise via.\n\n**Che cosa vuole?** Vedere qualcosa dal ponte e fotografarlo. Non lo dice mai.\n\n**Che cosa glielo impedisce?** La buona educazione. Il posto l’ha offerto lei, quindi a costarle è proprio la cosa bella che ha.\n\n**E noi che leggiamo?** Vorremmo strappargli il giornale di mano. Affezionarsi a un personaggio è questo, e sono bastate meno di cento parole.\n\nNon sappiamo che cosa ci sia al ponte. Se ti va di saperlo, quello è il capitolo uno."
  }
 ],
 "example": {
  "title": "Anna dai capelli rossi",
  "author": "L. M. Montgomery",
  "text": "Anna non smette mai di parlare, e questo fa parte del mestiere. Ogni discorsetto allegro ha dentro un piccolo fatto triste, come una borsa che non è pesante o una notte su un albero. Leggi nel capitolo due il tragitto dalla stazione alla fattoria e cerca quei fatti. Poi nota che cosa Matthew non dice, e quanto sai di lui quando arrivano.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Qualcuno che non può dirlo",
  "text": "Scegli una persona e dalle una cosa piccola da volere nei prossimi dieci minuti: un posto, una risposta, l’ultima fetta di torta. Poi decidi perché non può semplicemente chiederla.\n\nScrivi da 100 a 150 parole. Metti nella scena un’altra persona, che vuole qualcos’altro. Non nominare nemmeno un sentimento.\n\nQuando hai finito, fai leggere la scena a qualcuno e chiedi che cosa voleva il tuo personaggio. Se lo sa, ce l’hai fatta. Se non lo sa, aggiungi una cosa che il personaggio fa con le mani.\n\nPuoi cominciarla come nuova storia su {{productName}} e tenerla in bozza. Se ti accorgi che vuoi sapere che cosa succede dopo, il tuo personaggio c’è già.",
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
  "title": "Come creare un personaggio che resta, passo dopo passo",
  "description": "Come creare un personaggio: che cosa vuole, di che cosa ha bisogno, che cosa teme. Guarda un personaggio piatto diventare una scena, poi scrivi la tua.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como criar um personagem que importa
select pg_temp.publish_guide_translation('making-characters-people-care-about', 'pt', $json${
 "title": "Como criar um personagem que importa",
 "summary": "Dê a alguém um desejo, um medo e uma boa qualidade que traz problemas.",
 "subtitle": "Desmonte a Anne de Green Gables e depois construa um personagem, de uma lista sem graça a uma cena, com um desejo, uma necessidade e um segredo.",
 "area": "characters",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Para criar um personagem que importe, dê a ele algo que ele quer, algo de que tem medo e um motivo para não poder simplesmente pedir ajuda. A cor do cabelo e a comida preferida podem esperar. A gente começa a se importar quando alguém quer uma coisa e dá para ver o que ela pode custar.\n\nEle não precisa ser bonzinho. Seguimos mentirosos, covardes e exibidos terríveis por livros inteiros, desde que se entenda por que fazem o que fazem.\n\nAqui embaixo, um personagem vai de uma lista sem graça a uma cena. Pegue emprestado o que ajudar o seu. As pessoas do papel, como as de fora dele, nem sempre se formam na mesma ordem.",
 "steps": [
  {
   "heading": "Desmonte uma personagem famosa: Anne Shirley",
   "body": "Em [*Anne de Green Gables*](/s/anne-of-green-gables-agiggc), de L. M. Montgomery, um fazendeiro tímido chamado Matthew vai à estação buscar um menino órfão que vai ajudar na fazenda. No lugar dele espera uma menina de onze anos. Ela não sabe que houve um engano. Repare no que ela diz nos primeiros minutos.\n\n- **“Eu estava começando a ficar com medo de que o senhor não viesse me buscar.”** Ela conta seu medo a um desconhecido quase de imediato.\n- **“Eu ia seguir os trilhos até aquela cerejeira-brava enorme da curva e subir nela para passar a noite.”** Ela tinha um plano para o caso de ser esquecida. É um plano lindo e triste, porque uma criança só faz isso se acha que vai precisar dele.\n- **“Aqui dentro está tudo o que eu tenho no mundo, mas não pesa.”** Ela fala da bolsa. Parece alegre, e a parte triste a gente descobre por conta própria.\n- **“Eu nunca fui de ninguém, não de verdade.”** Aí está o que ela quer.\n\nNinguém nos disse que Anne é corajosa, sozinha ou cheia de imaginação. Nós descobrimos, e ao que a gente descobre a gente se apega.\n\nAgora olhe para Matthew. Ele sabe que a fazenda tinha pedido um menino e não consegue dizer isso. Agora nós também queremos uma coisa. Queremos que ele não conte."
  },
  {
   "heading": "Comece pelo que ele quer",
   "body": "É assim que muitos de nós fazem o primeiro personagem.\n\n> Milo tem 16 anos. É alto, de olhos castanhos. É gentil, um pouco tímido e adora música. Entrega pão de bicicleta antes da aula.\n\nVocê poderia passar por ele na rua e esquecê-lo. Cada palavra pode ser verdade, e nenhuma o faz agir. Então dê a ele um desejo, e que seja algo que daria para filmar.\n\n- *Milo quer ser feliz.* Não dá para ver, então não sabemos quando ele consegue.\n- *Milo quer ser músico.* Melhor, mas hoje não precisa acontecer nada.\n- *Milo quer comprar de volta, até sexta, o violão da vitrine da loja de usados.* Agora ele tem aonde ir, um preço a pagar e o tempo correndo contra.\n\nQuando tiver um desejo, pergunte por que precisa ser agora e por que precisa ser ele. As respostas costumam trazer a história junto. Por que sexta? Porque na sexta o irmão volta para casa. Por que Milo? Porque o violão é do irmão, e quem vendeu foi o Milo.\n\nUm desejo discreto também serve. Alguém pode passar uma história inteira tentando chegar ao fim de um jantar sem que lhe façam certa pergunta."
  },
  {
   "heading": "Querer e precisar não são a mesma coisa",
   "body": "O que um personagem quer é o que ele contaria a você. Aquilo de que ele precisa é o que preferia não ouvir. Muitas histórias moram no espaço entre os dois.\n\n- **Milo quer** o violão de volta na capa antes que o irmão abra a porta.\n- **Milo precisa** contar ao irmão o que fez.\n- **Ele tem medo** de que o irmão nunca mais confie nele.\n\nRepare no que o medo faz. Ele explica por que Milo corre pela cidade uma semana inteira quando uma frase sincera bastaria. Se você sabe do que alguém tem medo, sabe por qual porta essa pessoa vai continuar passando sem parar.\n\nO final também está ali. Milo pode recuperar o violão e nunca dizer nada, ou perdê-lo e contar a verdade, ou as duas coisas. São histórias diferentes, e você escolhe.\n\nSe você escreve no {{productName}}, cada personagem tem uma página no Story Atlas, o plano privado que acompanha cada história. Abra o grupo “Por dentro” e verá “O que quer”, “Do que precisa” e “Medo ou ferida”, um embaixo do outro. Preencha os dois primeiros e compare. Se disserem a mesma coisa, talvez seu personagem consiga o que quer com facilidade demais, e é bom saber disso antes do capítulo dez. Três linhas num caderno fazem o mesmo trabalho.\n\nAlguns personagens nunca descobrem do que precisam. Pode ser a versão mais triste, ou a mais engraçada."
  },
  {
   "heading": "Defeitos: uma boa qualidade que traz problemas",
   "body": "Talvez já tenham dito a você que um personagem precisa de um defeito. O conselho é bom, mas muitas vezes o resultado é uma pessoa simpática com um mau hábito colado por cima, como “desastrado”. Tente pelo outro lado. Pegue o que ele tem de melhor e pergunte quando isso dá errado.\n\nMilo não sabe dizer não. Veja como isso primeiro ajuda e depois custa caro.\n\n- Uma cliente idosa pede que ele suba quatro andares com as compras dela. Ele sobe, e ela conta para a rua toda que menino bom ele é.\n- O padeiro pede que ele faça mais uma rodada. Ele faz, e ganha um pouco mais para o violão.\n- Um amigo pede dinheiro emprestado, só até a semana que vem. É o dinheiro do violão, e é quarta-feira.\n\nÉ a mesma qualidade todas as vezes. Gostávamos dela nele, então não dá para ficar com raiva de verdade quando ela estraga tudo. A gente só quer gritar com a página.\n\nDá para fazer isso com quase tudo. Uma amiga leal mente pela pessoa errada. Alguém cuidadoso confere o mapa enquanto o último ônibus vai embora. A imaginação de Anne faz dela uma ótima companhia, e também a deixa sonhando tanto que a comida queima no forno.\n\nFunciona com gente difícil também. Pegue o pior dela e encontre o dia em que isso salva alguém."
  },
  {
   "heading": "De plano a vivo: um parágrafo reescrito",
   "body": "Agora ponha Milo numa cena. Esta versão conta tudo.\n\n> Milo parou em frente à loja. Estava com a consciência pesada porque tinha vendido o violão do irmão. Era um bom menino, mas tinha medo do que o irmão ia dizer. Entrou e perguntou à dona quanto custava o violão.\n\nTemos os fatos e nenhum motivo para chegar mais perto. Então tire o que ele sente e faça com que ele aja como agiria alguém que sente isso.\n\n> Milo encostou a bicicleta onde a dona não pudesse ver o nome da padaria.\n>\n> O violão continuava na vitrine. Alguém tinha limpado. O adesivo que o irmão tinha colado atrás, o da baleia, não estava mais lá.\n>\n> — Quanto custa aquele ali? — perguntou, como se houvesse vários.\n>\n> — Você devia saber — disse a dona. — Estava aqui quando eu comprei.\n\nEle esconde a bicicleta. Procura o adesivo. Finge que nunca esteve ali. Dá para ver que está com vergonha, e ninguém usou a palavra.\n\nOs detalhes também foram escolhidos. Olhos castanhos servem para qualquer um. O adesivo da baleia só pode ser deste violão e destes dois irmãos. Quando descrever alguém, procure o que não serviria para mais ninguém na história.\n\nUm simples “ele estava com vergonha” às vezes é exatamente o certo, por exemplo quando você precisa atravessar uma semana inteira numa linha. Você decide que momentos merecem a versão lenta."
  },
  {
   "heading": "Deixe que ele diga uma coisa e faça outra",
   "body": "As pessoas se contradizem, e é assim que a gente as reconhece. Alguém diz “estou bem” e lava a mesma xícara duas vezes. Alguém diz que tanto faz quem vai à festa e levanta os olhos cada vez que a porta se abre.\n\nDê ao seu personagem uma dessas brechas.\n\n- **O que ele diz:** “É só um violão.”\n- **O que ele faz:** toda manhã, vai para a escola pelo caminho mais longo, o que passa pela vitrine.\n\nQuem lê vê as duas coisas e acredita na segunda. Você não precisou explicar nada.\n\nUma surpresa funciona do mesmo jeito, se tiver raiz. Quando Anne chega, Marilla, a irmã de Matthew, pergunta de que uma menina serviria para eles na fazenda. Matthew, que quase nunca fala, responde: “Talvez a gente possa servir de alguma coisa para ela.” Ninguém esperava, e é a cara dele. Ele está calado há tanto tempo que não tínhamos notado o quanto pensava.\n\nEntão, quando seu personagem fizer algo inesperado, olhe para trás e procure um pequeno sinal antes. Se não houver, volte e ponha um. Todo mundo vai achar que você tinha planejado desde o começo."
  },
  {
   "heading": "Como deixar um personagem original",
   "body": "Personagens originais raramente vêm de um cabelo estranho, de um nome raro ou de um passado trágico. Vêm da segunda ou da terceira resposta, em vez da primeira. Pegue um tipo que todo mundo conhece e pergunte o que esperamos. Depois mude uma dessas coisas e descubra por que é assim.\n\n- **A professora rígida.** A gente imagina que ela odeia barulho. Na verdade, ela deixa a porta da sala aberta porque não suporta o silêncio. Desde quando?\n- **O palhaço da turma.** A gente imagina que ele quer atenção. Na verdade, só é engraçado quando a irmã pequena está por perto. O que ele está escondendo?\n- **O velho que nunca sai.** A gente imagina que ele é sozinho. Na verdade, recebe mais visitas do que qualquer pessoa da rua, sempre depois que escurece. Quem são elas?\n\nA pergunta no fim importa mais do que a virada. Uma virada sem motivo é uma fantasia de carnaval. Com um motivo, é uma pessoa.\n\nGente que você conhece pode ajudar. Pegue o jeito do seu tio de dobrar o jornal, a mania de uma amiga de responder antes de você terminar e uma risada ouvida no ônibus. Misture três pessoas em uma, mude o que entregaria quem são, e você tem alguém novo. É mais gentil do que pôr uma pessoa real na história, e deixa você à vontade para fazê-la se comportar mal."
  },
  {
   "heading": "Dê um motivo também aos personagens pequenos",
   "body": "A dona da loja só aparece em duas páginas da história de Milo. Ela poderia ser uma parede que diz o preço. Dê a ela um único desejo próprio, e a cena acorda.\n\n- **Ela quer vender o violão hoje**, porque o aluguel venceu. Agora Milo tem concorrência.\n- **Ela quer saber por que ele vendeu.** Agora ele tem que mentir, e mente mal.\n- **Ela quer alguém para conversar.** Agora ele não consegue ir embora, e o padeiro está esperando.\n\nEscolha um. Não precisa explicar, e talvez ninguém nunca fique sabendo do aluguel. Você vai saber, e por isso ela vai falar como alguém que tem mais o que fazer.\n\nIsso ajuda principalmente com quem fica no caminho do personagem principal. De onde ela está, um menino lhe vendeu um violão, ela pagou, e agora ele quer de volta. Ela tem razão. Duas pessoas que têm razão dão uma cena melhor do que um herói e alguém grosseiro.\n\nUm garçom que traz a sopa pode só trazer a sopa. Guarde isto para quem muda alguma coisa."
  },
  {
   "heading": "Quanto é preciso saber do personagem antes de escrever?",
   "body": "Menos do que a maioria dos questionários pede. Dá para responder a cem perguntas sobre a cor preferida e os bichos de infância de alguém e ainda não saber o que essa pessoa faria com uma carteira achada na rua.\n\nSe você gosta de planejar, isto basta para começar:\n\n- O que ele quer esta semana?\n- Do que ele tem medo?\n- No que ele é bom, e quando isso dá errado?\n- O que ele esconde, e de quem?\n\nSe não gosta de planejar, escreva uma página em que o personagem quer uma coisa pequena e alguém diz não. Essa página vai contar mais do que um formulário. Depois anote o que descobriu, porque no capítulo seis você não vai lembrar se o irmão é mais velho ou mais novo. O guia sobre [como manter um personagem coerente](/guides/characters/keeping-a-character-consistent) mostra um jeito de fazer isso.\n\nNos dois casos, em algum momento seu personagem vai fazer você mudar de ideia. Você planeja que Milo confesse, e ele abre a boca e conta outra mentira. Siga com ele por uma página e veja. O plano era um palpite sobre alguém que você ainda não conhecia."
  },
  {
   "heading": "Uma resposta possível ao exercício",
   "body": "O exercício abaixo pede um personagem que quer uma coisa pequena e não pode dizer. Escreva o seu primeiro, se puder. Poderia ficar assim.\n\n> — Pode ficar com a janela — disse Elisa. — Eu não me importo.\n>\n> O homem agradeceu e se sentou. Tirou um jornal e abriu na frente do vidro inteiro.\n>\n> Elisa olhou para o verso do jornal. Faltavam onze minutos para a ponte. Leu um anúncio de cadeiras de jardim. Leu de novo.\n>\n> — O senhor desce logo? — perguntou.\n>\n> — No ponto final.\n>\n> — Que bom — disse Elisa, e tirou a câmera da bolsa, e guardou de volta.\n\n**O que ela quer?** Ver alguma coisa da ponte e tirar uma foto. Ela nunca diz isso.\n\n**O que atrapalha?** A boa educação. Foi ela quem ofereceu o lugar, então o que lhe custa é justamente o que ela tem de bom.\n\n**E nós, que lemos?** Queremos arrancar o jornal das mãos dele. Importar-se com um personagem é isso, e levou menos de cem palavras.\n\nNão sabemos o que há na ponte. Se você quer saber, esse é o capítulo um."
  }
 ],
 "example": {
  "title": "Anne de Green Gables",
  "author": "L. M. Montgomery",
  "text": "Anne nunca para de falar, e isso faz parte da arte. Cada discurso alegre tem dentro um pequeno fato triste, como uma bolsa que não pesa ou uma noite numa árvore. Leia no capítulo dois o caminho da estação até a fazenda e procure esses fatos. Depois repare no que Matthew não diz, e no quanto você sabe dele quando chegam.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Alguém que não pode dizer",
  "text": "Escolha uma pessoa e dê a ela uma coisa pequena para querer nos próximos dez minutos: um lugar, uma resposta, o último pedaço de bolo. Depois decida por que ela não pode simplesmente pedir.\n\nEscreva de 100 a 150 palavras. Ponha na cena mais uma pessoa, que quer outra coisa. Não diga o nome de nenhum sentimento.\n\nQuando terminar, peça a alguém que leia e diga o que seu personagem queria. Se a pessoa souber, deu certo. Se não souber, acrescente uma coisa que o personagem faz com as mãos.\n\nVocê pode começar como uma história nova no {{productName}} e deixar em rascunho. Se perceber que quer saber o que acontece depois, já tem seu personagem.",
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
  "title": "Como criar um personagem que importa, passo a passo",
  "description": "Como criar um personagem: o que ele quer, do que precisa e do que tem medo. Veja um personagem plano virar uma cena e depois escreva a sua.",
  "hidden": false
 }
}$json$::jsonb);

/* ---------- 5. The short guide is taken down ---------- */

-- A published removal from today hides it (admin_remove_cms_entry() does the same); its earlier
-- versions stay, so staff can still restore one.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, is_removal, show_from,
   published_at)
select 'guide', live.entry_key, live.market_code, live.language_code, '{}'::jsonb, 'published', true,
  public.romania_today(), clock_timestamp()
from public.cms_live_versions('guide') as live
where live.entry_key = 'show-then-tell';

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.schedule_guide_text(text, text, date, jsonb);
drop function pg_temp.publish_guide_translation(text, text, jsonb);
