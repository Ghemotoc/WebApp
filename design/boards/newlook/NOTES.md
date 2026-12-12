# Website new look: board notes for the Builder
Every board on the canvas https://claude.ai/artifact/G3XiCQMhuaBTvpkKVnGKN2 (Version 33), in canvas order, with its address, the bundle that builds it, what changed from the live site and what each control does. The same notes sit beside each board on the canvas. Where a note and docs/decisions.md or a story disagree, the decision and the story win; note the mismatch in docs/board-fixes.md and in the pull request.
Handover doc: https://claude.ai/artifact/Gdg2wzYfxJ1TVhZbastvwJ

## Main · Start here: every page
- Bundle: NEWLOOK-0 (Boards into the repo and the rules)
- Canvas page: Start here

## A01-Home · Home, signed in
- Address: /
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Home and read
- Night copy: A01-Home-Night

**What changed**
- Copied from the agreed Home board (W2): the 48 px greeting, the sky New chapter block with the 140 px cover, What people are saying as two posts on Isabelline, and the side column with the yellow Writing card, Continue reading and the 300 × 100 advert.
- Later decision applied (approved idea 1, 4 Dec): the main button follows the reader. Lia is 93% through chapter 14, as on the story page (B01), so the sky block news is chapter 15 and the button reads Finish chapter 14, with the reading thread under it. The agreed board said Read it now.
- Fixed from the agreed board: Continue reading showed Lia’s own Under the Lift. It now shows The Last Tram Home, Poppy Season and Northern Lights.
- Kept from today’s Home, below the first screen: Since the last visit (three lines that open the right place), New from writers you follow, Because you read with its Why this row? line, Trending this week with its genre filter, Completed stories and Talk this week. One banner after the second row of stories, as the advert rule says.
- This week (approved 4 Dec): a week strip of writing days against the target Lia set in Settings, and a reading goal ring only she sees. Lia is 16, so no streak shows; from 18 a streak is optional, with two rest days a week, and never resets to zero.
- Writing right now (Robert, 4 Dec 09:18): the faces of members 18 and over who are writing, each a link to the profile, hidden when nobody writes, no opt-out. A face links only where the viewer may see that profile, never between people who blocked each other. On the lawyer list as a must-answer (legal basis); Claude advised a toggle.
- Drafts: the Writing card names the other two drafts under Keep writing; the full list stays on Write. Contests, the prompt and live sessions live on the Writers’ hub, and its card shows the prompt and the next closing contest.

**What it does**
- Where the logo goes for a member. The hero greets them by pen name and names the one next step: the main button opens the draft they last edited (Keep writing). With no draft it says Start a story.
- The hero's quiet line names what changed since the last visit (new comments, new followers, a new chapter from someone followed); each opens the right place.
- Writing month shows only in November and only for members who joined it; otherwise the card shows Continue reading only.
- Continue reading: up to 5 covers with a thin progress line; the arrows move one screenful on desktop and tablet, phones swipe and show 2.3 covers. Open library goes to the Library.
- Drafts lists the member's own unpublished work with its state first in bold (Draft, Scheduled, Private). Empty: the row is left out.
- Contests: open ones first, each with when it closes (the only coloured state is a deadline). Class contests show only to that class.
- One advert per row break: 970 × 90 on desktop, 728 × 90 on tablets, 320 × 100 on phones. No adverts for class-space-only accounts.
- New from writers you follow: newest first; empty when the member follows nobody, then the row offers New and rising writers instead.
- Trending this week (with its genre filter), Completed stories and New and rising writers are today's home rows and stay for members too; Follow works in place.
- Book rules (23 Nov):
- Writing month card: a streak shows only from 18, is private and opt-in, never says "Don't lose your streak", allows two rest days a week and never resets to zero (approved idea 6, 4 Dec).
- Continue reading shows "chapter 14 of 15" and, for a new chapter, the words New chapter in bold instead of a dot (Robert, 4 Dec).
- Loading: grey shapes of the rows, covers and comments after 300 ms, never a whole-page spinner.
- Tools for the next chapter (28 Nov 2026): three craft guides staff pick, then the next live session if any. "Guides" opens the Guides home (A11).

## A02-HomeVisitor · Home, signed out (the landing page)
- Address: /
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Home and read
- Night copy: A02-HomeVisitor-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Landing board (W1): the header, the 72 px two-colour title beside the sky panel with its paper passage and bookmark, the lilac faces strip, Everything a story needs with its four tabs and coloured bands, Why readers and writers stay, Before you join, Start in 3 steps and the plum footer.
- Order (Robert, canvas comment 4 Dec 12:52 UTC): the title and passage, the faces strip, Everything a story needs, Trending this week, Start in 3 steps, Completed stories, then Before you join. Why readers and writers stay, which Robert did not place, sits between Completed stories and Before you join. Start in 3 steps was last before (Robert’s answer this morning); this order replaces it.
- Everything a story needs opens with Write pressed and its yellow band spread across the page, as on the earlier landing; the tabs read Write, Read, Together, Classes, and one part is always open. This replaces the 08:26 rule that nothing shows until pressed. Write holds the real editor made small, with Title and Start writing and nothing pre-written; in Play the fields take typing.
- Which story is this? becomes a guess (Robert, canvas comment 4 Dec 12:53 UTC; approved idea 3): pressing it opens three titles, A, B and C. A right pick gets a tick and Right: it is Little Women by Louisa May Alcott, chapter 1; a wrong pick gets a cross, the right title lights up sky blue with a tick, and the line says Not this one. Both end with Read from here. Nothing is scored, timed or kept, since visitors are not tracked. Passages and the two wrong titles come only from stories rated Everyone, from the first chapters, and a member’s passage shows only once the writer agreed (proposal, like the home comment picks). Another passage moves on, and the reader’s note beside the panel changes with it. Live in Play.
- Trending this week and Completed stories (Robert, 4 Dec 08:58): six covers each with View 54 and View 31.
- Before you join stays on the page (Robert, 4 Dec 11:09) with the 8 answers Robert approved in the legal check of the FAQ (Versions for today), each opening on its own. Where the text comes from (proposal): the CMS question rows (S1-E11-12) per market and language, and FAQPage JSON-LD from the same rows, word for word.
- Faces strip: members 18 and over writing right now, each face a link to the profile, hidden when nobody writes (Robert, 4 Dec 09:18). No adverts on the landing page.
- Copy fixes: Write at your own pace becomes Write in a calm editor (interface copy has no possessives). The note under the buttons and step 1 say 18 or over for now, from 13 once the age check is ready, to match the questions. The Classes band adds that class spaces never show adverts.

**What it does**
- The landing page for visitors, in Robert’s order (4 Dec 12:52 UTC): the title and passage, the faces strip, Everything a story needs, Trending this week, Start in 3 steps, Completed stories, Why readers and writers stay, Before you join, then the footer. No adverts anywhere on this page.
- Top bar: the logo, the Read, Write, Together and Classes menus, Help, the language button (English; EN under 1,200 px), Log in and Join free.
- Hero: the two-line title, the lead, Join free and Start reading, and the note “No card needed. 18 or over for now, from 13 once the age check is ready.” Beside it the sky panel holds a passage on paper, Which story is this? and Another passage.
- Which story is this? (live in Play): pressing it opens three titles, A, B and C. A right pick gets a tick and “Right: it is …”; a wrong pick gets a cross, the right title lights up sky blue with a tick and the line says “Not this one. It is …”. Both end with Read from here. Nothing is scored, timed or kept, since visitors are not tracked. Passages and the two wrong titles come only from stories rated for everyone, from first chapters; a member’s passage shows only once the writer agreed (proposal). Another passage moves on, and the reader’s note beside the panel changes with it.
- Faces strip: members 18 and over writing right now, each face a link to the profile, with the count and the facts line; hidden when nobody is writing. Faces never shrink (round, 44 px, 12 px overlap); the words beside them wrap instead.
- Everything a story needs (live in Play): four tabs, Write, Read, Together and Classes. Write is pressed on arrival and one part is always open, its colour band across the page. Write holds the real editor made small (Prose, Poem, Play, Aa, a chapter title, the story text and a word count), with nothing pre-written; Keep it: join free saves nothing until the visitor joins. Each part ends with its own link: Explore writing, Start reading, See Together, For teachers.
- Trending this week and Completed stories: six covers each, with View 54 and View 31 to the full lists. Only stories rated for everyone and 13+ show to visitors.
- Start in 3 steps: Join free, Pick what to love, Read or write chapter one, then Join free.
- Why readers and writers stay: Classics, free and complete; Kind notes, by the paragraph; Made for classes; each with its link.
- Before you join (live in Play): the 8 answers Robert approved, each opening and closing on its own, with hello@ghemotoc.tech, More questions in Help and Report something without an account beside them. The text comes from the CMS question rows per market and language, and the FAQPage JSON-LD from the same rows, word for word (proposal).
- Staff can hide a band from the website editor; an empty band disappears.
- The footer is the same for visitors and members; Report a problem is always there.

## A03-WritersHub · Writers’ hub
- Address: /hub
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Home and read

**What changed**
- Derived from the agreed Home board (W2), its closest agreed board: the same 1fr / 400 px grid, the sky block (here the prompt of the week), posts on Isabelline (contests), the yellow Writing card with Keep writing in plum, then quiet bordered cards in the side column.
- Write from this prompt is the one main button. Under it, Last Sunday’s shelf (approved 4 Dec): the best three from last week’s prompt.
- Contests: the open one first, its deadline the only coloured words, with the next three beside it. One banner after the contests, then the 7-day learning path, the guides, live sessions with Remind me, and calls for submissions.
- Side column: the Writing card, Writing days (approved 4 Dec: the week strip, the member’s own target, the writing month bar; Lia is 16, so no streak), this week’s numbers, Milestones this month (text marks only, approved 4 Dec), Writer of the week, Tools and a box advert.
- Last Sunday’s shelf is words only (Robert, canvas comment 4 Dec 12:54 UTC): the title, the writer, likes and reads for each of the three, no covers. The same rule holds for every small list on the canvas.

**What it does**
- Opened from Write and from Home's writing tools: everything for the next chapter in one place. Start writing opens the editor on the last draft, or New story when there is none.
- The open contest leads; Enter the contest asks which story to enter (only the member's own, rated for the contest's age).
- Prompt of the week: one quote card that stands out (Robert 28 Nov 2026): box colour with its edge, big violet opening quote mark, small violet "Prompt of the week" label, the prompt in large Literata italic (32 px desktop, 28 tablet, 24 phone), the metaline, then Write from this prompt as the main button (opens the editor with the prompt attached) and Another prompt, which swaps it in place without leaving the page.
- The 7-day path is seven columns, Day 1 to Day 7 (Robert 20 Nov 17:36): done days show a tick, today is outlined in plum, later days are quiet; phones swipe the columns sideways. The path remembers the day reached; Continue opens that lesson.
- Live sessions: Remind me turns into Reminder set and sends a notification 30 minutes before; it works for signed-in members only.
- Class contests show only to members of that class. Paid calls say Paid in bold; nothing here is an advert.
- Desktop: two columns (the main tools left, writer of the week, the advert box and the numbers right). Tablets and phones: one column, the advert after the guides.
- Top bar: signed in, the first link reads Hub and opens this page (/hub); the logo opens Home (/) (Robert, 25 Nov 2026).
- Writing guides (28 Nov 2026): four craft guides (CMS kind "guide", never help pages) as rows: title, area · Guide · minutes. "Guides" opens the Guides home (A11).

## A04-Read · Read
- Address: /discover
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read
- Night copy: A04-Read-Night

**What changed**
- Derived from the agreed Home board (W2), its closest agreed board: the 1fr / 400 px columns, the 48 px title, rows of five covers with View N and the row arrows, quiet bordered cards at the side.
- Featured this week is the sky block, with the small staff-pick ribbon on its cover and Read the story as the one main button. Arrows and 1 of 3, no timer: whether it moves by itself is still open.
- No dots on covers (Robert, canvas comment 4 Dec 13:32 UTC): New from writers you follow says it in bold words at the start of the line, New chapter 22 · 5 hours ago, New poem · 2 hours ago.
- No genre chip bar on Read (Robert): genres are shelves of their own, each with View to its genre page. Popular keeps its Popular in drop-down beside the heading.
- Rows in this order: New from writers you follow, Because you read with its Why this row? line, banner, Popular, Classics, banner, New and rising writers, Mystery, Poetry, then That’s every shelf. A banner after every two rows of stories, never inside a row.
- Side column: the yellow Writing card from Home, Continue reading with its 96 px covers, Writers to follow this week as faces and words, and a box advert.

**What it does**
- Read keeps today's Discover: the featured carousel, then rows. No genre chip bar (Robert's pick); genres and tags open from a story's labels and from search.
- Featured carousel: one slide at a time, moving on by itself every 8 seconds; Pause slideshow stops it and turns into Play slideshow; the arrows and the four slide buttons move by hand. It never moves for readers who turn off motion.
- Read the story opens the story page; Add to library opens Add to a bookshelf (signed out: Log in to save).
- Rows show 5 covers on desktop, 4 on tablets and 2.3 on phones, with arrows on desktop and tablet and no fade. See the list opens the full list.
- Continue reading and Draft only show when there is one. An advert banner follows every two rows of stories (Robert 20 Nov 17:40); none inside a story, never in class spaces.
- The hero has two halves (Robert 20 Nov 17:37): the featured carousel on the left and one Writers card on the right, with To follow this week and New and rising writers together (Follow turns into Following, pressed). Tablets and phones put the Writers card under the carousel.
- Adverts: a 728 × 90 banner after the first row, a responsive box in the side column (phones: 320 × 100). Never in class spaces or on stories labelled Erotica, and none for Premium or ad-free readers (Robert, 27 Nov and 2 Dec).
- Visitors see the same page without Continue reading, Draft and Follow; stories above 13+ never show to them or to younger readers.
- Kept from today's Discover: the intro with How ranking works, the cards (Continue reading, Draft, Start a new story), Because you read … with Why am I seeing this?, Popular with its Popular in country choice (too few stories in a country: a note says it shows the overall ranking), Classics, Writers to follow this week, and one row per category staff turn on.
- Staff choose the order of the rows in Website settings, Read mix; the first row is followed by the advert and Because you read.
- Book rules (23 Nov):
- Loading: grey shapes of the rows, covers and comments after 300 ms, never a whole-page spinner.

## A18-Classics · Read: classics
- Address: /ro/ro/read/classics
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read
- Night copy: A18-Classics-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Classics board (W10) as it is: the plum band with 1,084 books, free and complete and its line on sources and licences, the passage on paper with the raspberry bookmark, the Romanian, English and World, translated buttons (Romanian pressed in plum), then Romanian classics in a row of six with View 312.
- The passage is a random classic each visit (Robert, 3 Dec 15:27 UTC). Another passage shows the next one, Read from here opens the reader at that line. The Eminescu line now matches the source word for word: Mă cunoșteau vecinii toți.
- Below the agreed first screen: Poems, a banner, Plays, Short and complete, then How a classic gets here in three steps, the same block as Start in 3 steps on the landing page. Every row keeps View N and its arrows; a banner after every two rows, never inside one.
- Every book on the board meets the classics rule (the writer died in 1955 or earlier, published before 1931). Ion keeps the cover it has everywhere else on this canvas.
- Classics were the one agreed board with no page on this canvas until now; Read links its Classics row here.

**What it does**
- Opened from Read (the Classics row and its View 1,084), from the landing page and from the classics links on story pages.
- The language buttons filter every row: Romanian shows Romanian editions, English the English ones, World, translated the translations credited on each book.
- Another passage swaps the passage card; Read from here opens the reader at that line of the book.
- Search the classics opens Search with Classics already chosen.

## A05-ReadList · Read: a full list
- Address: /discover/all/:listKind
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- Same columns as Read. Covers in whole rows of five with the rank before each title, so a banner can sit after every two rows, never between results in a row.
- Filter and sort stays one quiet button; the line beside it says what is applied. Show 20 more instead of endless scrolling.
- Side column: other lists in words and a box advert.

**What it does**
- Adverts (Robert 20 Nov 17:41): a banner follows every two rows of stories, always; never in class spaces or on stories labelled Erotica, never inside a story; none for Premium or ad-free readers (Robert, 27 Nov and 2 Dec).
- Opened from See the list on any row of Read or Home (Most read this week, Trending, New writers, Classics). The title and the line under it name the list.
- Filter and sort opens one panel, as on a shop: a sort order, then Ongoing, Completed or Both, language, rating up to the reader's age, length, and content labels to leave out.
- Covers in a grid: 5 across on desktop, 4 on tablets, 2 on phones; Show 20 more adds the next twenty below without moving the page.
- An advert after every 20 stories. Empty after filters: Nothing matches these filters, with Clear filters.

## A06-ReadGenre · Read: a genre
- Address: /discover/c/:categorySlug
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- Same columns as Read. Follow Fantasy is a quiet button under the description; tags are rounded rectangles, never pills.
- Most read in Fantasy stays a shelf with its arrows; the full list is whole rows of five with a banner after every two rows.
- Side column: genres close to this one and writers in it, in words, then a box advert.

**What it does**
- Adverts (Robert 20 Nov 17:41): a banner follows every two rows of stories, always; never in class spaces or on stories labelled Erotica, never inside a story; none for Premium or ad-free readers (Robert, 27 Nov and 2 Dec).
- Opened from a story's genre label, the breadcrumb on a story page, search and Writers' hub. Fourteen genres, each with this page.
- Follow Fantasy adds the genre to the member's follows (Library, What you follow) and turns into Following.
- The tags under the title are the genre's most used tags, as plain underlined links (never pills); each opens its tag page.
- Most read in Fantasy is a row with arrows; the list below has one Filter and sort button; Sort and every filter open together, and the choices in force show beside it.
- Staff write the line under the title and the page's search description in Website content.

## A09-ReadTag · Read: a tag
- Address: /discover/t/:tag
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- The same frame as a genre: the tag, one line on what it means, Follow this tag, related tags, then whole rows of five with a banner after every two rows.
- Side column: the writers who use the tag most, in words, and a box advert.

**What it does**
- Adverts (Robert 20 Nov 17:41): a banner follows every two rows of stories, always; never in class spaces or on stories labelled Erotica, never inside a story; none for Premium or ad-free readers (Robert, 27 Nov and 2 Dec).
- Opened from any #tag on a story page, a genre page or search. Tags are plain underlined links with a hash, never pills.
- Follow this tag adds it to What you follow; new stories with it arrive in Notifications once a day at most.
- Related tags come from stories that share this one. Staff can merge, rename or hide tags (Staff, Tags).
- A tag nobody uses any more shows: No stories use #tag yet, with a link back to Read.

## A07-Search · Search
- Address: /search
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- Same columns as Read. Before typing: recent searches, trending tags and writers to try, nothing else.
- The search box is 56 px with its label for screen readers and a Search button; the four scopes sit under it as chips.
- Adverts as agreed: one banner under the chips and one box under Writers to try. None between results.

**What it does**
- Opened from the search button in the top bar (desktop) or the round search button beside the tab bar (tablets and phones).
- Adverts (Robert 20 Nov 17:42): no banner under the search field (Robert 20 Nov 17:44); one responsive advert under Writers to try that fills the whole column width.
- The field takes titles, pen names and #tags; results start after two letters and update as the member types, with Search for a full page of results.
- Stories, Writers, Together and Spaces choose what to search; one is always on.
- Recent searches are kept on this device only; each has × to remove it, and Clear removes them all.
- Ratings above the reader's age never show, in suggestions or results. Blocked members never show.

## A08-SearchResults · Search: results
- Address: /search/stories
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- The words that matched carry the yellow highlighter. Each result shows what decides a click: the writer, genre, reads, chapters and whether it is finished, then the first line of the blurb.
- Filters sit in the left column (sort, status, language, rating, length); the box advert sits under the filters, never between results.
- Results keep 96 px covers, the size Continue reading keeps; small lists elsewhere stay words only.
- Tabs for Stories, Writers, Together and Spaces with their counts; the selected tab is plum.

**What it does**
- Adverts (Robert 20 Nov 17:43): no banners between results, only on the bigger pages; on desktop one advert box sits under the filters.
- Results open in tabs: Stories, Writers, Together and Spaces, each with its count; the open tab is in the ink fill.
- Desktop: an advert box sits under the filters (Robert 20 Nov 17:42). The filters stay in a column on the left and apply at once. Tablets and phones: Filter and sort · 1 opens them in a sheet, with the number of filters on.
- Each result shows the cover, the title, the pen name, reads, chapters and when it last changed, and the blurb; the whole row opens the story.
- × clears the field and puts the focus back in it. No results: No stories match “salt”, with three suggestions and Clear filters.
- Writers tab: avatar, pen name, what they write, Follow. Together tab: threads with their forum and replies. Spaces tab: the space circle, members and who can post.

## A10-Landing · Campaign landing page (made in the staff page builder)
- Address: /c/:slug
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Home and read

**What changed**
- Built from the agreed Landing board’s blocks (W1): the hero with Join free as the main button, the yellow live count where the landing has its passage, Start in 3 steps on lilac, a shelf, then Before you start as questions.
- Copy says writing days instead of weekly badges, to match the approved writing days idea. The page builder keeps the same blocks, so staff can make the next campaign without a designer.

**What it does**
- A page staff build in Website content, Landing pages: a hero, steps, a row of stories and questions, in each language the campaign runs in.
- Join for free opens Sign up with the campaign remembered, so the member lands in writing month after joining. Members who are signed in see Join writing month instead.
- The live count updates every minute and rounds to one decimal (21.6M).
- A campaign that has ended keeps its page with Ended on 30 November and the results, and its buttons go to Read.

## A11-Guides · Writing guides
- Address: /<country>/<language>/guides (e.g. /ro/en/guides). Public, indexable, in the sitemap.
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- Derived from the Writers’ hub: the 48 px title and lede, then Start here as two colour cards (sky and yellow, from the agreed palette) and the six areas as Isabelline cards with a line icon, one line and the number of guides.
- Free to read, no account needed; the page opens from the hub, the footer and Help.

**What it does**
- Heading and one intro line, then "Start here": three guides staff pick, as bigger cards with their area.
- Then the six areas in staff’s order (Start; Characters; Scenes and structure; Serial writing; Poems, plays, non-fiction; Edit and share). Each: heading, one line, "N guides" at the right opens the area page (A12), then its guides as cards: title, one-line answer, "Guide · 5 min" (minutes from the text at 200 words a minute).
- Cards are links to the guide (A13). Four across on desktop, two on tablet, one on phone.
- Only entries of the CMS kind "guide" show here; help pages never do. An area with no published guide is left out.
- Signed out it looks the same with the signed-out top bar; nothing on the page needs an account.

## A12-GuideArea · Guide area
- Address: /<country>/<language>/guides/<area>, e.g. /ro/en/guides/characters. Public, in the sitemap.
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- The suggested order is drawn with the plum numbered circles of Start in 3 steps (agreed landing), so the reading path is obvious.
- Each guide is a row of words: title, one line, part and minutes. Other areas follow as tags.

**What it does**
- Breadcrumb Guides › area, heading, the area’s line and how many guides it has.
- Every published guide in the area as rows, in staff’s order: title (opens the guide), one-line answer, then level (First steps or Going further), Guide, minutes.
- "Other areas" chips open the other five areas.

## A13-Guide · A guide
- Address: /<country>/<language>/guides/<area>/<guide>, e.g. /ro/en/guides/start/how-to-start-a-story. Older /guides/<guide> and /help/first-story-… addresses send a 301 here.
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- Text at 18 px on 30 in a 66-character measure; the five steps get yellow number marks, the band colour of the agreed boards.
- The classic example is words only, with Read the first chapter: no small cover beside its own title.
- Try it is the sky block with Start a draft as the one main button. In this guide sits beside the text, with a box advert under it.

**What it does**
- Breadcrumb Guides › area › guide (also BreadcrumbList data). Heading = the guide title; under it the one-line answer in the reading font.
- Byline: the author, the team member who created the guide (Robert on the first guides, Robert 28 Nov 2026), linking to the author page (A15); no reviewer name shown for now; the last updated date and the reading time. Article structured data uses the same names and dates.
- Body in the long reading type: intro, then numbered steps. A "Classic example" box links a public-domain book in the library (the story page) and "Read the first chapter" opens the reader.
- Try it: the exercise, then "Start a draft" (main button), which opens a new private draft with the exercise text at the top. Counted as guide_exercise_started (daily totals, no personal data).
- Next: two related guides staff picked, as cards. Then a small "Something wrong in this guide?" link to the report form, with the guide named.
- No ads on guide pages for now.

## A14-GuideVisitor · A guide, signed out
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- The same guide for visitors with the visitor bar: Join to try it replaces Start a draft, and a lilac band at the end invites them to write the next chapter here.

**What it does**
- Same address and content as the signed-in guide (A13); search engines see this version.
- Signed-out top bar: Read, Write, Together and Classes as menus, Help, the language, Log in and Join free.
- Try it: the button reads "Join to try it" and opens sign-up; after joining, the new draft opens with the exercise (counted as guide_signup_started).
- At the foot, after Next: a plum sign-up band (Robert, 28 Nov 2026): "Write the next chapter here", "Write, publish and get feedback from readers. Free from 13." and "Join". While the waitlist is on, the button reads "Join the waitlist". Members never see the band.

## A15-GuideAuthor · Guide author
- Address: /<country>/<language>/guides/authors/<name>. Public, in the sitemap (Google asks for author pages).
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Home and read

**What changed**
- From the agreed profile board (W5): the name in large type on the sky band with a 144 px initial, the line under it and the numbers.
- No photo is needed and the team never uses a generated one. Guides follow as equal cards.

**What it does**
- Name as the person chooses to be credited, role and a short line on what they edit, then a few lines on their writing.
- Their guides as cards. Initials stand in for a photo; no photo is required and never a generated one.
- Only staff who agreed to be credited get a page; staff set it up in Staff › Website › Guides › Authors.

## A16-HomeHints · Home: tips for new members
- Address: / (Home), plus Read, story settings and Writing
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Home and read

**What changed**
- Home in the first two weeks (agreed Home, W2): the usual greeting, then one Isabelline box of three tips with Hide these tips, above the usual rows.
- Hints in place are small plum cards with white text (text on a dark fill is pure white) and one quiet Got it, shown once beside the thing they explain.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Paty asked for genres, comment control and numbers, which all exist; she just did not find them. These tips point at them.
- Home shows a strip of three tips for the first two weeks after joining, under the greeting. Hide these tips folds it away for good.
- Hints in place: a small tip the first time a member opens Read, story settings and Writing numbers. Got it hides that tip for good; at most one tip per page.
- Tips are text only, never pop-ups over the page, and keyboard and screen readers reach them in reading order (role note).
- Open for Robert: should visitors on the landing page (A10) get the same three points?

## B01-Story · Story page
- Address: /s/:storySlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Night copy: B01-Story-Night

**What changed**
- Copied from the agreed Story board (canvas 4h8H9jwBvRGf6BE8dSErty): the lilac band with the big cover, the facts, the 72 px title, the writer row, the numbers on the left, the blurb, the most talked-about line and the chapter list on the right.
- Decisions since, applied: the main button follows the reader (approved idea 1). Lia is 93% through chapter 14, so it reads Continue chapter 14, with a thin reading thread under it (the agreed board said Read chapter 1 while the list showed chapters read).
- The jump from chapter 2 to 13 now says what it hides: Chapters 3 to 12 · Read · Show 10, the same fold the classics use for missing parts.
- Young Adult keeps its i with the meaning: for readers 13 and over, peril and strong feelings, no explicit scenes (ratings Everyone, Young Adult, Adult).
- Below the agreed first screen, in the same three columns: tags and ranks on the left; Shared by the writer (Story Atlas) and Labels from the writer in the middle; the writer, First readers (approved idea 8) and the box advert on the right. Then More by inkwolf and Stories like this, with Why am I seeing this?
- Small windows (break test, 4 Dec, drawn on Q02 at 1,024 px): under 1,200 px the cover sits beside the title with the buttons under it, the numbers beside the blurb with the chapters under it, and the lower sections two across. A title over 40 characters steps down to 56 px, over 70 to 44 px, at every width.
- Footer (quality check, 4 Dec): the story’s sentence for search engines and people, as the live site writes it (Read for free The Salt Mine Choir, a mystery story by inkwolf, on ghemotoc.) and the blurb, in their own band at the top of the footer: 66 characters a line, then 40 px to a full-width hairline and 40 px to the links. Every story page and reader has it.

**What it does**
- The one main button picks up where the reader stopped (Continue); a new reader sees Start reading, a finished one Read again.
- Follow (Following, pressed) brings a notification for each new chapter. Add to library opens Add to a bookshelf; once saved it says In library. Like counts once per member. Share opens the device's share sheet, or Copy link on desktop.
- The state opens the facts line in bold (Ongoing or Completed). “of 15” and “Last chapter …” show only once the writer has marked a chapter as the last.
- Chapters: Reading marks where the reader is, New marks chapters since their last visit. Phones show the first 4 and the last 3, with Show chapters 5 to 12.
- Shared by the writer shows only when the writer shares parts of their Story Atlas; each opens the Atlas preview.
- The language shows only here on the story page for single-language stories; stories in two or more languages get a Read in choice (see Story page in two languages).
- Rated above the reader's age, or 18+ for visitors: the page is not shown; they see This story isn't available to you, with Read instead.
- Report this story opens the report form with the story filled in. Visitors see Log in to follow, like or save.
- Kept from today's page: where the story ranks in its tags (#3 in mystery, out of 412 stories) and its place in its genre, the writer's writing rank, More by the writer and Stories like this, each with Why am I seeing this?
- Once a reader finishes the last chapter, Tell the writer you finished it appears beside the main button (the writer sees the name, no message). A reader coming back mid-chapter gets You are here, 72% through chapter 14, Go back to that place.
- Book rules (23 Nov):
- Follow and Add to library change on screen within 100 ms; if the server says no, they switch back with a short note.
- 29 Nov 2026: a book of poems with a poem rated above the reader's age keeps the book and leaves that poem out, see B19 (for Robert's approval).
- 30 Nov 2026: a book in a series says “Book 2 of The Salt Mine books”, linking to the series page (B20) (for Robert’s approval).
- 30 Nov 2026: a book in a series says “Book 2 of The Salt Mine books”, linking to the series page (B20).
- 1 Dec 2026: a classic we only partly have lists its missing parts greyed out, see B21 (for Robert’s approval).

## B02-Reader · Reader
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Night copy: B02-Reader-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Reader board: the lilac reader bar (‹ Story, the place, Aa, Contents, Report), the raspberry progress line, the 720 px text in Literata 20/34 with each paragraph’s note count, the yellow highlighter, the notes panel and the end row.
- Robert’s comment of 4 Dec applied: two thin 160 × 600 adverts sit at the sides of the text, labelled Advertisement · Not based on what you read, and stay in view while scrolling. The box advert in a side column is gone. Opening the notes puts them in the right advert’s place (B03).
- Chapter 15 is the newest, so the end row keeps the agreed Next chapter on Friday, and Liked · 640 shows Lia’s like. Under the row: how many notes and comments the chapter has and how many readers reached the end (approved idea 2; shown from 20 readers, never who).
- On the website, below the agreed first screen, in the text column: the 728 × 90 advert, the chapter dots, About this story (story and writer, at the end of every chapter since 27 Nov) and the chapter comments with their order, spoilers, reactions, Reply, Downvote and Report.
- Live in Play: the 12 on paragraph 2 opens its notes (beside the text), Aa opens the settings bar, Liked toggles, Show spoiler works.

**What it does**
- Live in Play: a paragraph's count opens its notes beside the text, in the right advert's place; Aa opens the reading settings as a second bar under the reader bar; Liked toggles; Show spoiler works. Each closes with × or by pressing it again.
- Nothing opens on page load. The paragraph whose notes are open gets a faint tint; focus moves into the notes and returns to the count when they close.
- The site's top bar stays. Under it sits the lilac reader bar: ‹ Story, the place (Chapter 14 of 15 · 3 min left), Aa, Contents and Report, with the raspberry progress line under it.
- The text is one 720 px column in Literata 20/34. Each paragraph's note count sits in the right margin (a 44 px target), never inside the text; noted words carry the yellow highlighter.
- Adverts: a thin 160 × 600 at each side from 1,200 px, one on the right from 1,000 to 1,199 px and none under that (B18). Each is labelled Advertisement · Not based on what you read, stays in view while scrolling and never covers the text.
- Under the text: the end row (B05), the counts, the 728 × 90 advert, the chapter dots, About this story (story and writer) and the chapter comments. The reader has no side column.
- Text size, typeface and paper come from Aa and are saved on every device, with the place in the chapter.
- Kept from today's reader: Contents in the bar (the chapter list in a panel, the current chapter marked, the missing parts of a partial classic as in B22), You stopped 93% of the way through this chapter with Go back there, poems numbered by stanza, a link to a passage highlighted, and Shared with you · chapter 14 of 15 when someone shared it.
- Book rules (23 Nov):
- The reader opens where the reader stopped, with the last text size, font and paper they chose.

## B03-ReaderComments · Reader: notes on a paragraph open
- Address: /s/:storySlug/:chapterCode/:spot
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Night copy: B03-ReaderComments-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Reader board as drawn: paragraph 2’s count turns raspberry, its first words take the yellow highlighter, and the 12 notes open in the right advert’s place: the quote, bookfox, inkwolf’s answer as the writer (raspberry, on the right), corbu, then Add a note with 26 / 500 and Post note.
- Each note keeps Reply, its likes and Report; the writer’s answer has none of them. A raspberry dot on a count means the writer answered there (approved idea 10).
- Live in Play: × or the count closes the notes, and the right advert comes back.

**What it does**
- The address with :spot opens the chapter scrolled to that paragraph with its notes open (a link from a notification or a share).
- The notes open beside the text, in the right advert's place, and the advert comes back when they close. In a window under 1,000 px they open over the text from the right.
- The head has no title and no count: the paragraph's first words in Literata italic, then ×.
- Each note: face, name and time, then Reply, its likes and Report (Downvote under More). The writer's answer is marked Writer in bold, in raspberry, and has none of them.
- Add a note is a field with its count (26 / 500) and Post note, the one main button in the panel. Under-16s can add notes but never message.
- A raspberry mark on a paragraph's count means the writer answered there (approved idea 10); screen readers and the tooltip say The writer answered.
- Escape or × closes the notes and returns the focus to the paragraph's count.
- Book rules (23 Nov):
- Like answers within 100 ms. Deleting one's own note shows "Removed. Undo" for 8 seconds instead of a confirm.
- Loading: grey shapes of the notes after 300 ms, never a whole-page spinner.

## B04-ReaderSettings · Reader: reading settings (Aa) open
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Robert’s comment of 4 Dec applied: Aa opens a second bar under the reader bar, across the page, never a table at the side. The text stays where it was.
- Every setting the live reader has: text size, typeface (Literata, Inter, OpenDyslexic, Atkinson), paper (White, Sepia, Grey, Black) and Night mode; More options adds line spacing, line width, time left, night by the clock, the reading ruler and the device’s text size. Each change applies at once and is saved on every device.
- Paper: White by default, as on the agreed board; Sepia is the agreed warm paper (#fffbf2 on the live site). Side panel goes from the settings, because the reader has no side column now.
- Live in Play: More options, and × or Aa to close.

**What it does**
- Aa opens a second bar under the reader bar, across the page; the text stays where it was. Aa again or × closes it.
- In the bar: Text size, Typeface (Literata, Inter, OpenDyslexic, Atkinson Hyperlegible), Paper (White by default, Sepia, Grey and Black) and Night mode. More options adds line spacing, line width, time left (in the bar or on the page), night by the clock, the reading ruler and the device's text size.
- Every change applies at once to the open chapter and is remembered on the account, so it follows the reader to every device.
- Choices are segmented buttons with the chosen one in the ink fill; Night mode is a switch whose words say what it does.
- The reader has no side column now, so the old Side panel setting is gone.
- Book rules (23 Nov):
- Every setting here is remembered: in the account when signed in, in the browser when signed out.

## B05-ReaderEnd · Reader: the end of a chapter
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Continue chapter 14 on the story page opens the chapter where Lia stopped, so the board starts at the last paragraphs, with the progress line at 93%.
- The end of a chapter (approved idea 2): what comes next first, Next: chapter 15, The lamp room · New today · 12 min, then the agreed end row with Like and Chapter comments on the left and Next: chapter 15 as the one raspberry button on the right, then the counts.
- Then the 728 × 90 advert, the chapter dots (read chapters dark, this one raspberry), About this story and the comments for chapter 14, with a spoiler and the writer’s answer in raspberry.
- Live in Play: Like and Show spoiler.

**What it does**
- The end of the chapter (approved idea 2): what comes next first (Next: chapter 15, its title, New today · 12 min), then the end row with Like and Chapter comments on the left and Next: chapter 15, the one raspberry button, on the right. Under it the counts: notes and comments, and how many readers reached the end, shown from 20 readers and never who.
- At the end of the latest chapter out the line says That’s the latest chapter so far. While one is scheduled it says Next chapter Friday (Last chapter Friday when it is the marked one): today, tomorrow, the weekday up to 6 days ahead, then the date, in the viewer's own local time. A reader who has caught up sees You're up to date instead of more suggestions (approved idea 1).
- Like turns pressed and counts once.
- Then the 728 × 90 advert, the chapter dots (read chapters dark, this one raspberry), About this story and the chapter's comments with today's features: Newest or Oldest first, the field with Hide as a spoiler and a 2,000-character limit, reactions, Reply, Downvote, Report and Show more comments.
- Notes on paragraphs also show here with On paragraph 3; pressing it scrolls up to that paragraph with its notes open.
- A spoiler stays hidden behind Show spoiler. The writer's answers carry Writer in bold, in raspberry.
- Class points: in a class space with points on, a Give class points box appears above the comments (G05), and the chapter shows no adverts.
- Book rules (23 Nov):
- Like answers within 100 ms.

## B06-ReaderLast · Reader: the last chapter
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Book 1 of the series, Five Winters in Turda, chapter 9 of 9: the grandmother who kept the lamp list before Ana hands it over. It matches the series page (B20).
- The end line says That’s the end of the story, with Completed · 9 chapters · 18.6k words. The main button is Start book 2, because the series has a book 2 out; without one it reads More by inkwolf.
- What next says the story moves to Finished in the Library and shows book 2 with its state. Followers get one notification: inkwolf finished Five Winters in Turda. Book 2 is a line of words with its likes and reads, no cover (Robert, 4 Dec 12:54 UTC: small lists show the title, the writer, likes and reads).
- Then the advert, the dots ending on The end, About this story (Completed today) with Following, More by inkwolf (inkwolf’s own stories) and the comments.
- Live in Play: Like and Show spoiler.

**What it does**
- Shown when the writer turned on This is the last chapter while publishing or scheduling it. The story turns Completed the moment it goes live.
- The end says That’s the end of the story. (in place of That’s the latest chapter so far.) with Completed · 15 chapters; the main button becomes More by inkwolf. No Next in the chapter navigation.
- If the writer later unpublishes, deletes or moves this chapter, or publishes a later one, the mark clears and the story is Ongoing again.
- Followers get one notification: inkwolf finished The Salt Mine Choir.
- Book rules (23 Nov):
- At the end of a story, Follow the writer is offered (for under-18s too): the honest way to hear about the next story.

## B07-ReaderLanguage · Reader: Read in, the same chapter
- Address: /en/s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Read in sits in the reader bar before Aa, showing the language in use. Its menu lists each edition with its line (Translated by Ana Vlad, Original), the chosen one ticked.
- Picking Română switches the text in place, on the same chapter and paragraph, and is remembered for this story. Translated by shows only on classics; likes, saves and reads from both languages count on the one story.
- About this story shows the story only: a classic has no writer to follow.
- Live in Play: open the menu and pick a language.

**What it does**
- Only for stories in two or more languages. Read in: English opens a small menu of editions; the chosen one has a check, the original says Original.
- Picking another language keeps the reader on the same chapter and the same paragraph, and is remembered for this story.
- Translated by shows only on classics (staff record the translator and the rights). A writer translates only their own story, so their editions carry no credit.
- Likes, saves and reads from every language add up on the one story.
- Book rules (23 Nov):
- Read in switches edition in place and keeps the chapter; the edition is remembered for this story.

## B08-ReaderMissing · Reader: a chapter not translated yet
- Address: /en/s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- The chapter’s place holds one lilac box that says it plainly: chapter 5 isn’t in English yet, and who has translated what so far.
- Read chapter 5 in Română is the one main button; ‹ Chapter 4 is quiet. The reader’s language stays English, so chapter 6 opens in English once it is translated.
- Following brings a notification when chapter 5 is out in English. The dots, About this story and the adverts keep their usual places, so the page still reads as the reader.

**What it does**
- Shown instead of the paper when a reader's language has no translation of this chapter yet.
- The main button reads the chapter in the original; Back to chapter 4 returns to the last translated one.
- The reader's language choice stays English, so chapter 6 opens in English once it is translated.

## B09-StoryLanguages · Story page in two languages
- Address: /en/s/:storySlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Story board: the same band, big cover, facts, title and chapter list. A classic has no writer account, so the author and translator sit where the writer row is, with no Follow.
- Read in sits right above Start reading in the button column, so the language is settled before reading starts. Start reading is the one main button.
- Chapters only in Română say so in words with a globe mark; they still open, in the original.
- About this edition keeps Source and Licence with links (the credit every classic carries) and One story, counted once.
- Everyone (not All ages) follows the copy rule and the ratings Everyone, Young Adult, Adult.

**What it does**
- A story with two or more language editions opens in the page's language and offers Read in; picking one switches the whole page and is remembered for this story.
- Chapters not yet in the chosen language say Română only for now and open in the original.
- About this edition: the original language, this edition, the other editions, and the rights. Translated by shows only on classics.
- Single-language stories show their language only in Labels on the story page, never a picker.

## B10-CommentsPaused · Reader: new comments paused
- Address: /s/:storySlug/:chapterCode (comments paused)
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- One lilac line replaces the comment field: New comments are paused until Saturday 12 December, 18:40, in the reader’s own time.
- Reply goes, because a reply is a new comment; reactions, Downvote and Report stay. Paragraph counts still open their notes for reading.
- Chapter 6, The photo board, has its own text and comments: twenty-nine singers in the photo, and a boy at the back.

**What it does**
- When the writer pauses new comments, the comment field is replaced by one plain line: New comments are paused until Saturday 21 November, 18:40. The time is always the viewer's own local time. No box, no icon.
- Reply is hidden (a reply is a new comment); Like, reactions, Report and More stay. Paragraph counts still open the comments for reading, with the same line at the foot of the panel or sheet.
- The writer sees the same line followed by Resume now, which ends the pause at once.
- Comments open again by themselves at the end time; the writer gets one quiet in-app note: New comments are open again on The Girl Who Fixed Radios.

## B11-ReaderCountry · Not available in this country
- Address: /s/:storySlug (hidden in the reader's country)
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- In the agreed chrome: the lilac bar.
- Plain words with the reason in one line (a classic still under copyright in some countries), no apology filler.
- Go to the home page is the one main button; Search stories is quiet.

**What it does**
- Shown instead of the story page, a chapter, a share link or a search result when the writer (or, for classics, staff) hides the story in the country the reader is connecting from. It gives no reason and no author or story name.
- The story is also gone from shelves, search, See all, profiles, the Library and share previews of readers in that country. If a reader travels into that country it becomes unavailable; when they leave, it comes back. The current connection country decides.
- Nothing tells the writer or a reader it happened: no notice, no count by country in the writer's numbers.
- Classics use the same page; staff set the countries on the classic's details (Classics).

## B12-ReaderSelect · Reader: select words, then Add a note or Quote card
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- One way to add a note everywhere, in prose and poems: select a word, a line or a few lines. Website: the plum bar sits just above where the selection starts, with Add a note and Quote card (approved idea 11). Copy and Share stay the browser’s own.
- Notes on words use the agreed notes panel, in the right advert’s place: the stanza, its count, the chosen words in yellow, the field and Post note. Quote card shows the card, three colours, Save picture and Share.
- Selecting is off where notes are off: comments paused (B10), signed out (Add a note asks to log in) or notes turned off by the writer. The counts stay.
- Live in Play: Add a note and Quote card.

**What it does**
- One way to add a note everywhere, in poems and prose: select a word, a line or a few lines in a poem, a phrase or a sentence in prose.
- A small plum bar appears just above where the selection starts, 150 ms after the mouse is let go so it never flickers while dragging: Add a note and Quote card (approved idea 11). Copy and Share stay the browser's own. Clicking outside, Escape or clearing the selection hides it.
- Add a note opens the notes for those words in the right advert's place, with the chosen words in yellow as the head and the field focused.
- Quote card shows the card with the words, the title and the writer's name, three colours, Save picture and Share.
- The count in the right margin stays: it still opens every note on the stanza or paragraph, and a reader can still add a note on the whole of it from there.
- Selecting is off where notes are off: comments paused (B10), signed out (Add a note asks to log in) or notes turned off by the writer. The counts stay.

## B13-ReaderPartComments · Reader: notes on part of a stanza
- Address: /s/:storySlug/:chapterCode/:spot (:spot names a stanza or paragraph, and optionally a part of it)
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- One notes panel per stanza, in the agreed notes look, grouped in text order: notes on the whole stanza first, then one group under each underlined part. The count in the margin is the total (5).
- Opened from the underlined words, so their group is tinted and their quote turns yellow; the field reads Add a note on those words, with Whole stanza instead.
- Underlined words carry no count of their own, so the margin stays calm. A group with no notes left disappears with its underline.
- Live in Play: × closes the panel and the stanza’s count opens it again.

**What it does**
- ONE PANEL PER STANZA (or paragraph). The margin count and the underlined words open the same panel; there is never a second list.
- Inside, comments are grouped in text order: comments on the whole stanza first (no heading), then one group per underlined part, headed by its words in small italic with a thin bar in the theme colour.
- The margin count opens the panel from the top (5). Underlined words open it scrolled to their group (4, 6): the group is tinted, its words are tinted in the text, and the field reads "Comment on this part" with "Commenting on …" and "Whole stanza instead" above it.
- Pointing at a group's words in the panel tints them in the text, and pointing at underlined words tints their group. Clicking a group's heading scrolls the text to its words.
- The margin count is the total for the stanza (whole + every part). Underlined words carry no count of their own, so the margin stays calm.
- Within a group, the order follows the chapter's comment order (Top or Newest). Groups with no comments left disappear, and their underline goes with them.
- When two parts overlap, clicking where they overlap opens the panel at the first of them; both groups are tinted.
- If the writer later edits the words a comment was on, it moves to the whole-stanza group and keeps its quote, so nothing is lost.
- Notifications and share links open the chapter at the stanza with the panel open at the right group.

## B14-ReaderSelectMore · Reader: across stanzas, too long, and Choose lines
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Across stanzas (website): allowed. The note belongs to the stanza where the selection starts (stanza 2, whose count goes up by one), and the underline runs across both.
- Too long: up to 1,000 characters, about four stanzas or a long paragraph. Past that the bar says how many characters are chosen and reads Select less to add a note. A selection that touches the title or the end row is cut to the chapter text.
- Choose lines: the route for keyboards, screen readers and switch control. Tab reaches each count, Enter opens it, and Choose lines turns the stanza into tick boxes (sentences in prose). The button reads Add a note on these lines.
- Screen readers hear an underlined part as a button: 4 notes on: the knife coming towards her heart.
- Live in Play (website): Add a note and Quote card.

**What it does**
- Across stanzas (7): allowed. The comment belongs to the stanza where the selection starts (that is where its count goes), and the underline runs across both.
- Too long (8): up to 1,000 characters (about four stanzas or a long paragraph). Past that the floating button turns grey and reads "Select less to comment". Selections that touch the chapter title or the chapter end bar are cut to the chapter text.
- Keyboard and screen readers (9): Tab reaches each stanza's or paragraph's count; Enter opens its panel; Choose lines (sentences in prose) turns the text into a list of tick boxes, Space ticks a line, and the field reads "Comment on these lines". Anyone who selects with the keyboard (caret browsing, Shift and arrows) also gets the floating button, and it is the next Tab stop.
- Screen readers hear an underlined part as a button: "4 comments on: the knife coming towards her heart…".
- For the Builder: a comment stores the stanza or paragraph key where it starts, the start and end (paragraph key + character offset), and the exact words. Today's paragraph comments become comments on the whole paragraph, so nothing needs moving by hand.

## B15-ReaderFootnotes · Reader: footnotes
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Chapter 3, Salt remembers: the chapter with the story’s most talked-about line, “Salt remembers every song you sing to it.”, which carries 48 notes, as the story page says.
- A note number is a small rounded box right after its word, read out as Footnote 1. Website: the note opens just under it, without moving the page.
- Every note is also listed under Notes at the end of the text, before the end row, each with Back to its number. That list is what screen readers, printing and anyone without scripts get.
- Notes take the reader’s own Aa settings and work the same by day and at night. Selecting stops at a number.
- Live in Play: press 1 or 2 (one note open at a time).

**What it does**
- A footnote is a small raised number in the theme colour, right after the word. It is a button with a 44 px tap area, read out as "Footnote 2".
- Desktop (4): clicking it opens the note in a small box just under the number, without moving the page. Escape, × or clicking outside closes it, and the focus goes back to the number. Only one note is open at a time. No hover: it opens on click only, so the page stays calm.
- Every chapter with notes also lists them under Notes at the end of the text, before Like and the chapter navigation (5). Each has Back, which returns to its number. This list is what screen readers, printing and anyone without scripts get.
- The notes take the reader's own Aa settings (font, size, paper colour) and work the same in day and night.
- Notes are not part of the select-any-text comments: selecting stops at a number, and the note box itself cannot be commented on.
- Classics keep their editions' original notes; the translator's notes are marked "Translator's note" at the start.

## B16-ReaderPlay · Reader: play layout
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Chapter 8, The lift stops halfway, with Ana, Teo, Mrs Dobre and Domnul Pavel, the cast the series page lists.
- Names sit in their own column in small capitals, each line beside its name; directions in italics, lined up with the lines. Act and scene are centred, the place under the scene.
- The chapter opens with Characters in a box, and Characters in the reader bar opens the same list in any chapter.
- Screen readers hear Ana: Eleven. Twelve., with directions read as directions.

**What it does**
- A chapter with the Play layout reads as a script. On desktop and tablet (4, 5), names sit in their own column on the left, in small capitals, and each line sits beside its name. Directions sit in the line column, in italics.
- Act and scene headings are centred; the place is under the scene in italics.
- The first play chapter opens with Characters, the cast with each short note. The Characters button in the reading bar opens the same list in any chapter.
- The reader's Aa settings (font, size, paper) change the play too. A bigger size can switch a tablet to names above lines.
- Screen readers hear "Mara: Eleven. Twelve." with directions read as "direction". Copying a passage keeps "MARA:" in front of each line.
- Classic plays (5) use the same layout. The classics load maps the source's names, brackets and act headings onto these blocks and builds the Characters list from the source's own list. A play that cannot be mapped cleanly shows as prose until a person checks it.
- Must-have for March: the layout on all screens; Characters list and button; classic plays mapped in the load.
- Later: follow one character (dim the other lines, for actors learning a part); a read-aloud with a voice for each character; a table read in a class space, where each pupil takes a part.

## B17-ReaderPoem · Reader: poem layout
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Chapter 7, Foaie verde: Ana’s counting poem, in the same reader as the prose chapters.
- Every line break, indent and stanza gap the writer made stays. A line too long for the screen wraps under itself with a hanging indent, so it still reads as one line, at every size and Aa setting.
- Line numbers every 5 lines show only because the writer turned them on.
- Each stanza has its count, like a paragraph; selecting words works as in prose (B12).

**What it does**
- A Poem chapter keeps every line break, indent and stanza gap the writer made (4).
- A line too long for the screen wraps with a hanging indent (5), so it still looks like one line. Lines never run into each other, on any screen size or Aa setting.
- The poem column is narrower than prose, so lines are not stretched far apart on wide screens. Centred poems stay centred.
- Line numbers in the margin appear only when the writer turned them on (shown here, every 5 lines).
- Screen readers pause at each line end and a little longer between stanzas.
- Classic poetry from the classics load uses the same layout: the source's line breaks and stanza gaps come in as written.
- Comments on a selection work as in prose; a selection can cover whole lines.
- Must-have for March: everything above except line numbers.
- Later: line numbers, and reading a poem aloud with pauses at line ends.

## B18-ReaderWide · Reader: narrower windows
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- From 1,200 px wide: both 160 × 600 adverts beside the 720 px text, as at 1,440. Opening notes puts them in the right advert’s place.
- From 1,000 to 1,199 px: one advert, on the right (approved 27 Nov). Opening notes puts them in its place, so the text and the notes share the width; the text never goes under 560 px.
- Under 1,000 px: no side adverts; the 728 × 90 under the chapter stays (320 × 100 under 760 px), and notes open over the text from the right.
- Chapter 14 opened from the top with a saved place shows You stopped 93% of the way through this chapter, with Go back there, as the live reader does.
- No adverts for Premium or ad-free readers, in class spaces or on stories labelled Erotica.
- Live in Play: Aa, and the 31 on paragraph 2.

**What it does**
- The reader has no side column. From 1,200 px wide: a thin 160 × 600 advert at each side of the 720 px text, as at 1,440.
- From 1,000 to 1,199 px: one advert, on the right (approved 27 Nov). Opening notes puts them in its place, so the text and the notes share the width; the text never goes under 560 px.
- Under 1,000 px: no side adverts; the 728 × 90 under the chapter stays (320 × 100 under 760 px), and notes open over the text from the right.
- Adverts are static pictures: they stay in view while scrolling, never move or animate and never cover the text. They are never based on what anyone reads, and they show to visitors, Free and Pro members and under-16s (Robert, 2 Dec). Premium and ad-free readers, class spaces and stories labelled Erotica get none, with empty margins. Every other mature story gets adverts, including one with an occasional explicit scene (Robert, 27 Nov).
- Ad-network adverts stay off (the ad_network flag) until AdSense approves the site; until then the margins stay empty.
- Reading settings open as the second bar under Aa (B04), so they need no room at the side.
- About this story sits at the end of every chapter, before the comments: the story title, a two-line blurb, chapters, words, status and Story page on the left; the writer (small avatar, pen name linked to the profile, a short line, followers, Follow) on the right, split by a hairline. No cover.
- Chapter 14 opened from the top with a saved place shows You stopped 93% of the way through this chapter, with Go back there.

## B19-StoryPoemsTeen · A book of poems, read by a 16-year-old
- Address: /s/:storySlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Story board. The book is by aurora.v, an adult, read by Lia (16): a writer under 18 can’t post a poem rated Adult.
- Poem 4 (Adult) shows only its number and For readers 18 and over, with a lock: no title, no first line, no link. The line under Poems explains the gap; numbers stay as the writer set them.
- With the three ratings (Everyone, Young Adult, Adult), the old 16+ step is gone, so poem 7 is open to Lia like the rest.
- The right column shows the reader at the end of poem 3: Next skips poem 4 and says why. Continue: poem 3 is the one main button, with Lia’s reading thread under it.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- The book is 13+, so a 15-year-old sees it. Poem 4 (18+) and poem 7 (16+) show only as "Poem 4 · For readers 18 and over" with a lock: no title, no first line, no link.
- Under the heading: "2 poems are rated for older readers, so they are left out here." Numbers stay as the writer set them, so the gap is explained, not hidden.
- In the reader, Next skips a poem the reader cannot open and says so (drawn on the right). Comments, shares and quotes of a hidden poem are hidden too.
- Adults see every poem with its rating beside it. Signed-out visitors are treated as under 18 for 18+ poems until they confirm their age.
- The facts line counts published poems the reader can open or sees as locked: "Poetry · A book of poems · 8 poems".

## B20-SeriesPage · A series
- Address: /series/:seriesSlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader

**What changed**
- Drawn on the agreed Story board: the lilac band, with both covers over its edge, so neither title is hidden.
- The series now reads in order: book 1, Five Winters in Turda (completed, 9 chapters), then book 2, The Salt Mine Choir (ongoing). The old board had book 1 ongoing and book 2 already out.
- The main button follows the reader: Continue book 2, chapter 14, with the reading thread. Follow the series is quiet.
- Each book shows its state first in bold, the reader’s place, and a Story page button. In every book lists the cast with one line each.
- Books, in order is a list in words: the band above already shows both covers (Robert, 4 Dec 12:54 UTC: small lists show words, never small covers).

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Books in order with cover, state, chapters, rating and blurb; the main button continues where the reader is (Read again, Continue, Start reading).
- Ratings apply per book: a book above the reader’s age is not listed at all (a reader of 15 never sees a 16+ book here), and the counts leave it out.
- Follow the series brings a notification when a new book joins or a book gets a new chapter.
- In every book: series characters the writer chose to share; it opens the reader Atlas preview. A series is reportable like a story title.
- Each book’s story page links here: “Book 2 of The Salt Mine books”.

## B21-ClassicMissing · A classic we only partly have
- Address: /s/:storySlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Story board, with the ghazals in the chapter column.
- Missing ghazals sit in their place, greyed, with Not in the library in words. They aren’t links and can’t be focused.
- Runs of 3 or more fold into one row with Show 7; the list loads 60 at a time.
- Show missing ghazals is a switch, on by default and remembered; off leaves only the 43 and one line saying 452 are hidden. Live in Play.
- Continue skips missing parts: the right column shows the reader at the end of ghazal 2. Source and licence links stay under the blurb; Why some are missing keeps Tell us about a free edition.

**What it does**
- Robert, 1 Dec 2026 16:56 UTC (classics thread): show the parts of a collection we do not have, greyed out and not selectable, so readers see what is missing. For Robert’s approval; then to Builder (2).
- Data: each pack carries a contents list per work, {title, missing: true|false}, in reading order. Parts with missing: false load as chapters; missing ones are only list entries.
- The meta line says “43 of 495 ghazals”; the section line says how many are here. Part names come from the pack (Ghazal, Poem, Episode, Canto).
- A missing part: greyed title with a dashed-circle icon and “Not in the library” in words, never by colour alone. Not a link, not focusable, no hover; a screen reader hears “Ghazal 3, not in the library”.
- 3 or more missing in a row fold into one row: “Ghazals 5 to 11 · 7 not in the library” with Show 7 (aria-expanded). 1 or 2 missing show one by one.
- Show missing ghazals is on by default and remembered per reader. Off: only the parts in the library, with one line “452 missing ghazals hidden”.
- The list loads 60 entries at a time (Show the next 60), so a list of hundreds stays fast. Counts and folds work on the whole list, not only the loaded rows.
- Continue, Next and the reader skip missing parts; the side box shows that rule. “Tell us about a free edition” opens Contact with the work named.
- Only classics can have missing parts; writers’ stories never show this. Numbers and source on the board are an example.

## B22-ReaderContents · Reader: Contents with missing parts
- Address: /s/:storySlug/:part (a dialog)
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Story page and reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Drawn on the agreed Reader board: the lilac reader bar, the progress line, the 720 px text with its counts, and one thin 160 × 600 advert at each side (Robert’s decision on the reader adverts).
- Contents in the reader bar opens the list in the right advert’s place: the same list as the story page (B21). Missing ghazals sit greyed in their place and can’t be picked; runs of 3 or more fold with Show; the current one is tinted.
- Show missing ghazals is the same switch as on the story page. Esc or × returns focus to Contents.
- Next: ghazal 20 goes to the next one in the library and says nothing about the gap; Contents shows it.
- Sample text: the opening of a ghazal in Gertrude Bell’s 1897 translation (public domain).
- Live in Play: Contents, and × to close.

**What it does**
- Robert, 1 Dec 2026 16:56 UTC (classics thread): show the parts of a collection we do not have, greyed out and not selectable, so readers see what is missing. For Robert’s approval; then to Builder (2).
- The Contents button in the reader bar opens this dialog; Esc or Close returns focus to the button.
- Same list as the story page, compact: the current part has the tint background and “Reading” (no coloured left bar). Missing parts are greyed and not selectable; runs of 3 or more fold, with Show.
- The dialog opens scrolled to the current part. The Show missing switch is the same setting as on the story page.
- Next ghazal in the bar goes to the next part in the library and says nothing about the skipped ones; the contents list shows them.

## C01-Library · Library
- Address: /library
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Night copy: C01-Library-Night

**What changed**
- Copied from the agreed Library board (W6) as it is: the 72 px title with Shelves, Reading lists, Following and History beside it, 3 shelves of 10, free and Private until 18 on the right, then each bookshelf as a band of colour holding ten places: lilac Reading now, sky Up next, yellow Keepers (Robert, 4 Dec 13:37 UTC: these colours). Empty places are dashed and say Empty; each opens Read to find stories.
- Fixed from the agreed board: Reading now held Lia’s own Under the Lift. It now holds the stories she is reading, the same as Home’s Continue reading: The Salt Mine Choir, The Last Tram Home, Poppy Season, Northern Lights, Ion and Teo and the Ferry.
- Later decision applied (approved idea 1): each story in progress carries its 2 px reading thread under the cover. No dots on covers (Robert, 4 Dec 13:32 UTC).
- Rename shelf shows on every bookshelf, not only Keepers, so each can be renamed the same way.
- Below the first screen: Only you see this, with the reading goal (idea 4, 3 of 5 stories this month) and the reader level (idea 5, Bookworm) side by side; Reading days as a small bar chart with the target line; one banner; Written by you as words.
- The other tabs hold what the old Library listed on one page: Reading lists, Following (writers and stories with Following and Undo) and History (Reading, Saved for later and Finished, which fill themselves and never count toward the bookshelves).

**What it does**
- Continue reading leads: the stories read last, each with where the reader stopped and on which device, a bold state when something changed (Chapter 15 is out), Continue and Following.
- Stories in the library: Reading, Saved for later and Finished are automatic rows. They are always private and never count toward the bookshelves.
- Bookshelves (no plank): up to 10 books face-out, the free places as ghosts; the first ghost's + finds stories. The fullness is written: 5 of 10 books.
- New bookshelf asks for a name (up to 40 characters). With three bookshelves on the free plan the button goes and the line says 3 of 3 bookshelves.
- Reading days (turned on here; off by default): the week's minutes as bars, today's minutes against the target, the reminder time, and Turn off and delete the minutes, which asks first (Yes, turn it off).
- Under 18: bookshelves are private, with no switch (Only you). 18 and over on the free plan: public, and premium keeps them private (the line says so). Premium members choose per bookshelf.
- What you follow: writers and stories with Following (pressed); pressing it again unfollows after a short Undo.
- Empty Library: each row says what it is and how to start (Find a story to read). Visitors who press Library are asked to log in.
- Adverts: two banners at most (a page never carries more than two ad slots): one after Stories in the library and one after What you follow. Reading days has no advert beside it. Never in class spaces or on stories labelled Erotica, and none for Premium or ad-free readers (Robert, 27 Nov and 2 Dec).
- Book rules (23 Nov):
- Covers show where the reader is ("chapter 4 of 15") and, for a new chapter, the words New chapter in bold instead of a dot (Robert, 4 Dec).
- Loading: grey shapes of the rows, covers and comments after 300 ms, never a whole-page spinner.
- Reading days and Downloaded to read offline share the last row (side by side on computers and tablets). Reading days shows the chart and today's line; Change in Settings opens Settings › Reading for the target, reminder and delete.

## C02-Bookshelf · One bookshelf
- Address: /library/:shelf
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed lilac band of Reading now, opened: the ten places as two lines of five, each book with its cover, reading thread, title, writer and where Lia is, and Remove under it. The empty places stay dashed.
- Find stories is the one main button; Rename and Delete bookshelf are quiet. Delete asks first in a dialog (live in Play).
- Remove has no confirm: the book goes and Removed with Undo shows for 8 seconds (live in Play on The Salt Mine Choir).
- Stories that fit this bookshelf, from the tags its books share, so filling an empty place is one press away. One banner before it.

**What it does**
- Opened from a bookshelf's name in the Library. Books in the order they were added; each has Remove, which takes it off at once with Undo for a few seconds.
- Ghosts show the free places; the first one's + finds stories. A full bookshelf says 10 of 10 books · Full in the same quiet style.
- Rename keeps the address. Delete bookshelf asks first (Delete “Set in Romania”? The 5 stories stay in the Library) and cannot be undone.
- Someone else's public bookshelf (18+, free plan) opens the same page without Remove, Rename or Delete, and with Follow bookshelf instead.
- Book rules (23 Nov):
- Remove from bookshelf has no confirm: the book goes and "Removed. Undo" shows for 8 seconds.

## C03-AddToShelf · Add to a bookshelf
- Address: /s/:storySlug (Add to library)
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Opens from In library on the agreed story page (W3) and from a cover’s menu. Each bookshelf shows its colour from the Library, its name and how full it is; + adds the story and turns into a tick, the tick takes it off (live in Play on the three bookshelves).
- A solid panel under the button with the page still in view; nothing on the new look is glass. Who can see a bookshelf is said once, at the bottom; at the free limit it says 3 of 3 bookshelves instead of offering a new one.

**What it does**
- Opens from Add to library (or In library) on a story page and from a cover's menu. Live in Play: + adds the story to a bookshelf and turns into a check; pressing the check takes it off.
- Every bookshelf shows how full it is. A full one stays in the list with a lock and 10 of 10 · Full, so the member sees why; nothing is dimmed.
- New bookshelf is the last row; at the free limit the line says 3 of 3 bookshelves. Saved for later is a separate quick button on the story page and never counts.
- Who can see it is said once at the bottom: Only you can see a bookshelf (under 18), Everyone can see a bookshelf. Premium keeps it private (18+, free), nothing for premium members.
- Desktop: a panel under the button, the page still in view. Tablets: a dialog in the middle. Phones: a sheet from the bottom over a light scrim. It never closes before the check shows.
- Book rules (23 Nov):
- Ticking a bookshelf answers within 100 ms; if saving fails it unticks with a short note.

## C04-Profile · Writer profile
- Address: /u/:handle
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Night copy: C04-Profile-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Writer profile board (W5) as it is: the sky band with the 144 px initial, the name in 96 px type, the line and the numbers; Following on the right with Share, Report and Block as words under it; Stories as four columns with the reading lists card last; In numbers on hairlines at the side.
- Fixed from the agreed board: it said 1,204 followers, 3 stories and 41 chapters in the band but 1,284 followers and 43 chapters in the numbers. Both now say 1,284 followers, 7 stories and 43 chapters, the cast the story pages use. Message is left out: Lia is 16 and adult messages are off unless she turns them on.
- The agreed Stories row kept as it is: three covers with the rating and state under each, then the 2 reading lists card. Lamp Keepers and Ten Short Shifts on the agreed board are the cast’s Choir of Small Hours and The Lift Operator here, so the story page’s More by inkwolf, the profile and the Library name the same seven stories.
- Overview, Stories and Lists and bookshelves are tabs on the same page: C05 and C06 are the other two tabs. The reading lists card opens the third.
- Below the first screen: Milestones (approved idea 7) as text marks with the month, the writing rank and reading level with a progress line each, Recent posts in Together in words, then one banner at the end of the main column.
- Pressing Following turns it into Follow and a toast with Undo (live in Play). Block asks first.

**What it does**
- The writer's one-line Headline shows under the name (set in Settings › Profile, up to 80 characters) and beside the name wherever writers are suggested.
- Anyone can open a profile from a pen name. The rank (Storyteller) opens the facts line; the bio is up to 300 characters.
- Following (pressed) follows the writer; Message opens a chat only when the writer's message settings allow it (adults can never message anyone under 16; 16 and 17 have adult messages off unless they turn them on). Otherwise Message is left out.
- More: Block and Report. Blocking hides each from the other everywhere and ends any chat.
- Followers are a public count; only the writer sees who they are. Profiles of under-16s show no followers list and no Together posts to adults.
- Bookshelves show only when public (18+ on the free plan, or premium members who chose public).
- A profile the viewer is blocked from, or of a closed account, says This profile isn't available.
- Kept from today's profile: Online, badges (Founding member; Teacher badge for teachers), the website link, writing rank, reading level (only when the member shows it), forum signature, and Something wrong here? with Report and Block. Block asks first: Block @inkwolf? You don't see each other's stories, and they aren't told.
- On the member's own profile: Edit profile instead of Follow and Message, See who follows you, and Who can see this with Change beside the library.
- Book rules (23 Nov):
- Unfollow has no confirm: "Unfollowed. Undo" shows for 8 seconds.

## C05-ProfileStories · Profile: every story
- Address: /u/:handle/stories
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The Stories tab of the agreed profile: the sky band stays, the tab lists every public story by inkwolf, newest update first, with 96 px covers.
- Ongoing, Completed and Both filter at once. Each row: the title, the state in bold, genre, chapters, reads, the blurb and Follow for that story.
- Unlisted and private stories never show, and stories rated above the reader’s age are left out without a gap. One banner after the list.

**What it does**
- Every public story by the writer, newest update first; Ongoing, Completed or Both filters at once.
- Each row: cover, title, the state in bold, genre, chapters and reads, the blurb, and Follow for that story.
- Unlisted and private stories never show here, and stories rated above the viewer's age are left out without a gap.

## C06-ProfileLibrary · Profile: reading lists and bookshelves
- Address: /u/:readerHandle/library
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The third tab of the agreed profile. Reading lists come first, in words (small lists show words, not tiny covers): the two lists the agreed card names, Underground and Romanian classics at night.
- Then the bookshelves inkwolf made public, with the agreed Library’s bands of colour. Public bookshelves show only their books, with no empty places: the free places belong to the owner’s own view. Bookshelves are private until 18 and public from 18 (Robert, 4 Dec).
- Follow bookshelf sits beside each name and turns into Following (live in Play on the first). The count says 7 books rather than 7 of 10, so the plan isn’t shown, and no line says why the bookshelves are public or how old the member is.
- One banner after the second bookshelf, by the list rule.

**What it does**
- Shows a member's public bookshelves: only members of 18 and over on the free plan (public by rule) and premium members who chose public. Under-18s never have this page.
- Visitors and other members see the books and can open them; the owner's Remove and Rename are not here. Follow bookshelf brings a notification when a book is added.
- The automatic rows (Reading, Saved for later, Finished) and Liked are always private and never show.
- No line says why the bookshelves are public or how old the writer is: that would give away an age. Unlisted stories show here only to someone who saved or follows them too.

## C07-LibraryAt18 · Library: the notice before turning 18
- Address: /library
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people

**What changed**
- The agreed Library for poppyverse, who turns 18 in December (Lia is 16 and doesn’t see this yet). The notice sits under the title and says what changes and when, with the two states side by side: until 31 December only the member sees a bookshelf; from 1 January everyone does, unless the member keeps them private.
- Keep them private and Dismiss are quiet buttons, so the notice informs rather than sells. The bookshelves under it say Only you until 1 January.
- Still open with Robert: which plans keep bookshelves private from 18 (the board says Premium, as the plans of 2 Dec do).

**What it does**
- Shown as poppyverse, who turns 18 in December (Lia is 16, so she never sees this notice yet). We hold only the month and year of birth, so the notice names the month, and the change comes on the first day of the month after it. With a full date on file, it would name that date and change on that day.
- Thirty days before the 18th birthday a notice sits at the top of the Library and arrives in Notifications; another comes on the day: Everyone can now see a bookshelf. Premium keeps them private.
- On the day the bookshelves turn public unless the member goes premium or moves the books. Nothing is deleted, and nothing turns public before 18.
- See premium opens the plans page; the notice can be dismissed after it has been seen once and comes back on the day.
- Lawyer check pending: public bookshelves on the free plan, paying for privacy and the switch at 18.

## C08-LibraryEmpty · Library: a new member
- Address: /library
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Library and people

**What changed**
- The agreed Library before anything is on it: one lilac band of ten empty places with Make the first bookshelf, so the colour and the ten places explain themselves. Find a story is the one main button.
- Only you see this starts empty and optional: No reading goal yet with Set a goal (idea 4 is opt-in), and the reader level at New reader with what reaches the next level (idea 5).
- Writers to try with Follow, so the first follow is one press. One banner at the end.

**What it does**
- A new member's Library: each part says what it is, why it is empty and how to start. Find a story is the one main button.
- Rows appear one by one as the member reads, saves and follows; the order of the page never changes.

## P01-LinkPreviews · Link previews: today and the new cards
- Address: every shared link
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Drawn for Robert’s ask of 4 Dec, 11:38 UTC: shared links show no proper preview.
- Today (read from the live code on 4 Dec): a story or chapter link shows a plain 400 × 400 square in the cover’s colour; home, help and guide links a cat on plum with no words; landing pages a plain square; profiles words only; spaces and forums nothing but the address.
- New: one 1200 × 630 card for each kind of link, in the agreed look: the cover or a picture on the left, the title in Literata, the writer, a short line and ghemotoc in the corner.
- One picture for every app: WhatsApp asks for at least 300 px wide and under 600 KB, Facebook for 1200 × 630, so each card is 1200 × 630 and kept under 600 KB.
- The words beside the card (title, description) stay as they are today and come from the same place.

## P02-PreviewStories · Link previews: stories, chapters and passages
- Address: /s/:story, /s/:story/:chapter, /s/:story/:chapter/p3-5
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Story: the agreed story hero in lilac, the cover, Fiction · Mystery · Ongoing, the title, the writer and two lines of blurb.
- Chapter: the sky card of the agreed Home, with Chapter 15 of 15, the chapter title and the story. No chapter text, as today: a writer’s chapter shows words only when a reader shares a passage.
- Passage: the yellow highlighter with the words a reader chose, up to about 180 characters (cut at a word, the full passage on the page), from stories everyone may read.
- Young Adult and Adult: the same details as any story (Robert, 11 Nov 2026), with a plain cover instead of the art and never a passage or a picture, as today. Adult (and Erotica) adds For mature readers; the rating itself is never named.
- Picture links (/s/…/p4) keep today’s preview: the picture itself, once its picture check passed.
- Only facts that change when the card is redrawn: chapters, status, the schedule. No readers, likes or followers, and no “new” or “today”, so a card kept by an app never shows an old number.

## P03-PreviewPeople · Link previews: writers, series and classics
- Address: /u/:handle, /series/:slug, classics
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Writer: the agreed profile’s sky hero, the initial (or the member’s own picture), the pen name, the profile line, stories, chapters and the writing rank, with three small covers.
- Only writers aged 18 and over with an open profile get this card. A member under 18, or a closed profile, gets the plain site card with no name or picture (proposal; today their page is already hidden from search).
- Series: two covers, the series name, the books in order.
- Classic: the agreed Classics hero in deep plum, the cover with the author, the opening line on paper (the text is public domain), and how it is divided (5 staves).

## P04-PreviewTogether · Link previews: Together and classes
- Address: /spaces/:space, threads, class invites
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Public space (fully public, as GROWTH-4 decided): green, a line icon, the space’s name and line, Anyone can read · members post.
- Thread in a public space: the thread’s title and its space. Never the post text or who wrote it.
- Private space: A private space, with no name, members or posts.
- Class invite: A class on ghemotoc, never the school, class, teacher or pupils, and kept out of search.
- Today spaces and forums send no share tags at all, so apps show the bare address.

## P05-PreviewWebsite · Link previews: home, help, guides, landing pages and joining
- Address: /:country/:language, help, guides, /c/:name, sign-up and invite links
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Home: the wordmark, the agreed landing’s headline and line, and two classic covers. The words come from the CMS page, as the description does today.
- Help, About us, Legal and the other website pages: one card with the section’s icon, the page title and its search line from the CMS.
- Guide: pink, the minutes and the area, the guide’s title and line.
- Landing page: the page’s own colour, as today, now with its title and line.
- Drawn in the page’s language: the address’s language picks the card (en and ro first, sv, da and nb as they open).
- Sign-up page (Robert, canvas comment 4 Dec 12:57 UTC): a call to join on the main button’s raspberry, with the headline, the offer of the day and a drawn Join free button. The offer line comes from the CMS, so it changes when the offer does (on 1 January it drops the Pro line, and the card is drawn again that day). og:title Join ghemotoc free.
- Invite links (Robert, 4 Dec 12:59 UTC): they land on the sign-up page, so they get the same call in plum, with the invitation’s own offer, Pro free for 24 months, and Accept the invitation. Every invite link already shared serves it too: the card is picked by the address when an app asks, so no link needs sending again. Apps keep what they already showed: Facebook keeps the old preview on posts already made until the poster refreshes the attachment, and checks pages again every 30 days; chat messages already sent keep the preview they were sent with.

## P06-PreviewApps · Link previews: how they show in each app
- Address: chats, feeds and team chats
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Drawn as plain shapes in our colours, never an app’s own look; each is named for the apps it stands for.
- Chats show the card whole above the title. Feeds show it full width. X may trim a few pixels at the top and bottom, so nothing sits within 72 px of an edge.
- Words on the card are at least 20 px at full size, so they still read when an app shows the card a third of its size.
- The same picture in light and dark apps: the card keeps its own background.
- Romanian: the chapter card for a Romanian address, with the interface words in Romanian and the writer’s own title as written (Robert reads the Romanian).

## P07-PreviewHow · Link previews: how the cards are made
- Address: for the Builder, after approval
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Link previews

**What changed**
- Proposal: draw each card once, when its page changes, and store it; the page then only points to it. Today’s note in the code (S1-E4-04) says why cards were never drawn on each visit: one takes about 30 to 50 ms of processor time and Cloudflare’s free plan gives 10 ms a request.
- Where to draw is OPEN: a Supabase Edge Function (2 s of processor time, inside today’s plan) is the proposal; the other way is Cloudflare’s paid Workers plan (30 s by default) drawing on each visit.
- Checked on 4 Dec 2026: WhatsApp link preview guide, Facebook’s sharing images guide, Cloudflare Workers limits and Supabase Edge Function limits. X’s own card page could not be read; re-check before building.
- Nothing goes to the Builder until Robert approves.

## E11-Inbox · Inbox
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Inbox
- Night copy: E11-Inbox-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Inbox board (W8) as it is: 48 px Inbox, the four filter buttons, the list in a 460 px column, and the chat with bookfox in the bordered panel beside it: Profile, Report and Block in its header on the box colour, the messages, the quote card in yellow and the field with Send.
- Fixed from the agreed board: the chat header said both 18 or over, but Lia is 16. It now says both under 18, which is what lets bookfox message her (adults never message under 16s; at 16 and 17 messages with adults are off unless turned on).
- The list now holds all 9 that Everything counts (3 messages, 4 notes, 2 requests), oldest at the bottom. The filters work in Play. Unread rows say New in bold at the start of the line; the open conversation sits on the lilac tint, as on the agreed board. No left bars.
- Accept on a request is plum, so Send stays the one raspberry button in the panel; Accept shows Accepted · teo_ink is in Messages now (live in Play). Decline and Block are quiet; neither tells the other person.
- Similar events fold into one row (ilinca.r, corbu and 10 others liked chapter 3). Notes open the exact place: a new chapter opens the reader, a note opens the paragraph.
- No adverts anywhere in the Inbox.

## E12-InboxNote · Inbox: a note open
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Inbox
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Inbox with Notes chosen and corbu’s note open in the panel: the paragraph it belongs to in the reading face, the noted words marked, the note, and a reply that goes into the chapter’s notes, not into Messages.
- Open in chapter 2 goes to the exact paragraph. Mark everything as read sits beside the title as a text button. A note never becomes a chat: messages stay a separate place.
- Decisions about a member’s posts arrive in Notes too, with the reasons and how to appeal, and can’t be switched off (drawn with the reports pages, J).

## E13-InboxChat · Inbox: a chat when the rules change
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Inbox
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Inbox with Messages chosen. The rules sit above the list in words, with Change opening Message settings.
- aurora.v turned 18 on 1 December and Lia is 16 with messages with adults off, so the field is replaced by a line that says why, with Change for Lia, who is the one who can change it. The chat stays readable.
- Each message from the other person has More with Report (open in Play on the last one). Reporting asks what is wrong and never tells them who reported. Text only, up to 2,000 characters a message.

## D01-Write · Writing
- Address: /write
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Night copy: D01-Write-Night

**What changed**
- Derived from the agreed Home board (W2): the 48 px title with the day above it, Continue chapter 4 as the one raspberry button, New story and Story Atlas quiet beside it.
- How readers respond is a sky block (no glass): Reads, Readers, Likes and Notes for Last 30 days or All time, each with its change in words. Writers never see who read; fewer than 5 readers shows as “fewer than 5”.
- Followers over time beside Not published yet; Lines readers loved beside the latest notes and comments, as yellow quote cards and words. Story by story keeps each story’s chapters table; a story with nothing out says Only you and offers Write chapter one.
- A banner after every two sections, as before. Recently deleted waits 30 days with Undo.

**What it does**
- Continue draft is the one raspberry button and opens the last draft touched, in the editor. New story starts the new-story form; Story Atlas opens the plans.
- How readers respond: totals for Last 30 days or All time. Writers never see who read; any number from fewer than 5 readers shows as “fewer than 5”.
- Followers over time: a line of the total at the end of each week (Last 7 or 30 days: per day; 90: per week; 365: per month), 90 days when the page opens. Hover, tap or the arrow keys show a week's number; screen readers get the same numbers as a table.
- Not published yet: drafts and scheduled chapters, newest first. Edit opens the editor; Reschedule opens the publish panel on Later.
- Story by story: Every story, Ongoing or Completed. Each story shows its chapters table (it scrolls sideways inside its own box on phones). A story with nothing published says Only you and offers Write chapter one.
- Recently deleted: a deleted story waits here for 30 days with Undo, then it is gone for good.
- Adverts: a banner after every two sections (after the graph and drafts, after the loved lines and comments); phones get the 320 × 100 banner.
- Desktop: the graph beside the drafts, and the loved lines beside the comments. Tablets and phones stack everything in this order, the tab bar on Write.

## D02-NewStory · New story: The basics (step 2 of 5)
- Address: /write/new
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The basics after Fiction was picked: Title, Blurb, Genres, Tags and Set in in one step, the preview beside the form following every change (agreed Home side column).
- Required fields never grey out Next: pressed with the blurb empty, it says Write a blurb to go on beside the field, outlines it in danger ink and moves the focus there (press Next in Play). Genres and tags are typed and picked; capital letters and diacritics don’t matter, so a tag never splits in two.
- Steps 3 to 5 use the same groups as Story settings (D07): Cover with the five looks and Canva, Who can read it, and Labels, rating and AI. The last step’s button reads Create and write chapter one.

**What it does**
- Title, blurb, language, category, rating and AI use are required; the one raspberry button, Create and write chapter one, stays active and lists what is missing in words above itself.
- The language is one per story. Other languages come later as editions (Story settings › Languages), translated only by the writer.
- Cover: Label is every automatic cover (pattern and accent picked from the story's ID). Big title, Initial, Picture and Custom are the writer's own picks; Picture and Custom need a picture the writer has the rights to and are checked before readers see them. Design it in Canva opens a blank cover-sized design in the writer's own Canva account.
- Tags: up to 10. Capital letters and diacritics don't matter, so the same tag never splits in two.
- The preview follows every change (cover, labels, rating). Desktop keeps it beside the form; tablets and phones show it after the last group, just above the buttons.
- Nothing is public until the first chapter is published; Cancel goes back to Writing without saving.
- 29 Nov 2026: Category moves to step 1 and the steps adapt to it, see D16 and D17 (for Robert's approval).

## D03-Chapters · Chapters of a story
- Address: /write/s/:storySlug/chapters
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Home board (W2): the page top with New chapter as the one raspberry button and Download, Story settings and Open the plan quiet; the sky readers-waiting box from the agreed Editor in the side column.
- Each row says what readers know: Published and the day, Scheduled and when, Draft and when it was saved, and the numbers once it is out. Earlier and Later beside the drag handle; More holds Preview, Schedule, Unpublish, Copy link and Delete, last and in danger ink with its word (open in Play on chapter 3).
- Moving a published chapter asks Change the order readers see? before it moves. A deleted chapter can be undone for 30 days.

**What it does**
- Shown as inkwolf. New chapter (the one raspberry button) opens an empty chapter in the editor, after the last one.
- Order: drag a row, or Earlier and Later. Moving a published chapter opens Change the order readers see? (Keep the order / Move it). On phones Earlier and Later sit in More.
- More: Preview, Schedule or Unpublish, Copy link, Delete (asks once; a deleted chapter can be undone for 30 days). Delete is last, in danger ink, with its word.
- A row says what readers know: Published and the day, Scheduled and when (your local time), Draft and when it was saved, and “the last chapter” on the marked one.
- Unpublishing, deleting or moving the marked last chapter, or publishing one after it, takes the mark off and the story goes back to Ongoing.
- 29 Nov 2026: Download joins the header buttons (D19); a book of poems lists Poems with a rating per poem (D18) (for Robert's approval).

## D04-WriteEmpty · Writing: no stories yet
- Address: /write
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- One plain empty state in the agreed look: what the page is, why it is empty and New story as the one raspberry button. Plan before you write opens the Story Atlas; Join a class opens the class code page.
- No rows of zeros: reader numbers, the followers line and the tables appear only after the first chapter is out.
- Guides for a first story: the three guides of the Start area, as guide cards.

**What it does**
- A member with no stories sees one plain empty state: what the page is, why it is empty and New story as the one raspberry button.
- Reader numbers, the followers graph and the tables appear only after the first chapter is out; nothing shows a row of zeros.
- Plan before you write opens the Story Atlas; guides open in Writers’ hub; Join a class opens the class code page.
- The same at every size: one column, the tab bar on Write on tablets and phones.
- Guides for a first story (28 Nov 2026): the three guides of the Start area, opening the guide pages.

## D05-Editor · Chapter editor
- Address: /write/s/:storySlug/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Night copy: D05-Editor-Night

**What changed**
- Copied from the agreed Editor board (W7) as it is: the editor’s own bar on the lilac ground (Under the Lift, Chapter 4 · Draft · saved just now, Prose Poem Play, Preview, Schedule, Publish chapter), the chapters on the left with Add chapter and the yellow Today box, the white paper in the middle and Chapter settings with 3 readers waiting on the right.
- Later rules applied: the formatting bar draws line icons, not letters, and keeps List, Link and Footnote from today’s editor; History opens compare and restore (D20). Publish chapter is the one raspberry button.
- Saving is automatic: Saved just now, Saving… while it writes, Saved on this device when offline, Could not save with Retry on a failure. The caret goes back to where Lia left it.
- No adverts in the editor.

**What it does**
- Shown as inkwolf, writing the epilogue after the last chapter. Live in Play: + opens Insert (Picture, Video link, Scene break); the plan button opens Plan for this chapter.
- Desktop: the top bar, then the editor's own bar (Back to chapters, the chapter, Saved and the word count, Focus mode, Preview, Publish). The chapter list on the left, the paper in the middle, the plan on the right (it closes to a button).
- Saving is automatic: Saved, or Saving… while it writes. A lost connection says Not saved yet, will retry, and the text stays on the device.
- A picture is a drawing only and is checked before readers see it; a video is a YouTube or Vimeo link. Focus mode hides everything but the paper.
- The plan also holds Type (Chapter, Prologue, Interlude, Epilogue), Word target and Sort value further down, as in the app today; the Sort value places the chapter on the Story Atlas timeline.
- Publish opens the publish panel (next board).
- Kept from today's editor: List, Link and Footnote in the formatting bar (footnotes collect at the chapter's end), the Poem switch (keeps line breaks, numbers stanzas), Compare versions when the chapter was changed on another device (pick which to keep), and the Story details and Your stories panels under the plan.
- Book rules (23 Nov):
- Autosave: "Saving" while typing pauses, then "Saved" beside the chapter name; offline it says "Saved on this device"; a failure says "Could not save" with Retry.
- The caret goes back to where the writer left it, per story.
- 29 Nov 2026: History in the editor bar replaces Compare versions, see D20 (for Robert's approval).

## D06-Publish · Publish a chapter
- Address: /write/s/:storySlug/c/:chapterCode (Publish)
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- A dialog in the middle over the agreed editor. Now or Later (Later adds the day and the time, in Lia’s own time); This is the last chapter starts off every time and the line under it says what readers will see (both live in Play).
- The main button names the step: Publish chapter 4, or Schedule chapter 4. Save draft keeps it unpublished. Publishing shows the result in place: Published, 3 readers told.
- Share with a few people first opens First readers (D21), for a first story most of all.

**What it does**
- Live in Play: Now or Later (Later adds the day and the time, in your local time); This is the last chapter turns on and off, and the line under it says what readers will see.
- The main button names the step: Publish chapter 16 or Schedule chapter 16. Save draft keeps it unpublished.
- This is the last chapter starts off every time the panel opens. On: readers see “of 16” and “Last chapter …”, and the story turns Completed when the chapter is out.
- Because chapter 15 is marked as the last, one line says publishing this one takes that mark off. A chapter can't be marked when a later one is already out or scheduled; the panel then says why.
- A scheduled chapter shows the same switch under Scheduled for …; the latest published chapter can still be marked, then the switch becomes the line This is the last chapter.
- Desktop and tablets: a dialog in the middle over the editor. Phones: a sheet from the bottom. Focus stays inside; Escape or Close goes back to the editor.
- Book rules (23 Nov):
- Publish shows its result in place ("Published, 12 followers told"); the button says "Publishing" only while it works.

## D07-StorySettings · Story settings
- Address: /write/s/:storySlug/settings
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Copied from the agreed Settings board: the 48 px title and the section links in the side column (the current one in the ink fill), Isabelline cards with rows of label, line and control, and the save bar with Save changes first. The preview sits under the links, so it stays in sight while the form scrolls.
- Live in Play: Pause new comments opens For how long (24 hours picked) and the end in local time; the rating’s i opens what each rating means. Ratings are Everyone, Young Adult and Adult; Adult shows but can’t be picked by a writer under 18 (proposal, as on D18).
- Cover offers the five looks as one picker (Label, Big title, Initial, Picture, Custom), Design it in Canva and Upload. Where it shows hides the story in Moldova and Norway. Delete story is last, in danger ink with its word and icon.

**What it does**
- Every change waits for Save changes: a bar floats at the foot of the screen once something changes, with Cancel and the one raspberry button.
- Live in Play: Pause new comments shows For how long (24 hours, 3 days, 7 days; 24 hours picked) and the end in the viewer's own local time. Turning it off ends the pause at once. It is hidden when Who can comment is Nobody.
- While paused, readers see “New comments are paused until …” where the comment field was; Reply hides, Like, reactions and Report stay; the writer sees Resume now beside the line. When it ends, the writer gets one quiet in-app note.
- Status: Ongoing again takes the last-chapter mark off; Completed by hand shows Completed but no “of N”.
- Where it shows: the writer picks countries where the story is hidden (Moldova and Norway here). Readers there are not told; see Reader: not available in your country. Writer numbers stay as they are, with no country breakdown.
- Languages opens the story's editions. Share with a class: only that class reads it; a teacher can never make it public. Delete story asks twice (see Delete a story).
- Desktop: the form beside the preview. Tablets and phones: the preview after the last group, then the save bar.

## D08-StoryLanguages · Languages of a story
- Address: /write/s/:storySlug/languages
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- Shown as Lia’s Under the Lift, to match the translation editor (D09). Each language is an edition of one story and only the writer translates it; no Translated by line here, that credit is for classics.
- The editions as one table: language, title, chapters translated and what readers see, with Translate opening the side-by-side editor. An untranslated chapter links readers to the original.
- Add a language under the table: the language (the five launch languages), the title and the blurb in it. Add language is the one main button and adds a draft edition with 0 chapters.

**What it does**
- Shown as inkwolf. Each language is an edition of one story; only the writer translates it. No “Translated by” here (that credit is for classics).
- Translate opens the side-by-side translation editor. Publishing a translated chapter makes it readable in that language; an untranslated chapter links readers to the original.
- Add a language: the language (the five launch languages), the title and blurb in it. The one raspberry button adds it as a draft edition with 0 chapters.
- Readers see the Read in switch only when a story has two or more languages; with one language, the language is named only on the story page.
- The table scrolls sideways inside its own box on phones.

## D09-TranslationEditor · Translate a chapter
- Address: /write/s/:storySlug/languages/:language/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- The agreed editor bar and Isabelline page, with the paper split in two: each English paragraph beside its Romanian field. Only the writer translates; no Translated by here.
- Publish in Română is the one raspberry button and publishes this chapter in that edition; a paragraph left empty shows in English until it is translated. Save draft keeps the work; the bar counts 2 of 4 paragraphs.
- When the original changes after translating, the changed paragraph says Changed in the original in words until the translation is updated.

**What it does**
- Shown as inkwolf. The original paragraph sits beside its translation on desktop and tablets; phones put each original paragraph above its field.
- Publish in Română (the one raspberry button) publishes this chapter in that edition; a paragraph left empty shows in the original until it is translated.
- Save draft keeps the work; the field counts paragraphs done (2 of 4). Tablets and phones use header A only: Back, the chapter, Publish.
- If the writer changes the original after translating, the paragraphs that changed get Changed in the original beside them until the translation is updated.

## D10-CanvaStart · Canva: opening
- Address: /canva/start
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- Opened by Design it in Canva on the cover card. A blank 1600 × 2560 design opens in Canva in a new tab, with no templates; the page shows that frame as its picture, so the writer knows what to expect.
- This page stays behind with the two things that can stop it, each with its own way out: Canva didn’t answer (Try again, the one main button) and Pop-ups are blocked (Open Canva here).
- Back to story settings leaves without changing the cover. Canva’s own button and logo from its brand kit go on Design it in Canva in the build; they are never redrawn.

**What it does**
- Opened by Design it in Canva on a cover. A blank 1600 × 2560 design opens in the writer's own Canva account, in a new tab; no templates.
- This page stays behind with what to do if something stops it: Canva didn't answer (Try again), or pop-ups are blocked.
- Back to story settings leaves without changing the cover.

## D11-CanvaReturn · Canva: back with a cover
- Address: /canva/return
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- Where Canva sends the writer back. The design becomes a Custom cover, with no label, and is checked like any picture before readers see it: the two covers side by side say exactly that.
- Back to story settings is the one main button. The other ways back are states of this same page, drawn under it: fetching, nothing shared (the writer said no on Canva’s page) and something went wrong.

**What it does**
- Where Canva sends the writer back. The design becomes a Custom cover (no label); it is checked like any picture before readers see it.
- While the check runs, readers keep the automatic cover and the writer sees Waiting for a check in the cover section.
- The other ways back are states of this same page: fetching, nothing shared (the writer said no on Canva's page) and something went wrong.

## D12-DeleteStory · Delete a story
- Address: /write/s/:storySlug/settings (Delete story)
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Asked twice: Delete story in story settings opens this dialog over the settings page. Keep the story is the one main button and holds the focus first; Escape and Close do the same.
- Delete the story stays pressable. Pressed before the title is typed exactly, it says Type Under the Lift exactly, as it is on the story, beside the field (press it in Play). Danger ink with its word and the bin icon, never colour alone.
- Says what goes with it in numbers: the chapters, the notes and the class copy. Hidden at once, 30 days in Recently deleted with Undo, then gone for good.

**What it does**
- Asked twice: Delete story in story settings opens this dialog, and Delete the story stays unavailable until the title is typed exactly.
- Keep the story is the safe choice and closes the dialog; Escape and Close do the same. Delete is in danger ink with its word, never colour alone.
- After deleting: the story is hidden at once and waits 30 days in Recently deleted with Undo, then is deleted for good. Class copies and contest entries go with it.
- Desktop and tablets: a dialog in the middle. Phones: a sheet from the bottom.

## D13-EditorFootnotes · Chapter editor: footnotes
- Address: /write/s/:storySlug/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- The agreed editor with Footnote pressed in the formatting bar: the number sits in a soft chip after oranges, and its note box opens under the line with the field ready. Done, Escape or a click outside closes it; Remove takes out the number and its note together.
- Numbers follow the order in the chapter and restart at 1 in every chapter. Every note is listed again under Notes at the end of the paper, each with Edit. Notes don’t count towards the words or the reading time.
- Word and PDF downloads turn each note into a real footnote at the foot of its page.
- Quality check, 4 Dec: the Notes list under the paper showed each note one word a line; it reads as a numbered list again.

**What it does**
- fn in the formatting bar (or Ctrl+Alt+F, as in Word) puts the next number at the cursor and opens a small note box under it, with the field focused (1). Done, Escape or clicking outside closes it. Remove takes out the number and its note together.
- In the text the number sits in a soft chip, so it never looks like typed text. Clicking a number opens its note again; the open one turns solid.
- Numbers follow the order in the chapter and restart at 1 in every chapter. Moving, cutting or pasting text renumbers them by itself.
- Deleting a number with Backspace removes its note too, with Undo (the normal editor Undo).
- A note is plain text up to 600 characters, with italic and links allowed. Notes do not count towards the chapter's words or reading time.
- Every note is also listed under Notes at the end of the paper, in order, each with Edit, so the writer can check them all at once.
- Phone and tablet (2): fn opens the note as a small sheet above the formatting bar, so the keyboard stays up. Done returns to the text after the number.
- Works in Poem mode too (the number sits at the end of the word, never on its own line).
- Pasting from Word or Google Docs keeps their footnotes as ghemotoc footnotes. Each language edition has its own notes, written by the writer.
- Word export (3): each note becomes a real Word footnote at the foot of its page, numbered by Word. PDF does the same; the plain text download lists them under Notes at the chapter end.

## D14-EditorPlay · Chapter editor: play layout
- Address: /write/s/:storySlug/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- The agreed editor with Play chosen in the bar for chapter 5. One story can mix layouts: the chapter list says Play beside it. Four kinds of block: Act or scene, Character, Line and Direction; the block with the caret names its kind in the margin.
- Enter after a line starts the next character, and the next name is guessed from the last two speakers (the faint EO; Tab or Enter takes it). Typing ( starts a direction, and brackets inside a line turn italic by themselves.
- The cast sits on the right, with Add; readers see it on the story page. Switching Prose to Play keeps the words.

**What it does**
- Layout, for every chapter
- Every chapter has Layout at the top of the paper: Prose, Play or Poem (1). One story can mix them: chapter 14 a poem, chapter 16 a short play. The chapter list says each chapter's layout.
- The story's form (Fiction, Non-fiction, Poems, Plays) only sets the layout new chapters start with. A Plays story starts every chapter as Play.
- Switching an existing chapter keeps the words: Prose to Play turns lines that start with a name and a colon into lines, and the rest into directions; Play to Prose writes "Mara: …" paragraphs. Undo puts it back.
- The play blocks
- Four kinds of block: Act or scene (a centred heading, with the place in italics), Character, Line and Direction. The block with the caret shows its kind in the margin.
- Enter after a line starts the next character; Enter after a name goes to its line. A blank Enter on a name turns the block into a direction.
- The next name is guessed from the last two speakers (the faint "ara"), and Tab or Enter accepts it. Typing shows names from the cast that match (2); "Add" puts a new one in the cast.
- Typing ( at the start of a block makes a direction. Brackets inside a line, like (not looking at him), turn italic by themselves.
- Typing or pasting "MARA: Eleven." becomes a name and a line, so text from Word or Google Docs comes in as a play.
- Characters
- The Characters panel holds the cast for the whole story: a name and a short note. It counts each character's lines in this chapter. Renaming a character renames every line, after a check.
- Phone and tablet (3)
- Names sit above their lines. The cast's names sit as chips above the keyboard. The bar swaps to Scene, Name, Line and Direction.
- Must-have for March: Layout per chapter; the four blocks; the cast and name suggestions; Enter and Tab; NAME: paste; Word and PDF export as a script.
- Later: a short scene or a song inside a prose chapter; colour for each character; a script-format PDF for theatres.

## D15-EditorPoem · Chapter editor: poem layout
- Address: /write/s/:storySlug/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- The agreed editor with Poem chosen in the bar, for poem 7 of Notes for a Winter Choir. Every Enter is a new line; two Enters make a stanza, shown by a faint dashed gap while writing.
- Tab indents a line up to four steps. A line too long for the paper wraps with a hanging indent, so readers can tell it is one line. Line numbers every 5 lines in the margin while writing; readers see them only if Line numbers is on.
- This poem, on the right: Left or Centre, Line numbers and the poem’s rating (Same as the book, or higher). The count says lines, stanzas and words.

**What it does**
- Poem in the chapter's Layout (1) changes the paper and the bar. Prose and Play stay one click away.
- Every Enter is a new line, exactly as written. Two Enters make a stanza: a gap, with a faint dashed line only while writing.
- Tab indents the line one step (up to 4), Shift+Tab takes it back. Spaces typed at the start of a line also count as an indent, so pasted poems keep their shape.
- A line too long for the paper wraps with a hanging indent (2): the rest sits indented under it, so readers can tell it is still one line. Nothing ever reflows into the next line.
- Line numbers show every 5 lines in the margin while writing. Readers see them only if This poem › Line numbers is on.
- This poem sets Alignment (Left or Centre) for the chapter. Centre puts every line in the middle and ignores indents.
- Poem title (H) starts another poem in the same chapter, for a chapter that holds a small collection.
- Bold, italic, links and footnotes work as in prose. The count says lines, stanzas and words.
- Phone and tablet (3): the bar holds Italic, Indent, Outdent, Stanza and Centre, above the keyboard.
- Must-have for March: lines kept, stanzas, indents, hanging wrap, Left or Centre, poem titles inside a chapter, pasting from Word or Docs with its shape.
- Later: line numbers for readers (useful for classes: "look at line 12"), stanza numbers, a typewriter view that keeps spaces exactly.
- 29 Nov 2026: in a book of poems the paper says "Poem 14", and This poem gains Rating (same as the book, or higher), see D18 (for Robert's approval).

## D16-NewStoryCategory · New story: Category first (step 1 of 5)
- Address: /write/new
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- From Ady’s and Paty’s trial feedback (29 Nov), redrawn in the agreed look: step 1 asks What are you writing?, with Fiction, Non-fiction, Poetry and Plays as four pick cards and nothing picked (Robert, 27 Nov). They work in Play: one press picks a card, with the 2 px ink edge, the lilac fill and a check.
- Next stays pressable. Pressed with nothing picked it says Pick one to go on, beside the cards (press Next in Play). Language sits right under the category and starts as the language of the site, never Romanian by default.
- The step bar shows all five steps at once, so a new writer sees how short the road is. The preview waits on the right until there is a title.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Step 1 is "What are you writing?": Fiction, Non-fiction, Poetry or Plays, nothing picked (Robert 27 Nov). Next stays active; pressed with nothing picked it says "Pick one to go on".
- Language sits right under the category (Robert 29 Nov): it starts as the language of the site the writer uses, and they can pick another.
- The other steps follow the pick. The basics take tags in the same step (5 steps in all): Category and language; The basics (The book for Poetry); Cover; Who can read it; Labels, rating and AI.
- Fiction: chapters, Set in, the full plan. Non-fiction: chapters, Set in, a plan with sources. Poetry: next board. Plays: scenes in the play layout, a cast list, a plan in acts.
- The language starts as the language of the site, never Romanian by default (bug 8, fixed in PR #724).
- Category can change later in story settings; the steps already done keep what was typed.

## D17-NewPoetry · New story with Poetry: The book (step 2 of 5)
- Address: /write/new
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- Poetry’s own words: The book, Title of the book and About the poems, never who the story is about. No Set in; the language was picked in step 1.
- Suggested for poetry: free verse, sonnets, haiku, love, nature, grief, family, city, memory and prose poems. Suggestions follow the category, so no Dragons or Crime here; one press adds one.
- Every part of a book of poems is a poem: Poem 1, Poem 2 everywhere, each opening in the poem layout (D15). Step 5 sets the rating of the book, and a single poem can be rated higher later (D18). The last button reads Create and write poem one.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Wording for Poetry: "The book", "Title of the book", "About the poems" (never "who the story is about"). No Set in. The language was picked in step 1.
- Suggested for poetry: free verse, sonnets, haiku, love, nature, grief, family, city, memory, prose poems. Tag suggestions follow the category, so no Dragons or Crime here. A suggestion adds itself with one press.
- Every chapter of a book of poems is a poem: "Poem 1", "Poem 2" everywhere (editor, reader, lists, notifications), and it opens in the poem layout (D15).
- Step 5 sets the rating of the book. A single poem can be rated higher later (D18).
- The main button reads "Create and write poem one". Text in en and ro; the Romanian list goes with the bundle.

## D18-Poems · Poems of a book, rating per poem
- Address: /write/s/:storySlug/chapters
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The chapters page for a book of poems: every part is Poem 1, Poem 2, and each row says its rating: Everyone, as the book, or the poem’s own rating and who it is hidden from (Robert, 29 Nov: one poem rated higher never hides the whole book).
- Rating opens a small panel (open in Play on poem 7): Same as the book or higher, never lower. Raising the book lifts the poems with it; lowering the book never lowers a poem rated higher.
- Proposal: Adult isn’t offered to writers under 18 (Lia is 16), so her panel offers Same as the book and Young Adult. For Robert to confirm.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Robert 29 Nov: a rating per poem, so one 18+ poem does not hide the whole book from younger readers.
- Rule: a poem is rated the same as the book, or higher, never lower. Shown on each row: "13+, as the book" or the poem's own rating and who it is hidden from.
- Rating opens a small panel (drawn on poem 7): Same as the book, 16+, 18+. The same choice sits in the editor's This poem box (D15).
- Raising the book's rating above a poem's own lifts that poem with it. Lowering the book never lowers a poem rated higher.
- Reading rules: a chapter is readable when the reader's age band allows max(book rating, chapter rating). Today age_band() checks only the story in RLS; the chapters policy gains the chapter's own rating.
- Per-poem ratings are for Poetry only (Robert 29 Nov: only books of poems have the problem).
- Header: New poem, Download (D19), Book settings, Open the plan (E38).

## D19-StoryDownload · Download on the story
- Address: /write/s/:storySlug/chapters (a dialog)
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Download sits on the story itself, beside Story settings; Settings › Download data stays for everything at once. A dialog over the chapters page.
- What: the whole story with drafts, published chapters only, or one chapter. Format: Word, PDF or Markdown. The main button names the file: Download Word file.
- The file is made on the device where it can be; nothing is emailed. Footnotes become real footnotes in Word and PDF.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Download sits on the story itself, beside Book settings (Ady point 6). Settings › Download data stays for everything at once.
- What: the whole book (drafts included), published parts only, or one part. Format: Word, PDF, Markdown (new, Robert 29 Nov).
- Markdown: one .md file, # title, ## per poem or chapter, line breaks kept with two trailing spaces, indents as non-breaking spaces, stanzas as blank lines, footnotes as [^1].
- PDF keeps indents, uses an emoji fallback font and normal stanza gaps (bug 3, PR #724).
- The file is made on the device where possible; nothing is emailed.

## D20-EditorHistory · Editor history: compare and restore
- Address: /write/s/:storySlug/c/:chapterCode/history
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- History in the formatting bar opens the versions of this chapter on the left: Now, autosaves and every published version marked Published in bold. Versions are kept for 90 days; the published version stays while it is live.
- Picking a version compares it with Now: added words underlined and removed words struck through, with Added and Removed written in the foot, never colour alone.
- Restore this version makes it the draft; Now is kept as a version, so nothing is lost, and readers see it only after Publish. Copy its text copies it plain.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- History in the editor bar opens the list of versions of this poem or chapter (chapter_revisions already stores them): Now, autosaves, and every published version marked Published.
- Picking a version compares it with Now: added lines underlined, removed lines struck through, with words "Added" and "Removed" in the foot, never colour alone. Indents and stanza breaks count as changes.
- "Yesterday, 21:40 only" shows that version alone, as readers saw it.
- Restore this version makes it the current draft; Now is kept as a version, so nothing is lost. Readers see it only after Publish. Copy its text copies it plain.
- Replaces the old "Compare versions" button, which only appeared after a conflict between devices.
- Versions are kept for 90 days (Robert 29 Nov); the published version stays while it is live.

## D21-FirstReaders · First readers
- Address: /write/s/:storySlug/first-readers
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- For nervous new writers (Paty’s feedback, 29 Nov): share a first piece with up to 5 people before publishing and get kind answers instead of public comments or numbers. Offered on the Publish dialog as Share with a few people first.
- Lia is 16, so she can share only with people she follows or classmates, and the private link is off; the page says so in one line. The piece stays private: no search, no profile, no counts.
- Three questions, editable. Answers go only to Lia, in her Inbox.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- For nervous new writers: share a first piece with up to 5 people before publishing, and get kind answers instead of public comments or numbers.
- Offered on the Publish panel (D06) as "Share with a few people first", most visibly on a writer's first story.
- Readers by username, or a private link that works until the writer stops sharing. The piece stays private: no search, no profile, no counts.
- Three questions, editable: What stayed with you? Where did you want more? Which line would you keep? Answers go only to the writer, in Notifications.
- Under-18 writers: only people they already follow or classmates, and the private link is off (safety rules).
- Part of the bundle (Robert 29 Nov: everything from the feedback is enabled).

## D22-StoryStats · Story stats, premium view
- Address: /write/s/:storySlug/stats (from the dashboard and each story: See all stats)
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- The agreed look on the PREMIUM-4 spec: the page top with the story, the period and Compare with the period before; each total says its change in words (up 18%), never colour alone.
- Read-through from chapter 1 to the last; countries and editions and where reads start as bars with the number beside each; the best time as weekday by hour in Romanian time, one colour from light to dark with a key, empty cells meaning fewer than 5. Every chart has Chart or Table.
- Free while we test: until payments exist every writer sees this view with the lilac notice, and adverts stay (one banner at the end). Supporters and earnings says Starts with writer pay. Only the writer sees these; staff don’t.

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Story: one story or Every story. Period: last 7, 30 or 90 days, last 12 months, since chapter 1, or two dates. Compare with the period before shows each total’s change in words (up 18%), never only by colour.
- Read-through: one line, chapter 1 to the last; a chapter with fewer than 5 readers shows “fewer than 5” and no point. Hover or focus a point for the chapter and %.
- Countries and editions, sources: bars with the number beside each. Best time: weekday by hour, Romanian time, one colour from light to dark with a legend; empty cells mean fewer than 5.
- Every chart has Chart or Table; the table holds the same totals for screen readers.
- Supporters and earnings says “Starts with writer pay” until it exists. Download CSV holds the same totals as the screen and no user IDs.
- Only the writer sees these; staff do not. Numbers on the board are an example.

## D23-StoryStatsFree · Story stats, free view
- Address: /write/s/:storySlug/stats
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Write

**What changed**
- For later only: this view starts when Premium closes; while Free while we test is on, everyone sees D22. A free writer keeps what the dashboard shows today: Since chapter 1 and Last 30 days totals and the chapter table.
- Each Premium section keeps its heading and one Premium note in place of numbers: no blurred charts and no made-up numbers. Download CSV and the other periods show the same note when pressed.

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- A free writer keeps everything the dashboard shows today: Since chapter 1 and Last 30 days totals and the chapter table (question 5, recommendation yes).
- Each premium section keeps its heading and shows one premium note in place of numbers: no blurred charts, no fake numbers.
- Download CSV and other periods show the premium note when pressed.
- LATER ONLY: while premium_open_to_all is on, every writer sees D22 with the “Free while we test” notice; this view starts when premium closes.

## E20-Atlas · Story Atlas
- Address: /plan
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Night copy: E20-Atlas-Night

**What changed**
- The plans sit on the agreed Library’s coloured shelves: lilac In progress (planning, drafting, revising, editing), yellow Finished and sky On hold, newest edit first inside each (proposal: one list, grouped by the writer’s own writing status).
- Each plan is a card with an 80 px cover and its words beside it: the writing status in bold, the genre, words against the target as a meter, when it was last edited, and the logline. The writing status is the writer’s own (Planning to On hold), never what readers see.
- New story is the one raspberry button; Make a series sits beside it with the small Free while we test notice (E39). The website Atlas is free at every size.

**What it does**
- Shown as inkwolf. Every story has a plan, published or not; the newest edit comes first. A story opens on At a glance.
- The state in bold is the writer's own writing status (Planning, Drafting, Revising, Editing, Finished, On hold), not what readers see (Ongoing or Completed).
- New story (the one raspberry button) opens New story; its plan starts empty. Write in the top bar also leads here from Writing.
- No stories yet: “Plan your first story”, one line on what the Atlas keeps, and New story.
- The website Atlas is free at every size, so these boards show the website. In the phone and tablet apps the Atlas is premium; free members there get no Atlas (that app state is not designed yet).
- 30 Nov 2026: Make a series joins the header (E39, premium; for Robert’s approval).
- 30 Nov 2026: Make a series joins the header (E39, premium).

## E21-AtlasStory · Story Atlas: at a glance
- Address: /plan/s/:storySlug
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- The agreed Editor workspace: the eight sections in the side column with At a glance in the ink fill, the story switcher above them, and the bar with Search this story, Download, Story page and Write. Everything saves by itself; the bar says Saved.
- The glass hero becomes the lilac hero of the agreed look (nothing on the new look is glass, the top bar included): the cover, the logline in the reading face, the writing status in bold, and the words against the target as a meter beside chapters published and in draft.
- Story details as a two-column form. Title, genre and rating are the story’s own, so a change shows on the story page at once; the rest is private. Character fields add a field to every sheet; Remove hides it and keeps what was written. Delete story is last, in danger ink.

**What it does**
- Shown as inkwolf. The bar on every plan page: Story Atlas › the story, the story switcher, and Search this story. Desktop has the eight sections at the side; tablets and phones have them as tabs.
- Everything saves by itself as the writer types: Saved, or Saving… A failed save says “Not saved. What you typed is still here, and we’ll try again when you next change something.”
- Title, genre and audience are the story's own, so a change here shows on the story page and in story settings at once. Writing status, word target, route, logline and series are private.
- The top band: words against the target, chapters published and in draft, Manage chapters.
- Character fields add a field to every character's sheet in this story; Remove hides it from the sheets but keeps what was written, with Bring back.
- Delete story is the same two-step delete as in story settings; the plan goes with the story.
- Book rules (23 Nov):
- The Atlas opens on the last tab the writer used for this story.
- The hints "New character" and "Add a relationship" show for the first 3 visits, then fold away.
- 29 Nov 2026: plan defaults follow the category, see E38 (for Robert's approval).
- 30 Nov 2026: Download joins the Atlas bar (E43), and a book in a series shows the series at the top of the side menu (E40) (for Robert’s approval).
- 30 Nov 2026: Download joins the Atlas bar (E43), and a book in a series shows the series at the top of the side menu (E40).

## E22-AtlasCharacters · Story Atlas: characters
- Address: /plan/s/:storySlug/characters
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- The list in role order with each role as a small heading (Protagonist to Mentioned only), every character with a circle of initials in one of the pastel fills until a drawn picture passes the check.
- The sheet opens beside the list on the paper; until one is chosen the space says what to do. Filter narrows the list as the writer types; New character is the one raspberry button and opens the new sheet with the name selected.
- The side column on the right gives way to the sheet: this page needs the width (proposal, as on the agreed Editor where the paper is the widest column).

**What it does**
- Shown as inkwolf. Characters in role order (Protagonist, Deuteragonist, Antagonist, Supporting, Minor, Mentioned only), each with a circle of initials until a drawn picture passes the check.
- Filter narrows the list as the writer types, by name or by Also known as; nothing found says No one matches “…”.
- New character (the one raspberry button) adds “New character” at the end and opens its sheet with the name selected.
- Desktop and tablets: the list on the left and the sheet on the right (“Choose a character to open their sheet.” until one is chosen). Phones: the list, then the sheet as its own page with Characters to go back.
- No characters yet: “No characters yet. Add the first with New character.”
- Book rules (23 Nov):
- The "New character" hint shows for the first 3 visits, then folds away.

## E23-AtlasCharacter · Story Atlas: a character
- Address: /plan/s/:storySlug/characters/:characterId
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Mara Rus’s sheet beside the list, Mara marked with the 2 px ink edge. The sheet is one long page of groups with small headings: Basics, Look and voice, Inside, In the story (with the story’s own fields), Relationships, Where she is and What readers see. Every field saves by itself.
- The picture is a drawing only, never a photo of a real person, checked before it shows; until then the initials stay. Relationships read as sentences with the kind as a word in bold, never colour alone.
- What readers see: from which chapter, which parts of the sheet, and Keep private. Delete character is last, in danger ink, and asks first.

**What it does**
- Shown as inkwolf, on Mara Rus. Desktop keeps the list beside the sheet (Mara marked); tablets and phones show the sheet alone with Characters to go back.
- The sheet has four groups (Basics, Look and voice, Inside, In the story) plus the story's own character fields; Add detail adds a field from the same set. Every field saves by itself.
- Picture: a drawing only, never a photo of a real person; checked before it shows (“Your picture is being checked. It shows here once it passes.”), with alt text to describe it. Until then the initials show.
- Relationships are written as sentences and show on both sheets; Add a relationship opens the panel on the next board.
- Appears in comes from each chapter's plan (point of view, present); Mentioned in comes from [[links]] in entries, chapters and notes.
- What readers see: from which chapter, and which parts of the sheet. Keep private hides this one character while Characters is shared.
- Delete character asks “Delete Mara Rus? Their picture goes too, and this can’t be undone.” with Yes, delete and Keep Mara Rus.

## E24-AtlasRelationship · Story Atlas: adding a relationship
- Address: /plan/s/:storySlug/characters/:characterId (Add a relationship)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Add a relationship opens over Mara’s sheet as a dialog. It reads from the first character to the second, so the sentence is spelled out above the fields.
- Here the new one clashes with one already there (Elena Rus as Mara’s sister and her mother). The warning says in words what saving does, and the main button turns to Save anyway; without a clash it reads Add relationship and no warning shows.
- Saved, it shows on both sheets, on the map and, for Parent of or Partner or spouse of, in the family tree.

**What it does**
- Shown as inkwolf. Add a relationship opens over the sheet: a dialog on desktop and tablets, a sheet from the bottom on phones. Esc or Go back closes it.
- The first character is the sheet's own; Relationship lists the twelve kinds plus Custom (your own label, for example “rival of” or “owes a debt to”); Note is optional.
- When the new one clashes with one already there (here: sister and daughter of the same person), a warning in words says what saving does; the button turns to Save anyway. Without a clash the button is Add relationship and no warning shows.
- Saved: “Relationship added.” It shows on both sheets, on the map and, for Parent of or Partner or spouse of, in the family tree.
- Missing a character: “Pick both characters.” Custom with no label: “Write your label for this relationship.”
- Book rules (23 Nov):
- Deleting a relationship has no confirm: "Removed. Undo" shows for 8 seconds. Deleting a character that has links still asks first.

## E25-AtlasConnections · Story Atlas: relationship map
- Address: /plan/s/:storySlug/connections
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Map and Family tree are two views of the same relationships, as segmented buttons. The map places people by family on the left and by circle on the right; Mara has the violet ring. Each person is a link to their sheet.
- Lines differ by style as well as colour (solid, dotted, dashed), and each category chip shows its line sample. The chips work in Play and filter the map and the list together. The list under the map says every relationship in words.
- Add a relationship is the one raspberry button. Delete asks before a relationship goes. The page uses the full width of the paper.

**What it does**
- Shown as inkwolf. Map and Family tree are two views of the same relationships. The map places people by family and circle; Mara (the focus) has a violet ring.
- Each person on the map is a link to their sheet. Lines differ by style, not only colour (solid, dotted, dashed), and the list under the map says every relationship in words.
- Show categories filters the map and the list together (Family, Love, Lineage (makers), Allies, Conflict, Other).
- On tablets and phones the map scrolls sideways inside its own box; the page itself never scrolls sideways.
- Add a relationship (the one raspberry button) works as on a sheet, including the clash warning. Delete asks: Delete “Mara Rus resents Mrs Dobre”? Yes, delete / Keep it.
- Fewer than two characters: “Add at least two characters first, then connect them here.” with Open the characters.
- Book rules (23 Nov):
- The "Add a relationship" hint shows for the first 3 visits, then folds away.

## E26-AtlasFamilyTree · Story Atlas: family tree
- Address: /plan/s/:storySlug/connections (Family tree)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Any character can have a tree: Whose tree picks one, older generations at the top and the chosen person ringed in violet. Each card links to that sheet.
- Built from Parent of, Partner or spouse of and Sibling of; Include turned or made adds makers. Characters with no family links are named under the tree, so nobody silently disappears, and Generations repeats the tree in words.

**What it does**
- Shown as inkwolf. Any character can have a tree: Whose tree picks one; their family is drawn with older generations at the top, the chosen person ringed.
- The tree is built from Parent of and Partner or spouse of; Include turned or made adds makers (for vampires, golems and the like).
- Characters with no family links are named under the tree, so nobody silently disappears. Generations repeats the tree in words for screen readers and small screens.
- Each card is a link to that character's sheet. Add a relationship (the one raspberry button) opens the same panel as on a sheet.
- No family links yet: “No family links yet. Add “Parent of” or “Partner or spouse of” to draw the tree.”

## E27-AtlasWorld · Story Atlas: story world
- Address: /plan/s/:storySlug/world/:entryId
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Sections and their entries on the left of the paper, the open entry on the right reading like a page in the reading face (Literata), with Edit and More above it. Sections start as Premise and themes to Glossary; the writer renames, reorders, adds and deletes them through Manage sections.
- [[Links]] to a character, entry or chapter show as links in the text and are listed under the entry. Rules I must keep sit in the yellow box of the agreed look.
- What readers see: from which chapter the entry shows while the story world is shared, or Keep private. New entry is the one raspberry button.

**What it does**
- Shown as inkwolf, reading the entry Turda salt mine. Sections start as Premise and themes, World and places, Magic and rules, Cosmology and belief, Factions and organisations, History and Glossary; the writer renames, reorders, adds and deletes them.
- Manage sections: drag, or Up and Down; only an empty section can be deleted (“Move or delete its entries first”).
- An entry reads like a page. Edit turns it into Title, Tags, Section and Text (bold, italic, lists, headings and links) and saves by itself: “Editing: changes save by themselves.”
- [[Double square brackets]] link to a character, entry or chapter by name; the links show under the entry and on the other side under Mentioned in. A name not found yet shows “not found yet”.
- What readers see: from which chapter this entry shows while the story world is shared, or Keep private. More holds Delete entry (asks once, can't be undone).

## E28-AtlasStoryline · Story Atlas: storyline board
- Address: /plan/s/:storySlug/storyline
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Board, Timeline and Point of view are three views of the storyline as segmented buttons. On the board each act is a column on the Isabelline box and each chapter a white card: published or draft in bold, the number, the title as a link to the editor, who tells it and the words.
- Chapter 9 has just been dragged into Act 3, so it has the 2 px ink edge and says Becomes chapter 11. A published chapter asks first, in words: Move it or Put it back (both work in Play). Readers keep their place and their comments either way.
- Every card can be moved without dragging: its More menu has Earlier, Later, Previous act and Next act, and the keyboard picks a card up with Space. Add act is quiet here, so the question keeps the one raspberry button.

**What it does**
- Shown as inkwolf. Live in Play: Keep the order and Move it close the question; the menu on chapter 12 opens it again.
- Chapters sit in their acts in book order; each card says the plan status in bold, the title (a link to the editor), the point of view, the words, and Published or Draft.
- Move a card by dragging, or with its menu: Earlier, Later, Previous act, Next act. Moving a published chapter asks “Change the order readers see?” first (Keep the order / Move it). A failed move says so and the board shows the saved order.
- Add act adds a column; Add chapter adds an empty chapter to that act and opens it. No act holds chapters not given one.
- The board scrolls sideways inside its box on tablets and phones. Board, Timeline and Point-of-view lanes are three views of the same chapters.
- Book rules (23 Nov):
- Dragging answers within 100 ms: the card lifts and the gap shows where it lands.

## E29-AtlasTimeline · Story Atlas: timeline
- Address: /plan/s/:storySlug/storyline (Timeline)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Events and dated chapters, earliest first, as a list with the dates hanging on the left in the reading face and a thread down the middle. A chapter is a filled dot, an event a ring, and the kind is also a word, so nothing rests on the shape alone.
- The date is shown as the writer typed it (1974, October, March) and the sort value under it places it. A chapter takes its place from the date and sort value in its plan; a chapter title links to the editor.
- Add an event sits in the side column with Add event as the one raspberry button. The sky box names the chapters without a date and Show them lists them.

**What it does**
- Shown as inkwolf. Events the writer adds and chapters with an in-world date sit in one list, earliest first, by sort value; the date shows as written (“October”, “1974”).
- A chapter's place comes from the In-world date and Sort value in its plan; chapters without one are counted under the list, with Show them.
- Add an event: Title and Sort value are required (“Give the event a title.”, “Give the event a number to sort by, such as 2055.3.”). Add event is the one raspberry button.
- More on an event: Edit (in place, with Done) and Delete (“Delete “…” for good?” Yes, delete it / Keep it). Chapters are edited in the editor.
- Kind is a word (Event, Chapter), never a colour alone.

## E30-AtlasLanes · Story Atlas: point of view
- Address: /plan/s/:storySlug/storyline (Point-of-view lanes)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Point of view shows who tells the story: first the share of chapters for each voice as bars with the numbers written beside them, then one lane per voice across the 16 chapters in book order, with the acts over the top.
- Where a character tells a chapter, its lane has a filled square with the chapter number in white; empty places keep a faint outline so the gaps read as gaps. It is a real table, so a screen reader hears “tells it” for each.
- One plain line names what stands out: the longest run in one voice, and who tells only one chapter. The chapter numbers link nowhere new; titles show on hover and in the board.

**What it does**
- Shown as inkwolf. One row per chapter in book order and one column per point-of-view character; the mark is the words “tells it”, never colour alone.
- The counts above the table say how the telling is shared. The point of view comes from each chapter's plan.
- On tablets and phones the table scrolls sideways inside its own box, with the chapter column first.
- No chapter has a point of view yet: “No chapter has a point of view yet. Pick one in each chapter’s plan.” No chapters: “This story has no chapters yet.”

## E31-AtlasIdeas · Story Atlas: questions and ideas
- Address: /plan/s/:storySlug/ideas
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Jot it down sits at the top on the Isabelline box: the kind as segmented buttons, one line of text and Add, the one raspberry button. Enter adds it too.
- Each note has a tick box that works in Play, the kind as a word in bold and what it is about as a link (a character or an entry, where it also shows under Mentioned in). Done notes keep the day and what came of it.
- Open, Done and Both are segmented buttons that work in Play; Both is chosen here so all six show. The side column counts the notes by kind.

**What it does**
- Shown as inkwolf. Jot it down: pick Question, Idea, To-do or Decision, write one line, press Enter or Add (the one raspberry button). Empty: “Write something first.”
- Tick a note to mark it done; it shows “Done on 2 Nov” and the outcome the writer added (Action or outcome). Untick to open it again.
- Show: Open, Done or Both, each with its count. Empty views say “Nothing open. Everything is ticked off, or there’s nothing yet.”, “Nothing ticked off yet.” or “No notes yet. Add the first above.”
- Delete (the bin) asks “Delete “…”? This can’t be undone.” with Yes, delete it and Keep it. The type is a word in bold, never colour alone.

## E32-AtlasMarketing · Story Atlas: marketing
- Address: /plan/s/:storySlug/marketing
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- The pitch and Getting it out as two groups of fields on the paper, saving by themselves: the back-cover blurb with its count, comparable titles, hooks and keywords, the query pitch and launch notes. Use on the story page copies the blurb there in one press.
- The side column shows the back cover as it would print: a 2:3 plum card with the title, logline, blurb and comparable titles in white, and Download PNG under it.
- The QR code box picks where the code leads (the story page, the story world or the profile), shows the address in words and downloads as PNG or SVG. The code stays dark on white at night so phones can read it.

**What it does**
- Shown as inkwolf. Live in Play: Back cover shows and hides the preview.
- The pitch and Getting it out are private notes that save by themselves; the logline and route are shared with At a glance, and the genre and audience come from the story.
- Back cover lays out the title, logline, blurb and comparable titles like the back of a book; with nothing written it says “Write a logline, a blurb or comparable titles and they’ll show here.”
- QR code: pick where it goes (the story page; the story's world when it is shared; the profile), then Download PNG or SVG. It works only while the story is published.

## E33-AtlasReaders · Story Atlas: what readers see
- Address: /plan/s/:storySlug/readers
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- One page says what readers can see. Five areas each have a switch that works in Play (three are on, as the side column counts); an area that is on shows on the story page under Shared by the writer.
- Under the switches, each character’s line says from which chapter readers see them and which parts of the sheet, or Kept private in bold. Change opens the sheet at What readers see. Readers who haven’t reached a chapter don’t see what starts there.
- Preview as a reader is the one raspberry button and opens the story page’s shared plan as a reader at chapter 14 would see it. The side column shows the three links readers get.

**What it does**
- Shown as inkwolf. Nothing is shared until the writer turns an area on (Characters, Relationship map, Family tree, Story world, Timeline). An area that's on shows on the story page under Shared by the writer.
- Spoilers stay safe: each character, relationship and entry shows from a chapter the writer picks (The start, or Chapter N); a reader who hasn't reached it doesn't see it. Characters also choose the parts of the sheet (Basics, Look and voice, Inside, In the story, Notes).
- Keep private on a character, relationship or entry holds that one thing back even while its area is on.
- Preview as a reader (the one raspberry button) opens the story's world as readers see it. A story not published yet says “Your story isn’t published yet, so readers can’t see any of this yet.”
- A failed save says “That wasn’t saved. Check your connection and try again.”

## E34-AtlasSearch · Story Atlas: search this story
- Address: /plan/s/:storySlug/search
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Search this story in the bar finds a word in the whole plan and in the chapters. Results come in groups with their count (characters, story world entries, chapters, questions and ideas, timeline events), each a link to where it is.
- The word is marked in each line in the yellow of the agreed look, and the line is cut with … where it runs on. No section is current in the side column while searching.
- The side column narrows the search by part, all ticked to start.

**What it does**
- Shown as inkwolf, after searching “register”. Search this story sits in the bar on every plan page and looks only inside this one story's plan and chapters.
- Results are grouped by kind with a count each (Characters, Story world entries, Chapters, Scenes, Questions and ideas, Timeline events, Marketing notes); the match is highlighted, and each result links to where it is.
- Too short: “Type at least 2 letters to search.” Nothing found: “Nothing in this story matches “…”.” A failure says “We couldn’t search the story. Check your connection and try again.”
- The count line is announced to screen readers when results arrive.

## E35-AtlasPreview · Shared plan: characters, as a reader sees it
- Address: /s/:storySlug (Shared by the writer: Characters)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- What Preview as a reader opens, and what a reader finds from the story page: the story’s world in the agreed page look, with Characters, Map and World as tabs, and the story with the reader’s place and Keep reading in the side column.
- Only what the writer turned on, and only up to the chapter reached: Lia is at chapter 14, so 8 of the 9 shared characters show; Ilie Pavel is kept private and never shows.
- Each character is a card with the circle of initials, the name, the role and one line, as a link to the character’s page.

**What it does**
- Shown as Lia, a reader at chapter 14. Readers open it from the story page (Shared by the writer); only the areas the writer turned on show as tabs (here Characters, Map and World).
- A character shows only from the chapter the writer picked, so readers never meet a spoiler before they reach it. Characters kept private never show (here Ilie Pavel and Ana Pavel).
- The writer's Preview as a reader is this page with one line on top: “This is what readers see. Anything marked with a chapter shows only once a reader has reached it.”
- Nothing shared yet: “No characters to show yet.” A story that isn't available: “This isn’t available. The writer may not share it, or the story isn’t available any more.”

## E36-AtlasPreviewWorld · Shared plan: the world, as a reader sees it
- Address: /s/:storySlug (Shared by the writer: World)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- An entry of the story world in reading mode: the section as a kicker, the title, and the text in the reading face (Literata), with links only to other shared entries.
- Rules the writer keeps for themselves stay private; what readers get is the entry text the writer shares, from the chapter they picked (here chapter 4).
- More from the world lists the other shared entries in words with their section, never tiny pictures.

**What it does**
- Shown as Lia. An entry reads like a page: its section, title and text, without the writer's tags, [[links]] or private notes such as “Rules I must keep”.
- Entries the reader hasn't reached yet, and entries kept private, are left out of More from the world.
- Nothing shared yet: “Nothing from the story’s world to show yet.”

## E37-AtlasPreviewCharacter · Shared plan: a character, as a reader sees it
- Address: /s/:storySlug (Shared by the writer: a character)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- A character’s page as a reader sees it: the large circle of initials, the name, the role, the age and pronouns, then only the parts of the sheet the writer opened (here Basics and Look and voice).
- Basics is a list of labels and values with a hairline between rows; Look and voice reads as a paragraph. Connections are sentences with the kind as a word in bold.
- Nothing from chapters the reader hasn’t reached shows, and nothing marked Keep private. Back to characters is a link at the top.

**What it does**
- Shown as Lia. Only the parts of the sheet the writer opened (here Basics, and Look and voice) and the connections that are shared; Inside and In the story stay private.
- The writer's drawn picture shows once it has passed the check; until then, the initials.
- Connections link to the other character's page when that character is shared too. A character not shown says “This character isn’t shown here.”

## E38-AtlasPoetry · Story Atlas: a book of poems
- Address: /plan/s/:storySlug
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- A plan starts with the sections its category needs: a book of poems has Notes and Order of poems instead of Characters, Relationships and Story world, and Add Characters and Relationships brings them in if a book needs them (proposal for the other categories in the side column).
- At a glance counts poems against the target in the yellow box and the hero, with lines and what is out. Book details keep the kind of poems, the rating (Adult isn’t offered to a writer under 18) and the target in poems, lines or words.
- Parts of the book are private groups of poems; readers see them only if they show as headings. Notes are five sections with a count and a line each.

**What it does**
- From Ady’s and Paty’s trial feedback, Robert 29 Nov 2026. For Robert’s approval; not sent to Builder (2).
- Plan defaults now follow the category (Ady point 4b). Today every plan gets 90,000 words, Acts I to III and Premise, World, Magic, Cosmology, Factions, History, Glossary.
- Poetry: target 30 poems (unit can be poems, lines or words); Sections Part one to three; Notes: Themes, Images and motifs, Forms, People and places, Sources and epigraphs. Characters and Relationships off, with Add.
- Plays: target 20,000 words; Act I and Act II; Notes: Premise, Setting, Staging and sound, Props, Glossary. Characters called Cast.
- Non-fiction: target 50,000 words; Part one to three; Notes: Argument, Sources, People, Places, Timeline, Glossary. Characters called People.
- Fiction: as today, 90,000 words, Act I to III; Magic, Cosmology and Factions only when a fantasy or science-fiction genre is picked.
- Defaults only seed a new plan; the writer can rename, add or remove anything. Changing category later never deletes notes.

## E39-SeriesNew · Story Atlas: make a series
- Address: /plan (a dialog)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Make a series opens over the Atlas home as a dialog. Books in a series share one Atlas: a character or place is written once and stays the same in every book.
- The name comes first; since two plans already call the series “Salt Mine”, both books are ticked and numbered. The list is words only (no tiny covers), each with its writing status, and the order can change with Earlier and Later.
- Next: what the books bring is the one raspberry button and leads to E41; Cancel closes. The small Free while we test notice stays under the buttons.

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Make a series on the Atlas list opens this dialog: a name (up to 120 characters) and the writer’s own stories, ticked and put in order (Earlier and Later, or drag).
- A story is in one series at most; stories already in another series show which one and cannot be ticked.
- When old plans share a series name (story_plans.series_name), the dialog suggests it and ticks those books. Nothing is made until the writer presses Next.
- Next opens “What the books bring” for each book that has its own items (E41).
- Premium (atlas_series). Now open to everyone with the “Free while we test” notice (Robert 30 Nov).

## E40-SeriesAtlas · Story Atlas: a series
- Address: /plan/series/:seriesSlug
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- The series has its own Atlas home: the series name sits above the sections in the ink fill, and the story switcher reads The Salt Mine books (series). Download, Series page and Series settings are in the bar.
- Books, in order, as cards with the cover, Book 1 and Book 2, the writing status in bold and how many characters come from the series. Earlier and Later change the order; Add a story is the one raspberry button.
- Shared by the series lists what every book uses, with counts and a line each; storyline, chapter plans and the marketing page stay with each book. The side column links to the series page readers see (B20).

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- The series sits at the top of the Atlas side menu for each of its books, and in the story switcher as “(series)”.
- Books in order, with what each uses from the series. Earlier and Later change the order readers see on the series page.
- Shared by the series: characters, relationships and family tree, Story world, Ideas. Storyline, chapter plans and the marketing page stay with each book.
- Add a story runs E41 for that story. Series settings: rename, show on the reader page or not, leave or delete the series (books and items are kept).
- After a downgrade the series stays and reads as before; only adding new series items stops, with the premium note.

## E41-SeriesMoveKeep · Story Atlas: what a new book brings
- Address: /plan/series/:seriesSlug/add
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Adding book 2 asks, item by item, what moves into the series Atlas and what stays in the book. Nothing is merged unless the writer chooses it.
- Same name: the two Mara Rus sheets side by side, the lines that differ marked Differs in bold. Merge into one, Keep both or Use the series one here are three choices that work in Play; nothing from the book is lost.
- Other items each have Move into the series or Keep in the book as segmented buttons, with Move every item and Keep every item above. Add to the series is the one raspberry button.

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Same-name items come first, side by side: the series one and the book’s one, field by field. Choices: Merge into one (then pick each differing line), Keep both (the book’s one gets “(book 2)”), or Use the series one here (the book’s notes go to Ideas).
- Other items: Move into the series or Keep in the book, one by one or Move every item / Keep every item. Default: move characters and places, keep ideas.
- Nothing is merged or moved without this step. Leaving a series later gives the book a copy of every series item it used, so its reader pages never break.

## E42-AtlasFromSeries · Story Atlas: characters from the series
- Address: /plan/s/:storySlug/characters
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- A book in a series lists its characters with where each comes from, as words in bold: From the series or This book only. Everyone in this book, From the series and This book only filter the list.
- New character is the one raspberry button; Add from the series brings in a series character this book doesn’t use yet. A change to a series character shows in every book.
- The 3 new characters have their own circles of initials until a drawn picture passes the check.

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Every list (Characters, Relationships, Story world, Ideas) mixes the series items the book uses with its own, each labelled From the series or This book only, in words, never by colour alone.
- A filter shows all, series only or this book only. Add from the series picks series items this book does not use yet.
- Editing a series item from any book changes it in every book; the character page says “Shared with 2 books” above Save.
- Readers see “From the series · The Salt Mine books” on the book’s reader Atlas pages.

## E43-AtlasDownload · Story Atlas: download
- Address: /plan/s/:storySlug (a dialog; also on the series Atlas)
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Download opens a dialog: this book or the whole series, then the parts to include as ticks with one line each, then Pictures and Private notes as switches that work in Play.
- Only pictures that passed the picture check go in; others show initials. Private notes are off to start, so the file is safe to send to an editor.
- The file is a PDF made on this device, named with the series and the date; ghemotoc keeps no copy. Download PDF is the one raspberry button. The Atlas is free on the website, so no premium notice shows here (Robert, 1 Dec).

**What it does**
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- Download on the Atlas opens this. What: This book or Whole series (only for a book in a series). Parts: all ticked by default. Pictures on and Private notes on by default.
- Made on the device with the existing PDF builder (planToPdf.ts, pdfmake loaded only now), same fonts as the story PDF, ș and ț right, emoji font only when needed.
- Pictures still waiting for the picture check print as initials. The file name is the title, “Atlas” and the date.
- Premium (atlas_pdf): now open with the “Free while we test” notice; once premium closes, a free writer pressing Download sees the premium note (E44). Settings › Download data keeps the plan file free for everyone.

## E44-PremiumNote · Premium note
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Story Atlas

**What changed**
- Now: every premium feature is open to everyone and carries the small Free while we test notice with one link. Later, once payments exist: one plain note under the place the writer pressed, naming the feature or the limit, never a pop-up.
- The examples use what is decided: Story stats beyond the dashboard totals, series, and the bookshelf limit (the free plan keeps 3 shelves of 10; Pro 10 shelves; Premium no limit, Robert 4 Dec).
- The Story Atlas is free on the website and in the desktop app, and comes with premium in the phone and tablet apps (Robert, 1 Dec), so the old Atlas limits (5 characters and so on) are gone from the website.

**What it does**
- Used everywhere a free account meets a premium feature or a limit.
- Robert, PITCH thread, 30 Nov 2026 08:42 UTC; spec https://claude.ai/artifact/T7RShs71Zb2YecrjZaPXVo. Robert sent PREMIUM-1 to 4 to Builder (2) on 30 Nov; build to these boards. Until payments exist (premium_open_to_all on) every premium feature is open and shows the “Free while we test” notice; ads stay.
- One shape: the Premium label, one sentence naming the limit or the feature, one link (What premium adds), and when a limit is met, a line that nothing made before is lost.
- Buttons stay active (book rule: no greyed-out buttons). Pressing one shows the note right under it; it never covers the writer’s work.
- No blurred charts, no fake numbers, no coloured left bar (Robert 29 Nov).
- Free limits, enforced only once premium closes: 5 characters, 30 Story world entries, 10 ideas, 3 detail groups per character, 3 acts (Robert 30 Nov). The cap of 12 on groups and acts goes now, for everyone.
- NOW (premium_open_to_all on): no Premium note anywhere. Each premium feature shows the small “Free while we test. X will be part of premium later.” notice with What premium adds, under the page title or above the main button.
- Counts show before the limit too, once premium closes: “5 of 5 characters on the free plan”.

## F01-Together · Together: the forums
- Address: /forums
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Night copy: F01-Together-Night

**What changed**
- Derived from the agreed Home: the forums by group in the main column, with New for you, the prompt of the week, spaces and the rules in the 400 px side column. The one raspberry button is New thread; Mark all as read sits beside it.
- The dot before each forum is gone (Robert, 4 Dec 13:32 UTC: new things are words, never dots): a forum with posts since the last visit says New posts in bold at the start of its line, and New for you counts the new posts in bold.
- Each forum row keeps today’s parts: name and line, subforums, threads and posts, and the latest thread with the writer’s circle, who and when. The banner sits after the first group and the box advert at the foot of the side column, as the advert rule says.
- Proposal: the prompt of the week (approved engagement idea, 4 Dec) shows here too, in the yellow box, with a way into its thread in Contests. Pinned guides come from the official ghemotoc account, since staff accounts are view-only on the main site (Robert, 1 Dec).

**What it does**
- The Together tab: forums by group (Writing craft, Reading, Essays and true stories, Community) with spaces and the class beside them. Anyone can read the forums, signed in or not.
- New thread (the one raspberry button) opens New thread with the forum to pick first. Signed out, it reads Log in to post and opens Log in; Mark all as read and New for you are not shown.
- Each forum row: New posts in bold at the start of its line when there are posts since the last visit (Robert, 4 Dec: new things are words, never dots), the name with its line, subforums as links, the counts, then the latest thread with who and when.
- Mark all as read clears every New posts and New for you. Search the forums opens results for threads and posts (thread titles first).
- New for you lists followed and joined threads with new posts, oldest unread first, with how many are new in bold.
- Spaces: the four most active spaces the member can see, then Class for a member of a class space (only its members see it). Create a space and See 37 spaces under them.
- Age groups: a member under 16 sees only under-16 spaces and adults see an under-16 space only if its owner opened it to everybody. Adults can never message anyone under 16.
- Adverts: a 728 × 90 banner after the first group and a responsive box at the foot of the side column (phones: 320 × 100). The same for everyone; never in class spaces.
- Desktop: two columns. Tablets and phones: one column in the order search, New for you, the forums, spaces, class, rules; forum rows stack their counts and latest thread under the name.

## F02-ForumSearch · Together: search the forums
- Address: /forums/search
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together

**What changed**
- Derived from the agreed search results: the words stay in the field and Search is the one raspberry button. Thread titles come first, then posts, each with what it is in bold (Thread, Post 3), where, who and when.
- The filters move to the side column as plain choices that apply at once: Forum, Author and Sort. Matching words are marked in yellow, with the words themselves unchanged.
- Six results show with Show more results; the banner sits after the results, never between them.

**What it does**
- Opened from Search the forums on Together, a forum or a space. The words stay in the field; Search (the raspberry button) or Enter runs it again.
- Forum (Any forum or one forum), Author (a pen name) and Sort (Best match, Newest first, Most replies) narrow the results at once, without a separate Apply.
- Results: thread titles first, then posts. A thread shows its forum, who started it, when and the replies; a post shows its number in the thread. Each opens the thread at that post.
- Show more results adds the next 20 below. Posts in class spaces and in spaces the member can't read never show; nor do posts by blocked members.
- No results: “Nothing matches “prologue”. Try fewer words or Any forum.” with the field kept. Signed out, search works the same.
- Adverts: one 728 × 90 banner after the results (phones: 320 × 100). Filters wrap onto two or three lines on tablets and phones.

## F03-Forum · Together: one forum
- Address: /forums/:forumSlug
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together

**What changed**
- The forum’s name, group and counts and its moderators’ line at the top, with New thread as the one raspberry button and Mark as read beside it.
- Subforums use the same rows as Together. Threads keep pinned first on the Isabelline box, with Pinned and Locked in bold words; each row has the starter’s circle, the title, the last reply, the replies and how many are new in bold.
- The sort is segmented buttons beside the Threads heading. Before posting here and the box advert sit in the side column; the rule line links to the guidelines.

**What it does**
- One forum: its name, group and counts, the line its moderators wrote, then subforums and threads. New thread (raspberry) opens New thread with this forum already picked.
- Threads: pinned first (Pinned and Locked in bold in the facts line), then by Latest activity, Newest threads or Most replies. A thread with posts since the last visit says how many are new in bold.
- Locked threads can be read but not answered. Show more threads adds the next 20; the line beside it says how many show.
- Mark as read clears the new counts here and New posts on Together. Signed out: the same page with Log in to post in place of New thread.
- Adverts: a responsive box in the side column on desktop; a 728 × 90 banner after the threads on tablets (phones: 320 × 100).
- Desktop: threads with the posting rules beside them. Tablets and phones: one column; the sort sits beside the Threads heading.

## F04-ForumNew · Together: new thread
- Address: /forums/:forumSlug/new
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The form sits on the Isabelline box, as the agreed editor’s side boxes: Forum first (picked here from Together), then the title and the first post with the formatting bar (Bold, Italic, Link, Quote, List).
- Post the thread is the one raspberry button and is never greyed out: pressed with the title empty it says Add a title. beside the field and outlines it (press it in Play). Preview and Cancel sit beside it, on the left.
- Before you post moves to the side column with the guidelines link; the line under the box keeps the forum’s own limit.

**What it does**
- Opened from New thread on Together (the forum is picked here) or on a forum (already picked). Tablets and phones use the typing header: Back and the title, no tab bar.
- Title and the first post are needed. Post the thread (raspberry) says what is missing in words above itself (Add a title. Write the first post.) and moves the focus to the first one.
- The formatting bar: Bold, Italic, Link, Quote and List. Preview shows the post as it will look, with Edit to come back. Up to 2,000 words in First chapters; the line under the box says so.
- Cancel with words typed asks once: Leave without posting? (Keep writing / Leave). A draft is kept on this device until it is posted.
- Posts are checked like comments. A post with a phone number, email or street address is held with a line asking to take it out.
- Desktop: the form with Before you post beside it. Tablets and phones: one column, Before you post under the buttons.
- Book rules (23 Nov):
- Post the thread is never greyed out: pressed with a field missing, it says what is missing beside that field.

## F05-Thread · Together: a thread
- Address: /forums/:forumSlug/:threadNumber
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Posts follow the agreed reader comments: the writer’s circle on the left, the words on the Isabelline box in 17 px Inter for long reading, a quoted post on white inside it. Thread starter is a bold word; each post keeps Edited and its #number link.
- Live in Play: Following turns into Follow thread and back, and the upvote on post 23 counts up and back. Lia’s earlier upvote on post 3 shows in the ink fill. More holds Downvote (private), Add to quotes and Report.
- Show 18 more replies and New since the last visit are lines across the thread; First new post jumps to the second. The reply box keeps the quoted posts, Don’t bump and Preview, with Post reply as the one raspberry button.
- The thread’s numbers, how votes work, Something wrong? and the box advert sit in the side column.

**What it does**
- Live in Play: Following turns into Follow thread and back; the upvote on post 23 counts up and back.
- Posts oldest first. The opening posts show, then Show 18 more replies, then a line New since the last visit with the new posts; First new post jumps to that line.
- Each post: avatar, pen name (a link to the profile), Thread starter in bold for the person who started it, a short line (stories or poems), when, Edited, and #number (a link to that post).
- Under each post: Upvote with its count (everyone sees upvotes), Quote (adds the post to the reply box), and More: Downvote (private, never a score), Add to quotes and Report.
- Reply: quoted posts show above the box with Remove quotes; Don’t bump keeps the thread where it is in the list; Post reply (raspberry) adds the reply at the end and clears the box.
- Following brings a notification for new replies (Notifications settings choose how often). Following is on for anyone who posts in the thread.
- Locked thread: the reply box is replaced by “This thread is locked” with who locked it, when and why (for example, a prompt that has ended), and a link to the new thread when there is one.
- Signed out: posts and votes show; Reply reads Log in to reply. Posts by blocked members fold into “Post hidden (you blocked this member)” with Show anyway.
- Adverts: a responsive box in the side column on desktop; a 728 × 90 banner after the reply box on tablets (phones: 320 × 100). Never in class spaces.
- Book rules (23 Nov):
- Like answers within 100 ms. Deleting your own post shows "Removed. Undo" for 8 seconds.

## F06-Spaces · Together: spaces
- Address: /spaces
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Home lists: Joined first, then More spaces by Latest activity, Most members or Newest, each space with its banner colour as a tile, never initials or a face, its facts and its line.
- Create a space is the one raspberry button. Joined is the calm pressed button with its check; Join and Ask to join are quiet. Live in Play: Ask to join on Essay Club turns into Asked.
- Class 9B shows under Joined for its pupils only, with Private in its facts, and opens the class. The line under More spaces says which age group Lia sees. One banner after the lists; How spaces work sits in the side column.

**What it does**
- Every space the member can see: Joined first (with Class 9B for its members), then More spaces by Latest activity, Most members or Newest. Create a space (raspberry) opens the form.
- A space without a logo shows no picture at all; lists show its banner colour as a small tile, never initials or a face.
- Join adds the member at once (spaces that take anyone); Ask to join sends a request the owner or a moderator approves, and the button reads Asked until then.
- Age groups: the line under More spaces says which group the member sees (16 and over here). Under-16s see only under-16 spaces; adults see an under-16 space only if its owner opened it to everybody.
- Class spaces never show in More spaces: only their pupils and teacher see them, under Joined.
- Show 20 more adds the next twenty. Adverts: one banner after the lists (never on class spaces).

## F07-SpaceNew · Together: create a space
- Address: /spaces/new
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Settings board: the sections on the left (About, Look, Who can join and post, Moderators) with How it shows in lists under them, and the cards on the Isabelline box. Create space is the one raspberry button, in the save bar at the foot.
- Kind of space: Open space is picked; Class space is dimmed for Lia (16), with Needs a Teacher badge and How class spaces work. The name is checked as it is typed: This name is free, with a check.
- Live in Play: the banner swatches are a radio group, and the tile in How it shows in lists takes the picked colour. Who can post and How people join are choices with a line each.
- Moderators get Posts, Members and Settings only: no Mail power, since writing to every member is for the ghemotoc team through Moderator mail (decided 28 Nov 2026).

**What it does**
- Opened from Create a space. Shown as Lia (16): Class space is greyed out with Needs a Teacher badge; a teacher sees it as a choice and goes to Create a class space.
- Name is checked as it is typed (✓ This name is free, or “Another space has this name. Try another.”). Name, Description and Rules are needed; Create space (raspberry) says what is missing in words.
- Logo and banner pictures are checked before they show; until then the space shows its banner colour. No logo means no picture, never initials or a face.
- Age groups follow the owner: under 16, the space takes under-16s and the owner picks who can read (only members, or everybody); 16 or over, it takes members 16 and over and anyone can read it.
- Moderators get the powers ticked beside their name (Posts, Members, Settings, Mail). They must accept the invitation before the powers start. Every action is logged.
- Creating the space opens it with a notice: Your space is ready. Share the link or invite members.
- Desktop: the form with how the space shows in lists beside it. Tablets and phones: one column; swatches wrap.

## F08-Space · Together: one space
- Address: /spaces/:spaceSlug
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The banner colour runs across the top as a band (no logo means no picture), then the name, the facts in one line (who can read, the age group, who can post, members and the owner), the line, and New thread as the one raspberry button.
- Live in Play: Joined is the pressed button with its check; pressing it asks Leave Fantasy writers’ circle?, with Stay and Leave. More holds Share, Report the space and Leave.
- Threads work as in a forum, two pinned on the Isabelline box, new counts in bold. Space rules, Who runs it and the box advert sit in the side column; class spaces never show ads.

**What it does**
- Shown as Lia, a member. The banner (a colour or a checked picture), the name, the facts (who can read, the age group, who can post, members, the owner), the line, then threads.
- New thread (raspberry) opens New thread in this space. Joined is pressed; pressing it asks Leave Fantasy writers’ circle? (Stay / Leave). More: Share (copies the link), Report the space, Leave.
- Not a member: Join space (or Ask to join when the owner approves each request) takes the raspberry place, with the line “Only members can post here. The owner checks each request.” Signed out: Log in to join.
- Threads work as in a forum: pinned first, then Latest activity, Newest threads or Most replies; new counts in bold; Show more threads adds 20.
- Owners and moderators also get the space sections (Threads, Settings, Members, Moderation log) under the header.
- Adverts: open spaces show a responsive box in the side column (tablets and phones: a banner after the threads). Class spaces never show ads.
- Desktop: threads with Space rules and Who runs it beside them. Tablets and phones: one column, rules and moderators after the threads.

## F09-SpacePost · Together: new thread in a space
- Address: /spaces/:spaceSlug/new
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The same form as a new forum thread (F04) without the forum picker: the thread goes in this space. Post the thread says what is missing beside the field (press it in Play).
- The space rules sit in the side column with See the space. Class spaces use this page too, with the class rules and no adverts anywhere.

**What it does**
- The same form as a new forum thread, without the forum picker: the thread goes in this space. The space rules sit beside the form (under it on tablets and phones).
- Only members can post in a members-only space; others never reach this page (New thread reads Join to post).
- Title and first post are needed; Post the thread (raspberry) names what is missing. Preview shows the post first. Cancel with words typed asks once before leaving.
- Class spaces use this page too, with the class rules beside it and no ads anywhere.

## F10-SpaceSettings · Together: space settings
- Address: /spaces/:spaceSlug/settings
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Settings board: the space’s sections on the left (Threads, Settings, Members, Moderation log) with Settings in the ink fill, How it shows in lists under them, and cards on the Isabelline box.
- The age group shows as a fact that can’t change: it comes from the owner’s age when the space was made. Moderators keep their ticked powers (Posts, Members, Settings), Remove and Add by pen name; there is no Mail power (decided 28 Nov 2026).
- Hand the space over sends a request the new owner accepts first. Save changes is the one raspberry button, in the save bar at the foot, with what is waiting beside it.

**What it does**
- Shown as inkwolf, the owner. The space sections (Threads, Settings, Members, Moderation log) sit under the title; Settings is open.
- Changes wait in a bar at the foot: Save changes (raspberry). Saved: a short toast “Changes saved.” Leaving with unsaved changes asks once (Save / Leave without saving).
- Name and rules changes show to members at once and are logged. A new logo or banner picture is checked before it shows; the old one stays until then.
- The age group can’t be changed: it comes from the owner’s age when the space was made. When a member turns 16 they stay in the spaces they joined before, but can’t join under-16 spaces.
- Moderators: tick or untick powers, Remove, or add by pen name (they accept first). Hand the space over sends a request; the new owner must accept, and only one hand-over can wait at a time.
- Class spaces have their own settings: grade, school, class points (on or off, the weekly points) and the class code; there is no hand-over.
- No Mail power: writing to every member is for staff, through Moderator mail (decided 28 Nov 2026).

## F11-SpaceMembers · Together: space members
- Address: /spaces/:spaceSlug/members
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The owner’s sections on the left with Members in the ink fill. Waiting to join comes first, only for spaces where the owner approves each request: Decline and Approve on each request, both logged.
- Live in Play: Approve on dani.writes turns the request into Approved just now, in bold. Members list the owner first, then moderators with their powers, then members by when they joined; Find a member filters as it is typed.
- More on a member holds Remove, Block and Make a moderator. No raspberry button on this page: nothing waits to be saved.

**What it does**
- Shown as inkwolf. Live in Play: Approve on dani.writes turns the request into “Approved just now”.
- Waiting to join shows only for spaces where the owner approves each request. Approve adds the member and tells them; Decline tells them kindly with no reason needed. Both are logged.
- Members: the owner first, then moderators with their powers, then members by when they joined. Find a member filters as you type.
- More on a member: Remove (asks once; they can ask again), Block (they can’t ask again or see members-only posts), Make a moderator (pick powers; they accept first).
- Under-16 spaces show the same list; adults never appear in them. Class spaces list pupils and the teacher, and only the teacher can remove a pupil.

## F12-SpaceLog · Together: moderation log
- Address: /spaces/:spaceSlug/log
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Together

**What changed**
- The owner’s sections on the left with Moderation log in the ink fill. Every action by the owner, moderators and the ghemotoc moderators, newest first, in a real table with When, Who and What happened.
- Who filters the list (Anyone here). Show 50 older adds earlier actions; nothing in the log can be edited or deleted. On a narrow screen the table scrolls sideways inside its box, never the page.

**What it does**
- Shown as inkwolf. Every action by the owner, moderators and ghemotoc moderators, newest first: approvals, removals, hidden posts (with the reason), rule changes, pins and powers.
- Who filters the list. Show 50 older adds earlier actions. Nothing in the log can be edited or deleted.
- Only the owner and the ghemotoc moderators see it; moderators of the space see their own actions in Notifications.
- Class spaces keep the same log, and published competition results and scores are added to it.
- The table scrolls sideways inside its box on phones; the page never scrolls sideways.

## G01-ClassJoin · Classes: join a class
- Address: /class
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Derived from the agreed Join board: the lilac page, Join a class in big Literata with its line, two notes under it (Private, No adverts) and the white card on the right with the code field.
- Find the class is the one raspberry button, the full width of the card, as Join free on the agreed board. The code is shown typed in lower case without the dashes, since case and dashes don’t matter.
- Teaching a class? stays at the foot of the card and leads to Create a class space. No possessives in the copy: the code the teacher shared.

**What it does**
- Reached from a link the teacher shares, from How class spaces work, or from Together. Shown as Lia before she joined.
- Find the class (raspberry) checks the code and opens the invite with the class name. Upper or lower case and dashes don’t matter.
- Wrong code: “No class has this code. Check it with your teacher.” under the field, with the field kept. After 10 wrong codes in an hour: “Too many tries. Try again in an hour.”
- Signed out: the same page; Find the class opens Log in first and comes back here with the code kept.
- Teachers: the line at the end leads to Create a class space; without a Teacher badge it explains how to get one.

## G02-ClassInvite · Classes: class invite
- Address: /class/:code
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Derived from the agreed Join board: Class space and the class name in big Literata on the lilac page, the school and the teacher under it, and the two notes. The white card holds the invitation and its two buttons: Join the class (the one raspberry button) and Not now.
- What the class sees sits on the Isabelline box inside the card, without possessives: the pen name and avatar and the stories shared with the class; never the email address, the age or a real name.
- Signed out: Get in to join. The line about creating an account with the code while sign-up is by invitation goes, since sign-up is open to everyone (Robert, 2 Dec).

**What it does**
- Opened from the class code or the invite link. One card holds the class name, the school and teacher, the line and the two buttons.
- Join the class (raspberry) adds the pupil and opens the class space. Not now goes back to Together; the link keeps working until the teacher changes the code.
- Class spaces are the one exception to age groups: the teacher invites the class, whatever their ages. Adults other than the teacher never join a class.
- Signed out: Log in to join, or Join free with this code kept.
- An account waiting for a parent or guardian: “You’re in. You can read the class once a parent or guardian says yes.”
- Code ended or unknown: “This code doesn’t work any more. Ask your teacher for the new one.”

## G03-Class · Classes: class space (pupil)
- Address: /spaces/:spaceSlug
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Night copy: G03-Class-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Home like a space (F08): the class’s lilac banner as a band, Class 9B, the facts in one line with Private in bold, the line, Share a story as the one raspberry button, then the class sections as the agreed tabs (Class, Stories · 6).
- The competition is the page’s one coloured panel, in sky: Open and when it closes, who picks, and the three criteria as white cards with their points in big figures. Live in Play: What each criterion needs opens and closes the learning outcomes under each criterion.
- Threads keep pinned first on the Isabelline box; the homework says Due today, 18:00 in bold. The Winner card is yellow: the competition, the pen name and the chapter, never scores or points.
- Class points sit in the side column on the lilac box: 7 of 10 left as ten squares and in words, then what was given this week with Move. Stories shared with the class are words, never tiny covers. No adverts anywhere in a class.

**What it does**
- Shown as Lia, a pupil in Class 9B. Live in Play: What each criterion needs opens and closes the learning outcomes under each criterion.
- Private to the class: the teacher and the pupils they invited. No adverts of any kind, no sponsored items and no sponsor credits.
- Share a story (raspberry) shares one of the pupil’s stories with the class only: classmates can read it, nobody else can, until the writer makes it public.
- The class competition (one card, when there is one): Open and when it closes, who picks, the criteria with points, Enter a chapter (the pupil chooses one of their chapters shared with the class). No competition: the panel is not there.
- Class points (when the teacher turned them on): the points left this week as a meter and in words, what was given this week with Move (until Sunday 23:59). Off: the box is not there.
- Threads: pinned first; homework shows when it is due in bold. The Winner card shows the latest winner: the competition, the pen name and the chapter, no scores or points.
- Below grade 8: competitions still run, but every entry is a Contestant, so there is no Winner card.
- Desktop: two columns (competition, threads and Winner left; points and shared stories right). Tablets and phones: one column in that order, points after the competition.

## G04-ClassStories · Classes: stories shared with the class
- Address: /spaces/:spaceSlug/stories
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The class header without the band, with Stories · 6 in the ink fill of the agreed tabs and Share a story as the one raspberry button.
- One row a story, the newest update first: the cover, the title, the pen name, Class only in bold, homework and the chapters. Lia’s own story has Make public. Live in Play: Make public asks once, with Make it public and Keep it in the class.
- How class stories work and the no-adverts line sit in the side column. Nothing here shows an advert.

**What it does**
- Shown as Lia. Every story shared with the class, the newest update first: cover, title, pen name, homework when it was shared for homework, chapters, and Class only in bold.
- A pupil’s own story has Make public: it asks once (Make it public? Everyone can then find and read it.) and then leaves the class list as a public story. Nobody else can do this for them.
- Share a story (raspberry) picks one of the pupil’s stories and marks it Class only. Stopping sharing is in the story’s settings.
- A shared story opens in the reader; class points and the teacher’s points work at the end of each chapter.
- Empty: “No stories shared yet. Share one, or wait for homework.” with Share a story.

## G05-ClassGive · Classes: give class points
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed reader with the lilac bar and the 720 px text, without the two 160 × 600 adverts: a chapter shared with the class shows none. The end of the chapter keeps the agreed end row (Like, Chapter comments) and says it is the latest chapter so far.
- Give class points is a yellow box above the comments. Live in Play: 1, 2 or 3 points are three big choices (the picked one in the ink fill) and the raspberry button says Give 1 point, Give 2 points or Give 3 points.
- The optional note counts its characters; the points left show as ten squares and in words. How class points work is the line at the foot: no totals, lists or ranks for pupils.

**What it does**
- Shown as Lia reading teo_ink’s chapter, shared with Class 9B. Live in Play: 1, 2 or 3 points picks one, and the raspberry button says Give 1 point, Give 2 points or Give 3 points.
- The Give class points box sits at the end of a chapter shared with the class, above the comments, when the teacher turned class points on.
- The note is optional: one line up to 140 characters, checked like a comment (links and email addresses are refused). The writer sees the points and the note, never who gave them.
- After giving: “You gave this chapter 2 points this week.” with Move. At 3 points on this chapter this week: the same line, no picker. With no points left: “No points left this week. New points on Monday.”
- On a chapter the pupil wrote: no picker; the box shows the points and notes the chapter received (see the next board). Class points off: nothing shows.
- Teachers never see who gave points; a ghemotoc moderator can check if a teacher reports points as suspicious.
- Book rules (23 Nov):
- Giving points answers within 100 ms and rolls back with a note if it fails.

## G06-ClassReceived · Classes: points a chapter received
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Only the writer sees the box, above the chapter: two number tiles (9 class points in sky, teacher points 7 out of 10 in yellow with ten squares), the teacher’s note on white, then the classmates’ notes without names, each with Report.
- The agreed reader without adverts, as every chapter shared with the class. The end keeps the agreed end row and About these points with Open the threads, since the teacher’s note has no reply box.
- Numbers are what this chapter received: no totals, lists or ranks for pupils anywhere.

**What it does**
- Shown as Lia on her own chapter. Only the writer sees the box: class points from classmates, teacher points out of 10, the note from the teacher and the notes from classmates.
- Classmates’ notes come without names; each has Report. The teacher’s note is private to the pupil and the teacher, like feedback on a school submission, with no reply box.
- Numbers are what this chapter received; there are no totals, lists or ranks for pupils anywhere.
- No points yet: “No points yet. Classmates can give points until Sunday.” Class points off: the class part of the box is not there; teacher points still show.
- The box sits above the chapter for the writer; readers in the class see the Give class points box at the end instead.

## G07-ClassNew · Classes: create a class space
- Address: /spaces/new
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Settings board: the sections on the left with What the grade changes under them, the cards on the Isabelline box and Create the class as the one raspberry button in the save bar.
- Live in Play: Create the class is never greyed out; pressed with the school empty it says Add the school. beside the field and outlines it.
- Class points start off for every new class; the card says where to turn them on. The line under the save bar says what opens next: the class code and the invite link.

**What it does**
- Shown as Ms Ionescu, who has a Teacher badge. Reached from Create a space (Class space) or Create a class space on Join a class.
- Class name, grade and school are needed; Create the class (raspberry) names what is missing. The grade decides whether competitions can have a Winner.
- Creating it opens the class with the class code and an invite link to share (Copy link, Show the code big for a board in class). The code can be changed any time; the old one stops working.
- Class points start off; the teacher turns them on in class settings. Class spaces never show ads, sponsored items or sponsor credits.
- Desktop: the form with what the grade changes beside it. Tablets and phones: one column.

## G08-ClassTeacher · Classes: class space (teacher)
- Address: /spaces/:spaceSlug
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The pupil’s class page as Ms Ionescu sees it: the class code in the facts, New thread as the one raspberry button (homework and news go to the class this way), then Invite pupils and Class settings. The tabs add Class points, Certificates and Members, which only the teacher sees.
- Live in Play: Invite pupils opens the class code big enough for a board in class, the link, Copy link and Show the code big.
- The competition panel shows every learning outcome, See entries and Edit, and how many pupils entered. This week sits in the side column: totals for the class only, never one pupil’s, with Open class points.

**What it does**
- Shown as Ms Ionescu. The class sections: Class, Stories, Class points, Certificates and Members (only the teacher sees the last three).
- New thread (raspberry) is how homework and news go to the class: pin it and give a due date, and pupils see Due in bold.
- Invite pupils shows the class code and the link; Class settings holds the name, grade, school, class points and the code.
- The competition panel: when it closes, how many pupils entered, See entries and Edit (criteria can change until the first entry). Scoring opens when it closes. One running competition at a time.
- This week: totals for the whole class only, never one pupil’s; the class points table is one tap away.
- Desktop: two columns. Tablets and phones: one column, This week after the competition.

## G09-ClassPoints · Classes: class points (teacher)
- Address: /spaces/:spaceSlug · Class points
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The class header with Class points in the ink fill of the agreed tabs. The table sits on the Isabelline box: one row a pupil with teacher points, class points and notes received this term, sorted by pen name and never numbered (a guide, not a ranking).
- Live in Play: Report points on vlad.writes opens the report form under the table, with Send report as the one raspberry button; Cancel closes it. The teacher never sees who gave points.
- Settings moves to the side column: the Class points switch (off for every new class) and the three weekly numbers.

**What it does**
- Shown as Ms Ionescu. Live in Play: Report points on vlad.writes opens the report form under the table; Cancel closes it.
- One row per pupil: teacher points, class points and notes received this term. Sorted by pen name by default (or by teacher points or class points), never numbered: a guide, not a ranking.
- Only the teacher sees this page. Pupils see only what their own chapters receive. Who gave class points stays private from the teacher; ghemotoc moderators can check it after a report.
- Report points sends the pupil’s name, the reason and the note to the ghemotoc moderators and adds a line to the class log. A moderator can remove gifts and tells the teacher what was decided.
- Settings: the Class points switch (off for every new class) and the weekly numbers (10 a week, at most 3 to one chapter, the week starts Monday at 00:00).
- The table scrolls sideways inside its box on phones.

## G10-TeacherPoints · Classes: teacher points on a chapter
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- The agreed reader without adverts, as every chapter shared with the class, shown as Ms Ionescu on Lia’s chapter before the Autumn results came out.
- Teacher points sit in an Isabelline box at the end of the chapter: 7 with minus and plus out of 10, the private note, who sees it, and Save points and note as the one raspberry button.
- Class points on this chapter follow on a line of their own: how many and how many notes, never who gave them, with Open class points.

**What it does**
- Shown as Ms Ionescu on Lia’s chapter, before the Autumn contest results came out. The teacher’s box sits at the end of every chapter shared with the class.
- Teacher points: 0 to 10 with − and +, or typed. The private note is optional and goes only to the pupil, with no replies.
- Save points and note (raspberry): the pupil sees Teacher points and the note on the chapter. Both can change until the competition the chapter is entered in is published; then they lock.
- Class points on this chapter: how many and how many notes, never who gave them.
- Teachers see this box on every pupil’s shared chapter; pupils never see one another’s teacher points.

## G11-CompetitionNew · Classes: new class competition
- Address: /spaces/:spaceSlug · New competition
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Derived from the agreed Settings board: the sections on the left with the running total under them (25 points in 3 criteria), cards on the Isabelline box and Open the competition as the one raspberry button in the save bar, with Save as draft and Cancel.
- Criterion 1 is open on a white box: name, most points, the one-line description and its learning outcomes with Add an outcome. Criteria 2 and 3 are rows with their points and Edit. Templates stay with the teacher who saved them; ghemotoc provides none.
- What pupils see is the class’s sky panel exactly as pupils will meet it, updating as the teacher types.

**What it does**
- Shown as Ms Ionescu setting up the Winter short story contest. One competition runs at a time in a class; New competition is greyed out while one is open.
- Grading criteria: 1 to 6, each with a name, most points, a one-line description and 1 to 8 learning outcomes (what the work must have, as at school). The total adds up as you type.
- Teachers make their own criteria templates; ghemotoc provides none. Save these criteria as a template keeps them for the next competition.
- Open the competition (raspberry) needs a name, dates and at least one criterion with one outcome; it says what is missing in words. Save as draft keeps it private to the teacher.
- What pupils see: the competition panel exactly as the class will see it, updating as the teacher types.
- Criteria can change until the first pupil enters; after that they lock, so everyone is judged the same way.

## G12-CompetitionResults · Classes: competition results (teacher)
- Address: /spaces/:spaceSlug · Results
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- A teacher’s page across the full width: scoring one entry at a time on the Isabelline box (tick the outcomes, then type each score; ticks guide the score, they don’t set it), with the total in big figures and class points and teacher points marked as a guide.
- Entries and results is a real table under it: the scores, the total with Same total in bold, both guides and the result. Live in Play: andra.m’s result picks Winner, Finalist or Contestant. Exactly one Winner, any number of Finalists.
- The side column says the choice is the teacher’s and explains Readers’ choice. Publish results is the one raspberry button in the save bar, with Save as draft.

**What it does**
- Shown as Ms Ionescu after the Autumn short story contest ended. Live in Play: andra.m’s result picks Winner, Finalist or Contestant.
- Scoring one entry at a time: tick the outcomes the work shows, then type a score for each criterion (ticks guide the score, they don’t set it). Previous and Next entry move through the five.
- The table repeats the scores (editable there too), the total, and class points and teacher points marked as a guide. Same totals are marked; nothing is chosen in advance.
- Result: exactly one Winner, any number of Finalists, everyone else Contestant. Below grade 8 the column shows Contestant only.
- Readers’ choice: when the pupil with the most class points isn’t the Winner, they get a second certificate with no numbers on it; ties share it; none below grade 8.
- Publish results (raspberry) asks once, then locks the competition, adds results and scores to the class log, sends the winner a notice, then shows the class the Winner card. Save as draft keeps everything private.
- The table scrolls sideways inside its box on tablets and phones.

## G13-CompetitionWinner · Classes: the winner’s notice
- Address: /spaces/:spaceSlug · the winner’s notice
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Shown as andra.m opening the class after the results came out: a dialog over the class page with the trophy on a yellow circle, You’re the winner, the line and the Winner card exactly as the class will see it.
- Done is the one raspberry button and closes the notice. Live in Play: pressing Done shows the Winner card on the class page, as it then appears for the class; Read the chapter again opens the winning chapter.
- No possessives in the copy: the pen name, the certificate. No competition is open, so the class page has no sky panel. No adverts anywhere in a class.

**What it does**
- Shown as andra.m the first time they open the class after the results came out. The notice comes before the class sees the Winner card.
- Done (raspberry) closes it; the class then sees the Winner card: the competition, the pen name and the chapter, never scores or points. The winner can’t opt out of the card.
- Read the chapter again opens the winning chapter. The notice also arrives in Notifications.
- Finalists and Contestants get a plain notice in Notifications with their result and that a certificate is coming.
- Desktop and tablets: a dialog in the middle over a light scrim. Phones: a sheet from the bottom.

## G14-ClassCertificates · Classes: class certificates (teacher)
- Address: /spaces/:spaceSlug/certificates
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- The class header with Certificates in the ink fill of the agreed tabs. The list comes from the published results, one row a certificate with the result in bold; Readers’ choice is a second certificate.
- Programme and Look are cards on the Isabelline box: eight colours as swatches, the faint pattern and the seal (the ghemotoc cat or a school crest, checked before it shows). Approve and sign is the one raspberry button in the save bar.
- The preview keeps today’s certificate look, since its redesign is queued; only the address changes to ghemotoc.tech/verify, the site today. How certificates work sits in the side column, with when a real name is deleted.

**What it does**
- Shown as Ms Ionescu after publishing the Autumn results. Results are Winner, Finalist and Contestant (Contestant replaces Took part); classes below grade 8 get Contestant only.
- The list comes from the published results and can’t be changed here. Readers’ choice is a second certificate for the pupil with the most class points who isn’t the Winner.
- Approve and sign (raspberry) signs every certificate as the teacher with the school, sends each pupil a notice and moves them to Signed in this class, with each code and Open.
- The pen name prints unless the pupil adds a real name on their own certificate page; only the pupil and the teacher see that name.
- The certificate keeps today’s look; its redesign is queued for after the comparison changes are approved.

## G15-Certificates · Classes: certificates
- Address: /certificates
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Every certificate the member was given, newest first, as rows: a result tile (sky for Finalist, lilac for Contestant), the programme, the result in bold, who gave it, when and the code.
- Check a code leads to the public check; How certificates work sits in the side column. No raspberry button: nothing here waits to be done.

**What it does**
- Shown as Lia. Reached from the account menu, a certificate notice or the profile. Every certificate the member was given, newest first: the programme, the result in bold, who gave it, when and the code.
- Each opens the certificate, where the member chooses the printed name and the language and prints it or saves a PDF.
- Check a code opens the public check page.
- Empty: “No certificates yet. Teachers and ghemotoc contests give them for programmes and contests you take part in.”

## G16-Certificate · Classes: a certificate
- Address: /certificates/:certificateId
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- The certificate keeps today’s look while its redesign is queued, with the address changed to ghemotoc.tech/verify, the site today. Finalist is a bold word in the facts.
- Name and language move to the side column: the printed name (the pen name unless a real name is added), Română or English, then Print or save as PDF as the one raspberry button and Save.

**What it does**
- Shown as Lia’s Finalist certificate from the Autumn short story contest. The certificate keeps today’s look (a redesign is queued).
- Printed name: the pen name unless a real name is added here; Save keeps it. The real name shows only to the pupil and the teacher and is kept only with class certificates.
- Language: Română or English changes every word on the certificate except the names.
- Print or save as PDF (raspberry) opens the print view with the certificate alone on an A4 landscape page.
- The code at the foot leads anyone to the public check, which shows only the first name and the first letter of the last name.
- Desktop: the certificate with the name and language beside it. Tablets and phones: the certificate first, then the settings.

## G17-Verify · Classes: check a certificate
- Address: /verify
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Classes

**What changed**
- Derived from the agreed Join board, signed out: the question in big Literata on the lilac page, two notes under it and the white card with the code field. Check is the one raspberry button, so Join free in the bar turns quiet.
- The answer sits under the field: Real certificate in bold beside a round check, the result and programme, who it was given to (the first name and the first letter of the last name), the class and school, who signed it and when. Nothing else about the pupil shows.

**What it does**
- Public: anyone can check a code, signed in or not (shown signed out). Check (raspberry) or Enter runs it; case and dashes don’t matter.
- Real: Real certificate in bold, the result and programme, who it was given to (first name and the first letter of the last name, or the pen name), the class and school, who signed it and when.
- Unknown code: “No certificate has this code. Check the letters and numbers, or ask the person who gave it.” A withdrawn certificate says so, with the date.
- After 20 checks in an hour from one place: “Too many checks. Try again in an hour.”
- Nothing else about the pupil shows: no profile link, no age, no stories.

## H01-SignUp · Getting in: join
- Address: /sign-up
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Night copy: H01-SignUp-Night
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Join board as it is: the short bar with Already a member? and Log in, Say hi. Stay up. Read on. in Literata at 112 px with its line and the two speech notes, and the white card: Email, Password, Username with Free to use, Year of birth with its i, Join free the full width of the card, then or join with and Google, Apple and Microsoft centred under it, and the line about the terms.
- Tighter (Robert, 4 Dec): the headline side and the card sit together in the middle of the page instead of the card at the far right, and Google, Apple and Microsoft moved to the end of the card, centred, after “or join with”.
- Sign-up is open to everyone (Robert, 2 Dec): no waiting list and no Write, Read or Both question; Join free opens Check the email (H08). One line under the heading says what joining by 31 December brings, Pro free for 12 months (Robert, 2 Dec; the wording is a proposal).
- Shown as Luca, 14, in Romania: his year adds one line saying a parent or guardian agrees after the age check. Live in Play: the i beside Year of birth opens why the year is asked.

**What it does**
- Opened from Join free in the bar, every “Join to …” button and Start writing. After joining, the steps show on every setup page: Join, Confirm the email, Check the age, a parent or guardian agrees (under 16 where the law asks), Set up the profile.
- Password: at least 10 characters; leaked passwords are refused (“This password is on a list of leaked passwords, so someone could guess it. Choose another one.”).
- Username: Free to use, or “Taken. Try luca.writes2 or luca_writes.” Reserved names and staff names (first name and _ghemotoc) are refused.
- Year of birth: when the year alone can’t tell (someone turning 16 this year in Romania), Month of birth appears under it with why it is asked. Under 13: the page in H16, and nothing is kept.
- From 18, a box offers occasional news by email (off by default).
- Errors say what to fix next to each field: the email, a short password, no year, a throwaway email service, too many tries.

## H02-Join · Getting in: join with an invitation
- Address: /join/:code
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Join board with the invitation on top of the card: Invitation from inkwolf accepted, on the green done circle, and what it brings, Pro free for 24 months (Robert, 2 Dec). The speech notes speak for the invitation: inkwolf’s line and Pro free on the yellow note.
- With an invitation the form is the same as Join (no waiting list exists any more). Live in Play: Use another code opens the code field with Check the code, a quiet button, so Join free stays the one raspberry button.
- Shown as Irina, an adult inkwolf invited.

**What it does**
- The link in the invitation fills in the code, so the box opens already accepted.
- Check the code: “Invitation accepted.”, “This invitation has ended. Ask the person who invited you for a new one.” or “We don’t recognise this invitation code. Check it and try again.”
- A code works once, for up to 150 people on one link where staff made a group link. Joining without a code is open to everyone; the code only adds Pro free for 24 months.

## H03-ConfirmEmail · Getting in: email confirmed
- Address: /auth/confirm
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in

**What changed**
- Derived from the agreed Join board: Confirmed. in Literata on the lilac page with its line and two notes, and the white card with the step bar at the top (Step 3 of 5 · Check the age) as the setup pages share it.
- The card says what happened on the green done circle and what comes next; Continue to the age check is the one raspberry button. The bar names the account and offers Log out, with no menu until the account is ready.

**What it does**
- Opened from the link in the email. While it checks: “One moment · Confirming the email…”.
- A link works once and expires after an hour. An old or used link: “This link doesn’t work any more. Join again with the same email to get a new one.” with Join again.
- Not confirmed after 7 days: one reminder email. After 30 days the account is deleted.

## H04-SocialReturn · Getting in: back from Google, Apple or Microsoft
- Address: /auth/social-return
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in

**What changed**
- Derived from the agreed Join board: New here? in Literata, and the white card with what happened in one heading and one line. Join free is the one raspberry button; Go to log in is the quiet one under it.
- Shown when someone used Google on Log in without an account.

**What it does**
- Where Google, Apple or Microsoft send someone back. While it works: “One moment, logging in…”; when it works, the person lands where they were going.
- Other answers, each a heading and one line: Nothing was changed (came back without logging in); An account with this email exists (log in as usual, then add Google in Settings under Ways to log in); That account is already in use; Logging in didn’t work.
- When joining: Sorry, you can’t create an account right now (age rules, H16); That username can’t be used; The terms changed while away; The account couldn’t be created. Each says nothing was kept.
- From Settings, the button says Back to Settings instead.

## H05-LogIn · Getting in: log in
- Address: /sign-in
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: the short bar with New here? and Join free, Welcome back. in Literata at 112 px with its line and two speech notes, and the white card: Email, Password with Forgot the password?, Log in the full width of the card and Email me a log-in link, then or log in with and Google, Apple, Microsoft and Passkey centred at the end (Robert, 4 Dec).
- Live in Play: Email me a log-in link (quiet, under Log in) shows the line that a link is on its way. No password rules here; they belong to new passwords only.
- Staff log in here too, with Google on a ghemotoc.tech account, and land on the staff site; staff accounts never use the main site as members (Robert, 1 Dec).

**What it does**
- Opened from Log in in the bar and every “Log in to …” button; after logging in the member goes back to where they were.
- A cancelled passkey: “No passkey was used. If this device has none for the account, log in with the email and add one in Settings.”
- Wrong details: “That email and password don’t match. Check both and try again, or reset the password.” After 5 wrong tries in a row: “Logging in is paused for 15 minutes.” with the time to try again and Reset the password.
- Not confirmed yet: “Confirm the email first: open the link sent when joining.” Banned: “This account is banned. If that looks wrong, write to us from the Contact page.”

## H06-ForgotPassword · Getting in: forgot the password
- Address: /forgot-password
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: Locked out? in Literata, and the white card with one field and Send reset link, the one raspberry button.
- Live in Play: Send reset link swaps the form for Check the email on the green done circle, with Send the link again as a quiet button.

**What it does**
- Opened from Forgot the password? on Log in.
- The answer is the same whether or not an account exists, so the page never tells anyone who has an account.
- Send the link again waits a minute between sends; too many tries: “Too many tries in a short time. Wait a few minutes and try again.”

## H07-ResetPassword · Getting in: a new password
- Address: /reset-password
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: A fresh password. in Literata, and the white card with the new password, the strength bar and its line, and Save new password, the one raspberry button.
- Live in Play: Save new password shows Password saved on the green done circle and Continue reading.

**What it does**
- Opened from the reset email.
- At least 10 characters, leaked passwords refused, the strength bar and one line under it; the same password as now: “That’s the password in use now. Choose a different one.”
- Saving logs the member out on every other device and emails them about the change.
- Link used or older than an hour: “This link no longer works. Reset links work once and expire after an hour. Ask for a new one.” with Send a new link.

## H08-Waiting · Getting in: check the email
- Address: /check-email
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The waiting list is gone: sign-up is open to everyone (Robert, 2 Dec) and the list and its addresses were deleted (30 Nov). This board now shows the page between Join free and the confirmed email, the second of the steps.
- Derived from the agreed Join board: Check the email. in Literata with two notes, and the white card with the step bar, where the link went and when. No raspberry button: Send the link again is quiet and Change the email is a text link. Live in Play: Send the link again says when it went.

**What it does**
- Opened by Join free. While the email isn’t confirmed, every address opens this page; reading stays open.
- Send the link again waits a minute between sends. Change the email asks for the new address and sends the link there.
- Not confirmed after 7 days: one reminder email. After 30 days the account and what was typed are deleted.

## H09-AgeCheck · Getting in: confirm the age
- Address: /age-check
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: One quick check. in Literata with its line and two notes, and the white card with the step bar (Step 3 of 5 · Check the age), the two ways Didit checks, what ghemotoc keeps, and Continue with Didit, the one raspberry button the full width of the card.
- Didit replaces Yoti (Robert, 2 Dec). Before it goes live Didit needs a signed data processing agreement and a line in the privacy notice; both are on the lawyer list.
- Live in Play: Ask a person to check instead opens the manual check with its own quiet button.

**What it does**
- Opened from Continue to the age check (H03) and from the notice “Confirm the age · Until it’s confirmed, the account can read but not post.” Everyone checks once.
- Continue with Didit opens Didit’s page, where the selfie or the ID document is chosen; the person comes back to the result (H10). Adults who need settings for adults see “Didit checks 18 or over”.
- Read-only until it’s done. After 14 days without a check, the account and the year (and month) of birth are deleted.
- Ask a person to check instead: a person answers within 5 working days and never sees a photo. While it’s open: “A person is checking the age.” Refused: the reason, and a new Didit check.
- Nothing to do (already checked): “There’s no age check to do right now.” Logged out: “Log in to check the age.” with Log in.

## H10-AgeCheckResult · Getting in: the age check result
- Address: /age-check/return
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in

**What changed**
- Derived from the agreed Join board: Checked. in Literata, and the white card with the step bar, the result in large type (13 or over) with its date and method, what comes next and Continue, the one raspberry button.
- Didit replaces Yoti (Robert, 2 Dec): the line under the result says Didit deleted the photo.

**What it does**
- Where Didit sends the person back. Shown as Luca: 13 or over, under 16 in Romania, so a parent or guardian is next; Continue opens that page (H11).
- 16 and over, or where no parent has to agree: Continue goes on to Set up the profile, the last step.
- Waiting: “Checking the age · Waiting for the result from Didit. This can take a moment. Keep this page open.”
- No clear result: “The age couldn’t be confirmed” with Try again and Use an ID document. Closed or timed out: “The check wasn’t finished”. Stopped: “The check was stopped”. Nothing from Didit is kept in any of them.
- Adults who need an 18-or-over result but got 13 or over: “Settings for adults need an ‘18 or over’ result. An ID document gives one.”

## H11-ParentConsent · Getting in: ask a parent or guardian
- Address: /parent-consent
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: Almost there. in Literata with its line and two notes, and the white card with the step bar (Step 4 of 5 · A parent or guardian agrees), the parent’s or guardian’s email, the language of the email and Send the email, the one raspberry button.
- Live in Play: Send the email swaps the form for what happens next on the green done circle, with Send the email again (quiet) and Change the email (a text link).

**What it does**
- Shown as Luca, 14, after his age check. The ages come from the country’s row in the Legal centre (16 in Romania, 14 in Moldova).
- The email goes in Romanian or English. Refused: the account’s own email (“That’s the email of this account. Use the parent’s or guardian’s.”), a wrong address, or sending again within a minute.
- Meanwhile reading stays open. If nobody says yes by 4 December (14 days), the account and its data are deleted.
- After a yes: “Account ready · A parent or guardian agreed on 20 November. Publishing, comments, posts and messages are open.” with Set up the profile.
- A withdrawn yes makes the account read-only; Settings › Privacy then lists what it can still do.

## H12-ParentAnswer · Getting in: a parent or guardian answers
- Address: /parent-consent/answer
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: A yes from a parent. in Literata with its line, what ghemotoc is and how it protects under-18s in six white notes on the lilac side, and the white card with the two ticks, I agree (the one raspberry button) and I don’t agree.
- Ratings use the new names, Everyone, Young Adult and Adult (3 Dec). Adverts follow Robert’s decision of 2 Dec: never based on what anyone reads, never in class spaces; the old promise of no adverts for under-16s is gone from the words.
- The parent needs no account, so the bar holds only the language. Live in Play: I agree shows the thank-you with Withdraw consent.

**What it does**
- Opened from the email Luca asked for (H11); the parent needs no account. The first tick comes first: “Tick that you’re the parent or legal guardian first.”
- I agree: “Thank you. Agreed on 20 November.” @luca.writes can then publish, comment, post and send messages; a confirmation email follows, and Withdraw consent stays on this page (it asks once; the account turns read-only at once).
- I don’t agree: “Thank you. The account won’t be activated, and it and its data are deleted.”
- The optional tick lets ghemotoc suggest the child to other readers (H13 asks the same later); it can be changed at any time.
- An old or replaced link: “This link no longer works. A newer email may have replaced it, or the account was deleted.”

## H13-ParentSpotlight · Getting in: a parent says yes to suggestions
- Address: /parent-consent/spotlight
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board and H12: Suggest to readers? in Literata, where, what readers see and what is never shown in three white notes, and the white card with Yes, you may suggest them, the one raspberry button.
- Live in Play: the yes shows on the green done circle, and the button becomes Stop suggesting them (quiet).

**What it does**
- Opened from the email sent when Luca turns on “Suggest me and my stories to other people” in Settings › Privacy (under 16 needs a parent’s yes too).
- Yes, you may suggest them: readers may see @luca.writes among the suggestions. Stop suggesting them takes it back at once.
- No answer means no suggestions; nothing else about the account changes either way.

## H14-ParentDataRequest · Getting in: a parent checks a data request
- Address: /data-request/parent
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board and H12: Was this asked? in Literata with its line and two notes, and the white card with the request, Yes, we asked for it (the one raspberry button) and No, nobody in the family asked.
- Live in Play: the yes shows on the green done circle with what arrives later: the files, for one hour.

**What it does**
- Opened from an email to the parent who agreed to the account, when a request about the child’s data came from outside the account (the Contact page, email or post).
- Yes: “Thank you. Request DR-2026-0418 is confirmed. An email goes to this same address when it’s dealt with, never anywhere else.” No: “Thank you for saying so. Nothing will be sent.”
- When the copy is ready, the same address gets The copy of the data: Open the files gives one hour to download data.json, every story as Word and PDF and the library as a spreadsheet; the link works once and the files last seven days.
- The request can be for a copy, a copy to move elsewhere, a correction, a deletion or something else; the line says which.

## H15-TeacherConfirm · Getting in: Teacher badge added
- Address: /teacher-check/confirm
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in

**What changed**
- Derived from the agreed Join board inside the member page: the member bar, then Badge added. in Literata on the lilac band, and the white card with the badge on the yellow card, the three steps done and Create a class space, the one raspberry button.
- Shown as Ms Ionescu before the autumn term, with a known school address, so the badge is added at once; the moderator check is in How it acts.

**What it does**
- Opened from the link sent to the school address from Settings › Profile › Teacher badge (adults only).
- A known school address: the badge is added at once, as here. Any other school address: “School address confirmed · A moderator now checks that the address belongs to a school. The answer arrives in notifications.” with Go to Settings.
- Expired: “This link has expired · Ask for a new one in Settings.” Used or replaced: “This link doesn’t work any more.” Failed: “The link couldn’t be checked.”
- The other way is uploading proof (a letter or a staff card, JPG, PNG or PDF up to 10 MB), checked within two working days and deleted after the check; until then the profile shows Teacher badge · pending.

## H16-NotOpen · Getting in: can’t join right now
- Address: /sign-up/stopped
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Getting in

**What changed**
- The country page is gone: sign-up is open in every country (Robert, 30 Nov) and the country block is on hold. This board now shows the stop for anyone under 13, which Join (H01) and the way back from Google, Apple or Microsoft (H04) open.
- Derived from the agreed Join board: Not right now. in Literata and the white card with one plain line, what was kept (nothing) and Back to the home page as a quiet button. No raspberry button: there is nothing to push.
- The words never say why, so the page doesn’t teach anyone to type another year (proposal).

**What it does**
- Opened when the year of birth says under 13, on Join (H01) or back from Google, Apple or Microsoft (H04).
- Nothing typed is kept: not the email, the username or the year.
- The same browser can’t try again with another year for 24 hours (proposal); trying shows this page again.
- Reading stays open to visitors everywhere.


## H01d-SignUpBirthDate · Getting in: join with the full date of birth
- Address: /sign-up
- Bundle: DOB-1b (date of birth; Version 40 copy pass)
- Canvas page: Getting in

**What changed**
- DOB-1 (Robert, 9 Dec 2026): Year of birth becomes the full date of birth, as Day, Month and Year in one labelled group (the DateTimeField rule). It takes its own row under Username, so the three parts never squeeze.
- The i beside Date of birth says: Sets which stories show. Nobody else sees it. One line under it: A false date of birth closes the account. (Copy pass, Robert 10 Dec 2026: shorter lines.)
- Shown as Luca, 14, in Romania. Members join from 13 on the date of birth alone (Robert, 10 Dec 2026); below the country’s age of consent (16 in Romania) one line says a parent or guardian agrees after joining, and the steps go on to Ask a parent or guardian (H11).

**What it does**
- Copy (en / ro): “Date of birth” / “Data nașterii”; Day, Month, Year / Zi, Lună, An; “Sets which stories show. Nobody else sees it.” / “Stabilește ce povești apar. Nu o vede nimeni altcineva.”; “A false date of birth closes the account.” / “O dată a nașterii falsă închide contul.”; “Under 16: a parent or guardian approves next.” / “Sub 16 ani: urmează acordul unui părinte sau tutore.”
- Day and Year are typed (numbers only), Month is a drop-down with month names in the page language. Pressing Join free with a part missing says which one beside the group.
- Below the age to join on that exact day (13, or the country’s higher age): the stop page (H16); nothing is kept. Below the country’s age of consent: the parent or guardian step (H11) before posting. A future date or 30 February is refused beside the field.
- Google, Apple and Microsoft don’t share an age, so after their way back (H04) the same date of birth group shows before the account is made.
- The date is never shown to anyone else and can’t be changed by the member; staff correct it with a reason, logged.

## H01e-SignUpAgeCheckCountry · Getting in: join from the UK, Australia or Brazil
- Address: /sign-up (country GB, AU or BR)
- Bundle: DOB-1b (date of birth; Version 40 copy pass)
- Canvas page: Getting in

**What changed**
- DOB-1: the same Join card, with one more line under the date of birth for the three countries where the law asks for a real check: “In the UK the law asks for an age check. After joining, Didit confirms the age with a selfie or an ID.” The country name follows the connection.
- After Confirm the email, the steps continue to Confirm the age with Didit (H09) and its result (H10): read-only until the check passes, deleted after 14 days without one.
- The countries come from a staff setting (age_check_countries), so more can be added without new code.
- Drawn for when Didit is live. Until then (Robert, 10 Dec 2026) sign-up from these three countries is closed: H16b.

**What it does**
- Copy (en / ro): “{Country} law asks for an age check: a selfie or an ID, after joining.” / “Legea din {country} cere o verificare a vârstei: un selfie sau un act, după înscriere.”
- ghemotoc keeps only the result, its date and the method; never the photo or the document.

## H16b-NotOpenCountry · Getting in: joining from the UK, Australia or Brazil opens soon
- Address: /sign-up (country GB, AU or BR, before Didit is live)
- Bundle: DOB-1b (date of birth; Version 40 copy pass)
- Canvas page: Getting in

**What changed**
- DOB-1 (Robert, 10 Dec 2026): until Didit is live (data processing agreement signed and listed in the privacy notice), joining from the UK, Australia and Brazil is closed. Drawn on the stop page (H16) with the reason given plainly, because here it teaches nothing to get round.
- No raspberry button: nothing to push. Reading stays open, so Read classics is the quiet way on.

**What it does**
- Opened by Join free, any Join button, the join prompt (A19) and the way back from Google, Apple or Microsoft when the connection is from GB, AU or BR. The join prompt doesn’t show in these countries while this is on.
- Members who joined from these countries before keep their accounts; at the next log-in they get the date of birth step (H17) and then Didit once it is live.
- Nothing typed is kept. Staff switch it off country by country (age_check_countries) once Didit is live there.
- Copy (en / ro): “Joining from the UK opens soon” / “Înscrierea din Regatul Unit se deschide în curând”; “UK law needs an age check first. Reading stays open.” / “Legea din Regatul Unit cere întâi o verificare a vârstei. Cititul rămâne deschis.”

## H17-FinishAccount · Getting in: two things before posting (members who joined before 1.0)
- Address: /finish-account
- Bundle: DOB-1b (date of birth; Version 40 copy pass)
- Canvas page: Getting in

**What changed**
- DOB-1 (Robert, 9 Dec 2026): a member with no date of birth, or an email not confirmed yet, sees this one calm page after logging in. Drawn on the agreed Join board with the setup bar.
- Two numbered parts in the card: 1 Confirm the email (sent to the address, Send again), 2 Date of birth (the same group and lines as Join). Save is the one raspberry button; Keep reading is a quiet text button, because reading stays open.
- A part already done shows as done (green tick) and drops its control; when only one part is left, the heading says One thing before posting.

**What it does**
- Search engines: /finish-account and the closed page are noindex; Join (/sign-up) stays indexable with its title “Join free · ghemotoc” and one-line description.
- Shown once per log-in, before Home. Keep reading goes where the member was heading; posting, comments, likes, follows and messages show “Finish the account to post” with a link back here until both parts are done (is_active_member()).
- Send again: at most once a minute; the line says when it was sent. The email link confirms and comes back here.
- A date that puts the member under the age rules follows the same path as a new sign-up: under the age to join, the account is closed with the closing email; below the country’s age of consent, the parent or guardian step (H11). In the UK, Australia and Brazil the Didit step (H09) follows.
- Copy (en / ro): “Two things before posting” / “Două lucruri înainte de a posta”; “New terms today. Reading stays open.” / “Termeni noi de azi. Cititul rămâne deschis.”; “Confirm the email” / “Confirmă emailul”; “Send again” / “Trimite din nou”; “Keep reading” / “Citește mai departe”.
## J01-Settings · Settings: profile
- Address: /settings#profile
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to Profile: Name and bio (username, pen name, headline and bio), Avatar with the drawn avatar and the seven initials colours, and Forums and badges. One Save changes for the page replaces the separate save buttons of each section.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Opened from the avatar in the bar; Settings opens on Profile. Username and pen name change once every 30 days (“It can change again on 12 December.”).
- The username checks as it is typed: free, taken or a look-alike, swearwords, names that look like staff (first name and _ghemotoc), spaces; “Looks wrong, for example a surname? Ask a moderator to check it.”
- Headline: optional, up to 80 characters, beside the name wherever writers are suggested; with none, the first line of the bio shows.
- Change the avatar opens the drawn-avatar builder in the card (J01b): Face, Hair and Glasses and earrings, as on the live site, with Background under them. Surprise me picks at random; Undo goes back one step.
- Adults also see Teacher badge with Ask for the badge. An account under a sanction sees a notice at the top (“Account suspended until …”).

## J01b-SettingsAvatar · Settings: changing the avatar
- Address: /settings#avatar
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- New (Robert, 4 Dec: see the avatar being changed). Change the avatar on Profile (J01) opens the builder inside the Avatar card, as on the live site: the big picture on the left, the tabs Face, Hair and Glasses and earrings on the right, each part a row of small pictures or colours, and Background under the tabs.
- Shown with Bob picked in place of Long and full: the big picture already wears it, the line under it says it is changed and not saved yet, and the saved avatar sits small beside Saved now. Every tile is Lia with that one choice, so a tile shows what it would look like on her.
- Live in Play: the tabs switch, and Hairstyle (Hair) and Glasses (Glasses and earrings) change the big picture and every tile that shows them.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Nothing changes for others until Save changes (J01c). Undo changes on the page, or Undo under the picture, goes back; Done closes the builder and keeps the choices for Save changes.
- Surprise me picks every part at random, from the same choices. Undo goes back one step at a time.
- Use initials instead keeps the initials in the colour picked under Initials colour.
- Each picture and colour is a radio button with a name (“Hairstyle: Bob”); the picked one has a ring and a tick, never colour alone. Arrow keys move along a row.

## J01c-SettingsAvatarSaved · Settings: avatar saved
- Address: /settings#avatar
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- New (Robert, 4 Dec). After Save changes: the saved line at the top, the new avatar in the card, and Where others see it now, with the new picture at the size each place uses: the profile, beside a note and in messages.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Saved at once everywhere: the profile, notes, posts, messages and the faces row on the landing page show the new picture from the next page opened.
- The saved line goes after a few seconds or when the page changes, and is read out by screen readers.

## J02-SettingsNotifications · Settings: notifications
- Address: /settings#notifications
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to Notifications: each kind with Instant, Daily digest or Off as a drop-down on the right, then When emails come with the quiet hours and the digest time.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Everything shows under the bell whatever is picked; this only picks the emails.
- The daily digest comes once a day at the time picked, and only when something happened. Quiet hours under 18 hold everything until 07:00.
- No marketing emails to anyone under 18. Every email except account, safety and legal ones has a one-click unsubscribe (J28).

## J03-SettingsPrivacy · Settings: privacy and safety
- Address: /settings#privacy
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- The agreed Privacy and safety card as it is, except one value: Shelves and reading lists shows Private, because Lia is 16 and shelves can be public only from 18 (Robert, 4 Dec); the agreed board showed Public.
- Under it: Who sees what (the profile, online, suggestions, reading level, contact details) and Reports and moderator mail.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Shown as Lia (16): every choice started at its most private.
- Shelves and reading lists: private by default; from 18, Public can be picked (Robert, 4 Dec). A notice comes 30 days before the 18th birthday.
- Suggest Lia to other readers: under 16, turning it on also needs a parent’s yes (H13): “Waiting for a parent or guardian.”
- Ask before sharing contact details: always on under 18; it asks “This looks like contact details. Post anyway?” before something that looks like a phone number, email, street address or school goes out.
- Blocked accounts: Manage lists them with Unblock for each. A member who needed a parent’s yes also sees what the parent or guardian agreed to.

## J04-MyReports · Settings: reports and decisions
- Address: /settings/reports
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board one step in: Privacy and safety stays filled on the left; the main column has the breadcrumb, Reports and decisions in Literata and the two lists as a segmented choice.
- The decision is one card with each part on its own row (what was done, why, the rule, how it was found) and the appeal under it. Live in Play: Appeal this decision opens the reason with Send the appeal, the one raspberry button.

**What it does**
- Shown as Lia. Opened from Reports sent in Settings, from a decision notification (“Read the reasons”) and from the report confirmation. Live in Play: Appeal this decision opens the appeal form; Cancel closes it.
- Show switches between Decisions about posts and Reports you sent, each with its count. Every decision says what we did, why, the rule (guidelines or the law), how we found it, and that a person decided.
- Appeal: until six months after the decision, free; a different moderator looks where possible. After sending: “Your appeal S-000418-A was sent on 20 November.” Outcomes: the decision stands, or we changed it.
- Reports you sent: Waiting for a moderator, Decided: removed, Decided: action taken or Decided: no action, each with one line on what it means.
- Decisions can also be: removed, limited who sees it, a warning, a suspension until a date, a closed account, a note on the story, reports paused, rating raised, labelled as AI-written, title or cover hidden, a contest entry disqualified.
- Questions about reports: when moderators need more, Questions about reports appears with an Answer box that goes only to them.

## J05-SettingsAppearance · Settings: reading and look
- Address: /settings#look
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Night copy: J05-SettingsAppearance-Night

**What changed**
- The agreed Settings board as it is, scrolled to Reading and look: Theme (Day, Night, Follow the device), Story text, Easier reading font and Note counts beside paragraphs, then the Privacy and safety card under it, as the agreed board shows.
- Under them on the page: Comfort (less motion, high contrast). Theme is the agreed three-way choice: Day, Night or Follow the device. The seasonal looks are gone (Robert, 23 Nov). The agreed board leaves out the six year-round colour themes of 7 Nov (Lilac mist, Peach sorbet, Sea glass, Pistachio and butter, Candy floss, Magic Coffin cream), which the live site still offers; whether they go is open (handover, Questions tab).

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Theme: Day, Night or Follow the device; the Night button in the footer is a shortcut to the same choice.
- Story text: the typeface and size of chapters in the reader and editor, the same as Aa in the reader.
- Less motion and High contrast follow the device when it already asks for them (“This device already asks for less motion, so it stays on here.”).

## J06-SettingsLanguage · Settings: language
- Address: /settings#language
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to the Language card inside Account: the interface language as a drop-down and the story languages as typed values, then Connected apps.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Interface language: English, Română, Svenska, Dansk or Norsk bokmål, saved to the account so every device uses it. Before logging in, the site opens in Romanian in Romania and Moldova and in English elsewhere.
- Story languages: lists show stories in these languages first; a story in several languages opens in the first one listed.

## J07-SettingsAccount · Settings: account
- Address: /settings#account
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to Account: Email and logging in (the email, then each way to log in with Connect or Disconnect) and Signed-in devices. Live in Play: Change email opens the new address with the two codes.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Changing the email sends a 6-digit code to both addresses; the old address keeps working until both are typed. Errors: the same address, an address in use, too many tries.
- Ways to log in: email and password, Google, Apple, Microsoft and passkeys. The last way can’t be disconnected (“Connect another one first.”). Joined with Google and no password: Set a password emails a link.
- Signed-in devices: browser and kind of device, This device in bold, Log out for each and Log out of others; a logged-out device may stay open for up to an hour.
- Staff accounts never reach member Settings: on the main site they read only (Robert, 1 Dec).

## J08-Legal · Legal centre
- Address: /legal/:document
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Settings board: Legal in Literata with the six documents as the side links (Terms filled), then each part as a card on the Isabelline box with In short first and Full text closed under it (live in Play on part 2).
- The words follow the decisions since: the operator is named until the company exists (1 Dec), the age check is Didit (2 Dec), stories are never used to train AI (1 Dec), adverts are never based on reading (2 Dec) and plans with payments wait for the company (2 Dec).

**What it does**
- Public; /legal opens the Terms. Six documents, each at its own address: Terms, Privacy notice, Community guidelines, Cookies, Contact and company details, and Accessibility.
- Each part: In short (for anyone 13 and up), then the full text, closed until opened. The status line says Draft until a lawyer has checked it, then “Checked by a lawyer”, with the version and date.
- The operator line reads from one setting: Robert Marian Stănescu, a private person, until the company is registered; then the company’s name and number.
- Before Didit goes live, the privacy notice names it as a processor, with its data processing agreement signed (on the lawyer list).
- When a document changes, members see “The Terms changed” with Read what changed and Accept and continue before they post again; reading carries on meanwhile.

## J09-SettingsMessages · Settings: messages
- Address: /settings#messages
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to Messages inside Privacy and safety: who can start a chat, Let adults message Lia and message requests. Live in Play: the switch for adults shows the rule beside it.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Under 18 starts on People Lia follows. With Nobody, nobody can start a new chat.
- Adults can never message anyone under 16. At 16 and 17, messages from adults are off unless the member turns them on; only the member can.
- Staff accounts can’t be messaged (Robert, 1 Dec).

## J10-Contact · Contact us
- Address: /contact
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board inside the member page: Write to us. in Literata with its line and two notes, and the white card with what it is about, the message and Send message, the one raspberry button. Other ways to reach us sit under it as links.
- The email is hello@ghemotoc.tech (Robert, 24 Nov). Live in Play: Send message shows the receipt line on the green done circle.

**What it does**
- Shown logged in as Lia, so the answer goes to the account’s address; logged out, the form also asks for an email (“The answer and a reference go to this address.”).
- Send message: “Message sent · A receipt with reference C-2026-0311 is on its way. Keep it in case of writing again about the same thing.” with Send another message.
- Errors in words: an empty or too long message, a wrong email; when sending fails: “Try again in a few minutes, or email hello@ghemotoc.tech.”
- A data request sent here is logged by staff and, for anyone under 16, checked with the parent who agreed to the account (H14).
- While the Report a bug tab is on, Other ways to reach us also offers Report a bug, which opens the same panel (J31).

## J11-Report · Report illegal content
- Address: /report
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the agreed Join board inside the visitor page: Report it. in Literata with its line, the two emergency numbers as white notes and the line for authorities under them, and the white card with the form and Send report, the one raspberry button the full width of the card.

**What it does**
- Anyone can use it, with or without an account; it is also the contact point for authorities, including removal orders under Regulation (EU) 2021/784, in English and Romanian.
- Send report stays pressable: pressed with a question unanswered, it says which one beside it. Sent: a receipt with a reference by email, then the decision and how to ask for another look.
- Copied from a published work adds the title, the author and where it was first published. The emergency numbers follow the country of the connection; Wrong country? picks another.

## J12-ReportForm · Report a story
- Address: /s/:story · Report
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed story page with the report dialog in front: the reasons as one list of round choices, Copied from a published work picked with its three fields under it, and Send report, the one raspberry button, with Cancel on the left beside it.

**What it does**
- Opened from Report this story on the story page; the same dialog reports a chapter, comment, profile, picture, message, thread, post, space, list, class note or competition, with its own title.
- Shown as Lia reporting a passage copied from a published book. Thirteen reasons with one line each; Copied from a published work adds where it was copied from (title, author, ISBN or link, the matching passage).
- Send report (raspberry): “Report sent · Thanks. A person on our team will read it and tell you what we decide. Reference: R-2026-1182, received 20 November, 14:32.” with Back.
- A message report sends that message and up to 20 before it, and says so. Refused: own things or deleted items; too many in an hour; reporting paused after unfounded reports.
- Signed out: “Log in to report this.” with Log in, and the public report form for people without an account.
- Desktop and tablets: a dialog in the middle that scrolls inside; phones: a sheet from the bottom.
- Book rules (23 Nov):
- Send report is never greyed out: pressed with a question unanswered, it says which one beside it. It shows "Sent" in place.

## J13-SettingsData · Settings: data and downloads
- Address: /settings#data
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled to Data and downloads: Download data with what is in it and the ZIP, Data requests and Certificates. No save bar: nothing here waits for Save changes, so Download ZIP is the one raspberry button.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled.
- Make a new copy builds the ZIP in a few minutes and a notification says when. The link works only while logged in and for seven days.
- From 13, members download their own data and stories here. A parent or guardian asking for a child’s data is checked against the consent record first (H14).
- Certificates stay here as PDFs; a class certificate that prints a real name is deleted 30 days after the class is archived.

## J14-SettingsSupport · Settings: help and support
- Address: /settings#help
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Help and support is now a card at the end of Account (the agreed board has no Help link): support requests, the Legal centre and Contact us, each with a quiet Open. Moderator mail and reports sit in Privacy and safety.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Support requests open the list (J15); Legal centre and Contact us open their pages. Help is also in the footer on every page.

## J15-Support · Settings: support requests
- Address: /settings/support
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in from Help and support (Account stays filled): the breadcrumb, Support requests in Literata with Ask for help, the one raspberry button, then the requests as rows with the state first in bold.

**What it does**
- Shown as Lia. Each request: subject, number, the state in bold (New, Open, We answered, Waiting for you, On hold, Solved, Closed) and the last update.
- Ask for help (raspberry) opens a new request. Empty: “You haven’t asked for help yet.”
- Reports go to the report form, which reaches the moderators straight away.

## J16-SettingsDelete · Settings: delete the account
- Address: /settings#delete
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Delete account is the last card of Account: Download stories first (live in Play: it opens the ZIP of Word files) and Delete account as the red outlined button, which asks once (J17).
- Delete now (Robert, 4 Dec 2026, 19:49 UTC; the same words as the apps): the card says “Delete now skips the 14 days.”, and a last row, What stays, says forum posts stay under “Deleted user” with no profile, and reports and moderation decisions for as long as the law asks.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- Delete account asks to log in again and then once more in a dialog (J17), which offers Delete in 14 days, Delete now and Keep the account. In 14 days: the account closes at once and is deleted for good 14 days later; logging in before then can cancel it (J18). Now: deleted for good at once (J18c).
- Deleted on the website or in an app, the same way (J19 explains it to someone logged out).

## J17-DeleteConfirm · Settings: delete the account, asked once
- Address: /settings#delete · Delete account
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board with the delete dialog in front: one heading, what happens and when, the username typed to confirm, and Delete account as the red button with Keep the account as the quiet one.
- Delete now (Robert, 4 Dec 2026, 19:49 UTC; the same words as the apps’ last step, J17b): three choices, Delete in 14 days and Delete now as red outlined buttons and Keep the account as the quiet one. The line says what each does, and one more says forum posts stay under “Deleted user”.

**What it does**
- Opened from Delete account (J16) after logging in again. Both delete buttons stay pressable: pressed before the username is typed, they say what is missing beside the field.
- Delete in 14 days logs out everywhere and opens Account closing (J18). The email confirms it and says how to cancel.
- Delete now deletes the account and everything in it at once, logs out everywhere and opens Account deleted (J18c); an email confirms it. Forum posts stay under “Deleted user” with no profile; reports and moderation decisions stay for as long as the law asks, without the profile. It skips only the 14 days: content held for an open safety case or an authority’s order follows the retention schedule as before.
- Keep the account closes the dialog.

## J18-AccountClosing · Account closing
- Address: /account/closing
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the agreed Join board: Closing. in Literata with its line, and the white card with the date it goes for good and Keep the account, the one raspberry button, with Log out quiet under it.
- Delete now (Robert, 4 Dec 2026, 19:49 UTC: Delete now beside the 14-day wait, as in the apps): a red outlined Delete now under Log out, with one line saying it skips the 14 days. The dates follow today: closed 4 December, deleted for good on 18 December.

**What it does**
- What a member sees on logging in during the 14 days after deleting their account: every address opens this.
- Keep the account (raspberry): “Welcome back. The account is open again.” and everything comes back as it was. Log out leaves it closing.
- Delete now asks once, in a dialog with the username typed to confirm (as J17), then deletes the account at once, logs out everywhere and opens Account deleted (J18c).
- An email confirms the closing on the day, and another the deletion when it happens.
- An account closed for being unused for 5 years says so: “We closed the account because nobody had logged in for 5 years. We delete it for good on …”.

## J18c-AccountDeleted · Account deleted
- Address: /account/deleted
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- New (Robert, 4 Dec 2026, 19:49 UTC: Delete now beside the 14-day wait; the same words as the apps’ J18c): Deleted. in Literata with its line and two notes, what stays and what is kept for the law, and the white card with the green done circle and Done, the one raspberry button.

**What it does**
- Opened by Delete now (J17 or J18). The account is already deleted and logged out everywhere, so the bar is the visitor’s, with nothing on its right.
- Done opens the home page for visitors (A02). An email confirms the deletion.
- Opened again later, or by anyone who didn’t just delete an account, /account/deleted goes to the home page.

## J19-DeleteAccountPublic · How to delete an account
- Address: /delete-account
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the agreed Join board: Delete an account. in Literata with its line and two notes (downloading stories first, and the 14 days), and the white card with the three steps and Log in, the one raspberry button.
- Help comes from hello@ghemotoc.tech (it was support@ghemotoc.com).
- Delete now (Robert, 4 Dec 2026, 19:49 UTC): step 3 offers Delete in 14 days or Delete now, the second note says what each does, and a third says what stays.

**What it does**
- Public, for the app stores and anyone logged out: deleting works on the website as well as in the apps.
- Two choices at the end, as in the apps: Delete in 14 days closes the account at once and deletes it for good 14 days later, and logging in before then can cancel it (J18); Delete now deletes it for good straight away (J18c).
- Can’t log in? hello@ghemotoc.tech answers, after checking the account is theirs.

## J20-SupportNew · Settings: ask for help
- Address: /settings/support/new
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in: the breadcrumb, Ask for help in Literata and one card with what it is about, the subject and the message, then Send (the one raspberry button) and Cancel on the left. The safety line sits under it.

**What it does**
- Seven topics: Account, Writing, Reading, A safety question, School or university, Something isn’t working, Something else.
- Send (raspberry): “Sent. Your request is #2042. We’ll answer you here.” with Open a request. Answers also arrive by email from the support team.
- The username goes with the message, never the age or the age check.
- Book rules (23 Nov):
- Send is never greyed out: pressed with a field missing, it says what is missing beside the field.

## J21-SupportRequest · Settings: one support request
- Address: /settings/support/:id
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in: the breadcrumb, the request’s subject in Literata with its state first in bold, the conversation as boxes (Lia’s on white, the team’s on lilac) and the answer field with Send, the one raspberry button.

**What it does**
- Shown as Lia. The messages in order; the team signs as The support team.
- Answer (plum Send), text only. Answering a solved request opens it again; a closed one says “This request is closed. If you need more help, ask again and mention #2041.”
- Joined with another request: “This request continues as #2043.” Not on this account: “We couldn’t find this request on your account.”

## J22-ModMail · Settings: moderator mail
- Address: /settings/moderator-mail
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in from Privacy and safety: the breadcrumb, Moderator mail in Literata with Write to the moderators, the one raspberry button, then the threads as rows with the state first in bold.

**What it does**
- Shown as Lia. Opened from Need to talk to us? on Reports and decisions and from a decision’s Ask the moderators a question.
- Each conversation: subject, reference (and the decision it’s about), the state in bold (Waiting for the team, Answered, Closed) and the last update.
- Empty: “You haven’t written to the moderators yet.” A suspended member can still write here.

## J23-ModMailNew · Settings: write to the moderators
- Address: /settings/moderator-mail/new
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in: the breadcrumb, Write to the moderators in Literata and one card with the decision it is linked to, the subject and the message, then Send and Cancel on the left.

**What it does**
- Opened from Write to the moderators, or from a decision (then linked to it, as shown).
- Send (raspberry): “Sent. Your reference is M-000232. We’ll notify you when the team answers.” with Open the conversation.
- Every field is needed (“Fill in every field.”). Too many in an hour: “You’ve sent a lot of messages in the last hour. Try again in 20 minutes.”
- Book rules (23 Nov):
- Send is never greyed out: pressed with a field missing, it says what is missing beside the field.

## J24-ModMailOne · Settings: one moderator mail thread
- Address: /settings/moderator-mail/:id
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- The agreed Settings board one step in: the breadcrumb, the subject in Literata with its state first in bold and the decision it is about, the conversation as boxes (the team’s on lilac) and Reply with Send, the one raspberry button.

**What it does**
- Shown as Lia. The member’s messages and the team’s answers in order; the team signs as The moderation team, never as one person.
- Reply (plum Send) is text only. Answering a closed thread opens it again. The state in bold follows the conversation.
- Not found: “We couldn’t find this conversation on your account.”

## J25-Help · Help
- Address: /help
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the lilac hero of the agreed Home: How can we help? in Literata with the search under it and the three questions asked most this week on the yellow note beside them, then the eight help sections as box cards four across, then Popular questions beside Still stuck.
- Sections follow the decisions since: Plans (free while we test, Pro and Premium, adverts) replaces Ads and Sponsors; the age check is Didit. Live in Play: the first question opens in place.

**What it does**
- Public. The search narrows the sections and the questions as it is typed, with no Search button; a line read by screen readers says how many match, or “Nothing matches. Try other words, or ask below.”
- Staff write the sections, pages and questions in Staff › Website, one page per item with a language picker; an unfinished translation shows the whole English page.
- Popular questions open in place, one at a time. Still stuck?: Ask for help (a support request), Contact us, Report something and the community guidelines.

## J26-HelpArticle · Help: one help page
- Address: /help/:section/:page
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the agreed reading pages: the breadcrumb, the title in Literata with its date and reading time, the text in long-reading type with numbered steps, and a side column with In this page and Still stuck?

**What it does**
- Public. The breadcrumb leads back to Help and names the section; the line under the title gives the updated date and the reading time.
- The page is one card, at most 960 wide, with the text at most 720 wide, so lines stay easy to read at every size.
- A missing page: “We can’t find that help page · It may have moved or been taken down. All help pages are on the Help page.” with a link back to Help pages.

## J27-SettingsPlan · Settings: plan
- Address: /settings#plan
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- New, for the Plan link on the agreed Settings board: the plan Lia has (Pro, free for 12 months, since she joined before 31 December), the Free while we test notice, and Compare plans (live in Play) with Robert’s prices of 2 December: Free, Pro and Premium, each for readers, writers or both.
- No buy buttons: there are no payments until the company exists (Robert, 2 Dec). The until-date counting 12 months from joining is a proposal.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled.
- Free while we test: every Premium feature is open to everyone until payments start; nothing asks for a card (Robert, 2 Dec).
- Joined with an invitation: Pro free for 24 months. Joined by 31 December 2026: Pro free for 12 months (Robert, 2 Dec).
- Once payments start: joiners up to 31 December can remove adverts for about €2 a month; later members pick a plan. Free and Pro show adverts, never based on what anyone reads; Premium shows none.
- Bookshelves: Free has three of ten books each, Pro ten, Premium no limit.

## J28-Unsubscribe · Stop notification emails
- Address: /unsubscribe
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Derived from the agreed Join board: Fewer emails. in Literata, and the white card with what stops and what still comes, and Stop these emails, the one raspberry button. Live in Play: the done line on the green circle, with Open Settings.

**What it does**
- Opened from the one-click link at the foot of every notification email; works without logging in. Live in Play: Stop these emails shows the done notice.
- An old link: “This link doesn’t work any more. Log in and change your emails in Settings.” A link missing its key: “Open the link from the email again.”
- Account, safety and legal emails can’t be stopped.

## J29-NotFound · Page not found
- Address: any unknown address
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the agreed Join board inside the member page: Lost the thread. in Literata with its line, and the white card with the search, Go to Read (the one raspberry button) and Go to Home.

**What it does**
- Any address that doesn’t exist, and stories that were made private or removed. The page answers with “not found” for search engines.
- Go to Read (raspberry) and Search ghemotoc; the bars stay, so the rest of the site is one tap away.

## J30-TrialFeedbackTab · Report a bug: the tab
- Address: every member page while we test
- Bundle: NEWLOOK-2 (Top bar, footer and the parts on every page)
- Canvas page: Account and help

**What changed**
- The agreed story page with the Report a bug tab on the right edge: a thin plum outline, white inside, halfway down, fixed while the page scrolls.
- Slimmer (Robert, 4 Dec): 21 px across instead of 44, as on the live site: Inter 12 px words, a 12 px bug icon and a 1 px plum edge.
- The trial tab stays while we test, as the thin plum outline tab Robert asked for; reports go to Staff › Support as tickets and to hello@ghemotoc.tech.

**What it does**
- Shown while we test (a switch staff turn off), to members who are logged in. Never on staff pages.
- Drawn 21 px across, with an invisible strip that keeps the press area 25 px wide (WCAG 2.2, 2.5.8 asks for 24); it opens the Report a bug panel (J31).

## J31-TrialFeedbackOpen · Report a bug: the panel
- Address: every member page while we test
- Bundle: NEWLOOK-2 (Top bar, footer and the parts on every page)
- Canvas page: Account and help

**What changed**
- The agreed story page with the Report a bug panel in the bottom-right corner: what it is as a segmented choice, what happened, the line about what goes with it, then Send in plum (the page behind keeps its one raspberry button) and Cancel, on the left.
- The trial tab stays while we test, as the thin plum outline tab Robert asked for; reports go to Staff › Support as tickets and to hello@ghemotoc.tech.

**What it does**
- The tab hides while the panel is open. Cancel and Escape close it and keep the text until the page is left.
- Send stays pressable: pressed with nothing typed, it says what is missing beside the field.
- Each report reaches Staff › Support as a ticket, and hello@ghemotoc.tech by email.

## J32-TrialFeedbackSent · Report a bug: sent
- Address: every member page while we test
- Bundle: NEWLOOK-2 (Top bar, footer and the parts on every page)
- Canvas page: Account and help

**What changed**
- The same panel after Send: the thank-you on the green done circle with Close.
- The trial tab stays while we test, as the thin plum outline tab Robert asked for; reports go to Staff › Support as tickets and to hello@ghemotoc.tech.

**What it does**
- Close returns to the page and the tab comes back.
- If sending fails, the text stays and a quiet line says “That didn’t send. Try again in a moment.”

## J33-TrialComputerOnly · Phones and tablets: the apps
- Address: every address, on phones and tablets
- Bundle: NEWLOOK-2 (Top bar, footer and the parts on every page)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The website is for computers; phones and tablets get the apps, for iPhone, iPad and Android, by March 2027 (Robert, 1 Dec). Until then this page replaces the trial’s computers-only page.
- Derived from the agreed Join board: Apps on the way. in Literata, and the white card with the link of the page that was opened and Copy link, the one raspberry button.

**What it does**
- Phones and tablets (told by the device, not by the window width) see this page on every address. Computers never see it, even in a narrow window.
- Copy link copies the address that was opened, so it can be sent to a computer; it then says Copied.
- Once the apps are in the stores, this page links to them instead (proposal).
- Drawn at the canvas width like every board here; on a phone the title, the line and the card stack in that order, as the Join pages do.

## J34-SettingsReading · Settings: how chapters look and reading days
- Address: /settings#chapters
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed Settings board as it is: the member bar, Settings in Literata with the seven links on the left (the section in view filled), the cards on the Isabelline box with rows of label, line and control, and Save changes with Undo changes under them.
- Scrolled down Reading and look: How chapters look (a preview on the paper, then Paper, Time left and the side panel), Reading days and Offline reading. Typeface and size live once, in Story text on the agreed card.

**What it does**
- One Settings page, as on the agreed board: the links on the left jump to each section and the one in view is filled. Changes wait for Save changes; Undo changes puts them back, and leaving with changes not saved asks first (“Leave without saving?”).
- The same choices as Aa in the reader, in step both ways, remembered on the account. The preview changes at once.
- Side panel when a chapter opens: Shown (default) or Hidden, the wide reader. The reader remembers the last choice and this setting follows it.
- Reading days: the daily target, the reminder time and Turn off and delete the minutes (live in Play). Library keeps the chart and a Change link here.
- Offline reading arrives with the apps (Robert, 1 Dec: every app by March 2027).

## J35-AboutUs · About us
- Address: /about
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Account and help

**What changed**
- Derived from the lilac hero of the agreed Home: A home for writing and reading. in Literata with what ghemotoc is, and the name on the yellow note beside it; then the four things it stands for as box cards; Who makes it with Questions or ideas? under it (Contact us, the one raspberry button, and Start reading), beside Good to know.
- The words follow the live page except where decisions changed them: adverts are never based on reading and never in class spaces, but no longer kept from under-16s (Robert, 2 Dec); Who can join? says anyone 18 or over, from any country, with no invitation, as the live page has since 3 Dec (adults_only stays on until the age check and parental consent exist); from 13 after that.

**What it does**
- A landing page of type information that staff edit in Website › Landing pages, so the words change without a developer; English and Romanian are seeded. /c/about opens the same page.
- Who makes it names Robert as founder, first name only, no photo (Robert, 30 Nov). No company name on this page; the legal pages name the operator from one setting.
- About us sits in the footer on every page, above Contact us. The same page for visitors and members.

## E01-EmailTemplate · Emails: the template every email uses
- Address: every email ghemotoc sends
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Emails

**What changed**
- Derived from the agreed Join card: the white card with 16 px corners on the lilac band, the heading in Literata, the words in Inter and one raspberry button with 12 px corners (it was a plum pill).
- Four views of the same email: the line in the inbox, the plain-text part sent with it, the email on a computer at 600 px, and the same email on a small screen with the button the full width.

**What it does**
- One layout for every email: the account emails from the Send Email hook, the notifications and notices, parents, teachers and support. Every email goes through the one send-email sender, from hello@ghemotoc.tech, through Brevo.
- Built the email way: tables and inline styles, 600 px wide on computers and fluid under 600 px, where the button takes the full width. The only picture is the logo, a PNG at twice the size with the alt text “ghemotoc”.
- Fonts: Literata for headings, Inter for words, each with a safe fallback (Georgia, Arial) for mail apps that block web fonts.
- Day colours only, with color-scheme: light; if a mail app forces dark mode, the raspberry button and dark text still read.
- The hidden first line (preheader) is the link note, so the inbox shows “The link works once and expires after an hour.” instead of the heading twice.
- Every email has a plain-text part with the same words. Staff edit the words in Interface text; {{link}}, {{code}} and the names stay locked.

## E02-EmailAccount · Emails: the account
- Address: sent by the Send Email hook
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Emails

**What changed**
- The six account emails on the one template: confirm the email, the reminder on day 7, the log-in link, reset password, password changed and the code to change the email.
- The waiting-list email is gone: sign-up is open in every country (Robert, 2 Dec). The reminder on day 7 takes its place; an account still unconfirmed on day 30 is deleted (Robert, 2 Dec).

**What it does**
- Links: one button, then the full link written out under it for anyone whose button doesn’t work. Links work once and expire after an hour.
- Codes: the code sits in a box in large type with a space after three digits; the field in Settings ignores the space when it is pasted. There is no button: the code is typed where it was asked for. “Code to confirm it’s you” uses the same layout.
- Password changed reports something done, so it has no “If you didn’t ask for this” line; its button goes to Reset password.
- The reminder goes once, on day 7, only while the email is unconfirmed. On day 30 an unconfirmed account and everything in it are deleted, with no further email.

## E03-EmailNotifications · Emails: notifications and notices
- Address: sent by the notification jobs
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Emails

**What changed**
- One thing right away, the daily round-up, a private message, the account notice after 5 unused years, a moderation decision and a change to how someone logs in, on the one template.
- New-chapter dots become bold words (Robert, 4 Dec): each row of the round-up is plain text with people in bold and story titles in Literata, no dots.
- Two account notices added for Delete now (Robert, 4 Dec 2026, 19:49 UTC): the account is closing (after Delete in 14 days) and the account is deleted (after Delete now, or on the 14th day).

**What it does**
- The closing email goes the moment Delete in 14 days is pressed and says how to keep the account or delete it at once. The deleted email goes the moment the account is deleted, by Delete now or on the 14th day. Both are always sent and are the last emails the account gets.
- Right away and the daily round-up use the same list: one row per thing, at most 8 rows, then See everything on ghemotoc.
- Messages never carry the words of a message; the button opens the chat.
- Every notification says why it came, with a link to the right settings, and Stop these emails with one click (also sent as a List-Unsubscribe header).
- Account and safety emails (the account closing, a moderation decision, ways to log in, data requests) say “This email is about your account and safety, so we always send it.” and have no unsubscribe link.
- No covers or avatars in emails: mail apps block pictures by default.

## E04-EmailPeople · Emails: parents, teachers and support
- Address: sent by staff and the account jobs
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Emails

**What changed**
- The parent’s request, the parent’s check before a data copy, the teacher check, the support receipt, a support reply written by a person and the class archived notice, on the one template.
- Deadlines and safety lines sit on the yellow note of the agreed Join board (it was a soft amber box). The parent’s deadline follows the 14 days: asked on 20 November, so 4 December.

**What it does**
- Parent or guardian: the heading says who asked and what for; the page behind the button says what is kept, how under-18s are protected and that the age check is done by Didit.
- If nobody says yes by the deadline, the account and its data are deleted. The parent can withdraw consent at any time from the same page.
- A data copy for a child goes only after the parent who agreed confirms it was asked (H14); the data never travels by email.
- Support: replies are written by a person, so they open with the request number and subject and keep the words as written; the danger line (112) sits on the yellow note under them.
- Teachers: the class archived notice keeps the 30 days before real names on class certificates are deleted (17 Oct decision).

## E05-EmailLanguages · Emails: English and Romanian
- Address: every email, in one of two languages
- Bundle: NEWLOOK-13 (Emails and link previews)
- Canvas page: Emails

**What changed**
- Two languages instead of five: emails go out in English and Romanian only (Robert, 2 Dec). The Swedish, Danish and Norwegian drafts are dropped.
- The same email side by side in both languages, with the rule for which one is sent above them.

**What it does**
- Romanian when the account’s country is Romania or Moldova, or its language is Romanian; English for everyone else.
- A parent or teacher who has no account gets the language of the account the email is about.
- English and Romanian are today’s words from email.json. Robert reads every new Romanian line before it goes out.
- The layout never changes with the language: longer words wrap, the button grows, nothing is cut.

## A01-Home-Night · Home, signed in, at night
- Address: /
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Night copies
- Night copy of A01-Home

**What changed**
- The agreed NightHome layout in the night rule’s colours (Robert, 4 Dec: black, white and grey only): the sky hero and the yellow Writing card become grey #26262B with white words; the raspberry Finish chapter 14 stays the one main button.
- What people are saying sits in #18181B boxes with #232327 quotes; Continue reading keeps its covers in their own colours.

## A02-HomeVisitor-Night · Home, signed out, at night
- Address: /
- Bundle: NEWLOOK-3 (Home and the Writers’ hub)
- Canvas page: Night copies
- Night copy of A02-HomeVisitor
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightMain layout: the bars #141416, every colour band grey #26262B with white words, the passage card dark with story text #ECE7EF and the pink bookmark.
- Join free stays raspberry; the second Join free in the bar stays quiet, so there is still one main button in view.

## A04-Read-Night · Read, at night
- Address: /discover
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Night copies
- Night copy of A04-Read

**What changed**
- The agreed NightRead layout: Featured this week and the side Writing card on grey #26262B, rows of covers on #0E0E10 with white titles and grey writers.
- Banners keep their #6B6B75 dashed edge and say Advertisement · Not based on what you read in grey.

## A18-Classics-Night · Read: classics, at night
- Address: /ro/ro/read/classics
- Bundle: NEWLOOK-4 (Read, search, guides and classics)
- Canvas page: Night copies
- Night copy of A18-Classics
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightClassics layout: the band grey #26262B (it was deep plum: Robert’s night rule, 4 Dec), the passage card #1C1C20 with story text #ECE7EF and the pink bookmark, Romanian pressed in plum-violet.
- How a classic gets here moves to #141416 with plum-violet numbers.

## B01-Story-Night · Story page, at night
- Address: /s/:storySlug
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Night copies
- Night copy of B01-Story

**What changed**
- The agreed NightStory layout: the title in white on #0E0E10, the most talked-about line on grey #26262B, chapter rows on hairlines #2A2A2F with New in raspberry.
- Continue chapter 14 stays the one raspberry button; Add to library is quiet with a #6B6B75 edge.

## B02-Reader-Night · Reader, at night
- Address: /s/:storySlug/:chapterCode
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Night copies
- Night copy of B02-Reader
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Story text #ECE7EF in Literata on the #141416 paper (Robert, 4 Dec); the chapter title white; note counts beside paragraphs in grey boxes.
- The two 160×600 rails keep their dashed edge; the status strip on the paper stays grey.

## B03-ReaderComments-Night · Reader: notes open, at night
- Address: /s/:storySlug/:chapterCode/:spot
- Bundle: NEWLOOK-5 (Story page and reader)
- Canvas page: Night copies
- Night copy of B03-ReaderComments
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightReader layout: the quoted line on grey #26262B with white words, each note in a #18181B box, the writer’s answer in raspberry with white words.
- Post note stays the one raspberry button in the panel.

## C01-Library-Night · Library, at night
- Address: /library
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Night copies
- Night copy of C01-Library

**What changed**
- The agreed NightLibrary layout: every bookshelf on grey #26262B (no deep colour fills, Robert’s night rule) and its empty places dashed in a light line.
- Shelves is pressed in plum-violet; 3 shelves of 10, free and Private until 18 read in grey.

## C04-Profile-Night · Writer profile, at night
- Address: /u/:handle
- Bundle: NEWLOOK-6 (Library and profiles)
- Canvas page: Night copies
- Night copy of C04-Profile
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightProfile layout: the name band grey #26262B with white words, Following in plum-violet, In numbers on #2A2A2F hairlines.

## D01-Write-Night · Writing, at night
- Address: /write
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Night copies
- Night copy of D01-Write

**What changed**
- Story rows in #18181B boxes, the week strip and goal ring in plum-violet and white, the writing tools band grey #26262B with white words.

## D05-Editor-Night · Chapter editor, at night
- Address: /write/s/:storySlug/c/:chapterCode
- Bundle: NEWLOOK-7 (Write)
- Canvas page: Night copies
- Night copy of D05-Editor

**What changed**
- The agreed NightEditor layout: the paper #141416 with the chapter text #ECE7EF, the chapter list with the open chapter in plum-violet, Today 412 words written on grey #26262B.
- Publish chapter stays the one raspberry button.

## E11-Inbox-Night · Inbox, at night
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Night copies
- Night copy of E11-Inbox
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightInbox layout: Everything pressed in plum-violet, each row on #18181B, own messages in raspberry with white words, a quoted line on grey #26262B.

## E20-Atlas-Night · Story Atlas, at night
- Address: /plan
- Bundle: NEWLOOK-8 (Story Atlas)
- Canvas page: Night copies
- Night copy of E20-Atlas

**What changed**
- Cards and the map on #18181B with #2A2A2F edges; character cards grey #26262B with white names.

## F01-Together-Night · Together, at night
- Address: /forums
- Bundle: NEWLOOK-9 (Together and Inbox)
- Canvas page: Night copies
- Night copy of F01-Together

**What changed**
- Forum rows on hairlines, the prompt of the week on grey #26262B, New thread raspberry; unread counts stay bold white.

## G03-Class-Night · Class space (pupil), at night
- Address: /spaces/:spaceSlug
- Bundle: NEWLOOK-10 (Classes)
- Canvas page: Night copies
- Night copy of G03-Class
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The class band and class points on grey #26262B, assignments in #18181B boxes, a deadline in pink.

## H01-SignUp-Night · Getting in: join, at night
- Address: /sign-up
- Bundle: NEWLOOK-11 (Join and log in)
- Canvas page: Night copies
- Night copy of H01-SignUp
- Live in Play: the board responds to clicks on the canvas

**What changed**
- The agreed NightJoin layout: the big words white, the bubbles on grey #26262B and #232327, the form in a #18181B box with #6B6B75 field edges; Join free raspberry.
- The Google, Apple and Microsoft buttons keep their own colours, as their brand rules ask.

## J05-SettingsAppearance-Night · Settings: reading and look, at night
- Address: /settings#look
- Bundle: NEWLOOK-12 (Settings, account and help)
- Canvas page: Night copies
- Night copy of J05-SettingsAppearance

**What changed**
- The agreed NightSettings layout: Night pressed in the Theme buttons, the side menu with Reading and look in plum-violet, switches on in raspberry, groups in #18181B boxes.

## S01-StaffToday · Staff: Today
- Address: /staff
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas Today board: the removal-order banner, the shift note, one Needs you list across every area, sorted by deadline, and the numbers folded away.
- In the agreed look: the matte lilac top bar and side menu with the plum Staff strip and Staff tag, the white page, Isabelline boxes, Literata headings and Open the order as the one raspberry button.
- Dates move to the demo day, Friday 20 November; the manual age check is Didit’s (Robert, 2 Dec); the menu has no Waiting list (deleted 30 Nov).
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- The staff home after signing in with a ghemotoc.tech account. It lists only what the role can act on; view-only staff see no area with personal data.
- The banner shows only while a removal order is open, with the time left; Open the order goes to the order’s case.
- Needs you mixes every queue, most urgent first; a deadline under 8 hours is in the warning colour with a clock. Show 4 more adds the rest.
- Numbers and Who opened uploaded pictures fold, so the page opens on the work. Who opened uploaded pictures shows to owners only.
- The side menu: Today, the pinned pages, then Safety, People, Content, Website and System; only the open page’s group is open, and each closed group shows one total. In Play the group heads fold.

## S02-StaffQueue · Staff: Moderation queue
- Address: /staff/moderation
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas queue (List with side panel): saved views as tabs, one search, Filter and sort, the cases table and the picked case on the right.
- A picked row takes the lilac fill and is announced as pressed; the staff canvas’s plum bar on its left edge goes (no left accent bars).
- Tabs, buttons and fields take the agreed 12 px corners and plum selected state; Claim (or Open the case) is the one raspberry button.
- Robert is the one signed in, so his cases say You; the copied-work case is now “Glass Harbour”, so it isn’t confused with The Salt Mine Choir.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Most urgent first: the removal order (1 hour), then Same day, 48 hours and 7 days. A deadline under 8 hours is in the warning colour with a clock.
- In Play, press a case number to open it on the right; the list keeps its place. Keys: J and K move, C claims, N goes to the next case, ? lists every key.
- The panel shows the reported item, the account, how many reports, the reporter’s age group (never the name), who claimed it and the reported words.
- A self-harm case shows the safeguarding steps: claim it, send the support message with the helplines for the member’s country, then decide.
- Saved views: Open, Claimed by me, Reporter under 18, Waiting over a day; Save this view adds one.

## S03-StaffCase · Staff: one case
- Address: /staff/moderation/R-2318
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas case (Record page): the reported content and the reporter’s note open, the account, our own records, the reporter, the statement of reasons and the history folded.
- Sections are Isabelline boxes with 20 px Literata headings and a chevron; What you can do stays beside them, with Decide as the one raspberry button.
- Dates move to the demo week (reported Thursday 19 November, 22:14; claimed Friday 08:41). The statement of reasons drops “your” (interface copy has no possessives).
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Opened from the queue or from Today. Everything a moderator needs to decide is open; the rest folds. In Play each heading opens and closes its section.
- The reporter is shown by age group and track record only; the reported account never learns who reported it.
- Decide needs a decision and the rule; it sends the statement of reasons in the member’s language (DSA art. 17). Undo works for 10 seconds instead of an “Are you sure?” box.
- Make an evidence pack keeps a safeguarding record for the authorities. Ask a second moderator hands the case on without closing it.

## S04-StaffAccount · Staff: one account
- Address: /staff/users/@nightrider_x
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas account (Record page): the summary line, the open case, then Status and age, Sanctions, What they made, Reports, Signed-in devices and Account history as folding sections.
- Reset pen name becomes Change details…: staff may change a member’s username, pen name, bio, picture, country and language, each with a reason, an audit-log row and a notice to the member (Robert, 28 Nov).
- The age check line names Didit (Robert, 2 Dec); the plan line follows the free Pro for everyone who joins by 31 December (Robert, 2 Dec).
- Ban… is the one danger button, outlined in the warning colour; Open the case is the one raspberry button.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Opened from Users, a case or Find. The user ID shows shortened with Copy; it never appears on the member site.
- The email stays masked until Show, and every Show is logged. Private messages stay hidden unless a report attaches them.
- Every action asks for a reason and goes in the audit log; Suspend and Ban also send a statement of reasons. Exports and deletion start a data request instead of acting here.
- In Play each section heading opens and closes it.

## S05-StaffUsers · Staff: Users
- Address: /staff/users
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas Users list (List with side panel): saved views, one search, the table, and the picked account on the right. Emails stay out of the table and show only in the side panel, masked.
- Newest first now really is newest first (the staff canvas listed the oldest first under that label).
- Status words for sanctions (Suspended, Restricted) are in the warning colour with an icon; Open the account is the one raspberry button.
- Ages show as age groups only: 18 or over, or Waiting for a check while Didit hasn’t decided.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Who can open it follows the roles table: owners, admins and moderators act, support only views, and view-only staff never see it (personal data). Every view of the list is logged and there is no export.
- Emails stay masked (n•••@g••••.com) until Show, which is logged with the reason.
- In Play, press a name to open the account on the right; J moves to the next one. Open the account goes to the full record page.

## S06-StaffEditor · Staff: website page editor
- Address: /staff/website/pages/home
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas editor: the language tabs, the text in folding sections, Show from with date, time and time zone, and the live preview on the right.
- The preview shows today’s agreed home page hero (Read and write stories with readers who care., Join free and Start reading) instead of the old invite-only words; the draft changes one thing, 1,084 classics to 1,120.
- Languages are the five launch languages: English (main), Română, Svenska, Dansk and Norsk bokmål, each with how complete it is.
- The preview follows the frame: by day in the day frame, at night in the night frame, with By day and At night to switch it.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- English is the main language. A translation shows to visitors only once every text the English page has is filled; until then they read the English page (LOCALISE-2).
- In Play, English and Română switch the fields and the preview. Counters say how many characters are left; screen readers hear them.
- Safety lines carry legal weight, so only admins and the owner edit them. Publish takes effect at the Show from time, Bucharest time; version 4 stays up until then. Restore brings an earlier version back as a draft.
- Every publish goes in the audit log with the before and after text.

## S07-StaffSettings · Staff: content settings
- Address: /staff/settings
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas settings: one folding group a topic with a summary of what is on, switches in rows, and the bar that holds unsaved changes.
- Who can join follows the decisions since 27 Nov: Open sign-up replaces Invite only, the Waiting list switch goes, Adults only says it switches off once Didit is live, and Pro for early members holds the 31 December offer.
- Ads and sponsors becomes Ads (off until AdSense approves; non-personalised only) and Payments is new (off until the company exists).
- The unsaved change is marked “Not saved” in words on its row; the save bar asks for the reason before Save, the one raspberry button.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Only admins and the owner change settings. Each change applies within a minute of Save and goes in the audit log with the reason and the before and after values.
- Groups fold; in Play each heading opens and closes its group. A group’s summary counts what is on and says when a change isn’t saved.
- Undo puts every unsaved switch back. Leaving the page with a change not saved asks once.

## S08-StaffFind · Staff: find anything (Ctrl K)
- Address: /staff (Ctrl K from any page)
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas Find: the box over the dimmed page, the scope buttons, results grouped by kind with the first one picked, and the keys along the foot.
- Results all match what was typed (night): the account, its two cases, the story under the removal order and a support ticket; the staff canvas mixed in pages that didn’t match.
- The picked result takes the lilac fill and shows Enter; the scopes are the agreed segmented buttons.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Ctrl K, or the Find field in the bar, opens it from any staff page; Esc closes it and puts the focus back.
- Pages, accounts, cases, stories and support tickets, grouped; only what the role can open is shown. Searching by email is logged.
- Arrow keys move, Enter opens. The scopes narrow the search to one kind.

## S09-StaffRail · Staff: the menu folded to a rail
- Address: /staff/stories
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff

**What changed**
- Redrawn from the staff canvas rail board: the menu folded to 72 px icons with each group’s total, giving the Stories list the full width.
- Ratings are the new three, Everyone, Young Adult and Adult (Robert, 3 Dec), and the category column shows the category and the genre (Fiction · Mystery).
- The staff canvas said “Filter: with open reports” over stories with none; it now sorts by open reports, then the latest update.
- Open reports are in the warning colour with a flag, so they don’t rely on colour alone.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Fold the menu at the foot of the side menu; the rail remembers it. The open page’s group has the plum fill; hover or focus names each icon.
- Stories lists every story, classics included, searchable by title, a current or earlier username, or the user ID. No bulk actions (S1-E11-07).

## S10-StaffGuides · Staff: Guides
- Address: /staff/website/guides
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas Guides list: tabs for Drafts, Waiting for review, Published and Due for review, the table, and the picked guide with the reviewer’s note on the right.
- Authors and reviewers are named by their staff usernames (robert_ghemotoc, ana_ghemotoc; Robert, 1 Dec) instead of [author] and [reviewer].
- The guides match the member Guides pages: the published ones are live there, and the ones still in review (Point of view, Writing a good blurb) aren’t.
- Due for review is empty on the demo day, since the first guides went live in November; the canvas showed one due a year early.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Content editors write and review guides; only admins and the owner publish them (GUIDES-1). Nobody reviews their own guide.
- In Play the tabs switch the list. Review opens the guide editor with Approve and Send back.
- A guide is due for review 12 months after publishing; Opened counts are daily totals with no personal data.

## S11-StaffGuideEditor · Staff: guide editor
- Address: /staff/website/guides/point-of-view
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff
- Live in Play: the board responds to clicks on the canvas

**What changed**
- Redrawn from the staff canvas guide editor: English first with a tab a language, the fields in folding sections, the live preview, then Review (Approve or Send back with a note) and Show from with Publish.
- The guide in review is Point of view by ana_ghemotoc, reviewed by robert_ghemotoc; its classic example is Ion by Liviu Rebreanu from the library.
- Approve is the one raspberry button for the reviewer; Publish is quiet until the guide is approved.
- The preview follows the frame (by day or at night), with By day and At night to switch it; the Try it box takes the agreed yellow card.
- At night the page takes the agreed night colours (#0E0E10 page, #141416 bar and menu, #18181B boxes, plum-violet #7F319A for the open page); warnings turn amber (#FFC98A on #2A2118), as the staff canvas set, so they never look like the raspberry button.

**What it does**
- Content editors write and review; only admins and the owner publish (GUIDES-1). Nobody approves their own guide; sending a guide back needs a note.
- In Play, English and Română switch the fields and the preview. A translation shows to readers only once every required field is filled; until then they read the English guide (LOCALISE-2).
- The address is /country/language/guides/area/guide and keeps its end in every language. A guide is due for review 12 months after publishing.

## S13-StaffSignIn · Staff: sign in
- Address: /staff/sign-in
- Bundle: NEWLOOK-14 (Staff site)
- Canvas page: Staff (Version 60, builder gap 12 Dec 2026)
- Live in Play: the three states under the card switch between the first visit, a personal Google account and the 15-minute pause

**What changed**
- NEW (Robert, 5 Dec 2026: staff sign in on a page of their own and land straight on /staff). Replaces the 17 Oct StaffSignIn board, which said ghemotoc.com; the domain is ghemotoc.tech (Robert, 1 Dec).
- The staff bar without Find, the menu or a person (nobody is signed in), and Not staff? Member log-in on the right. One card on the page: the Staff kicker, Sign in, one line with the i, and Continue with Google, Google’s official G unchanged.
- The old two-step list goes: Google runs its own two-step check on its page, so the card is one button. The explanations move into the i; recovery and first sign-in fold under Stuck?.

**What it does**
- Opened at /staff/sign-in, and from any /staff address while signed out (it comes back to that address after signing in). Continue with Google opens Google’s page and returns to /staff, Today (S01).
- Only accounts on the staff domain (STAFF_EMAIL_DOMAIN, ghemotoc.tech) get in, and only when an owner or admin made them; a new account starts view-only, without areas holding personal data (Robert, 1 Dec).
- A personal or member Google account: “That isn’t a ghemotoc.tech account” with Sign in with the work account, or use the member log-in. Nothing is created.
- After 5 failed tries in a row: paused for 15 minutes (not built: docs/board-fixes.md).
- Sessions end after 12 hours; changing a role asks for a fresh sign-in within 15 minutes (architecture 1.8.3).

## Q01-Covers · Quality check: every cover colour
- Bundle: NEWLOOK-1 (Colours, type, components and the cover palette)
- Canvas page: Quality check
- Night copy: Q01n-CoversNight

**What it does**
- A sheet for checking, not a page of the site.
- Every contrast figure is worked out from the colours when the board is built (WCAG 2.2 relative luminance), so it stays true if a colour changes.
- Changed on 4 December after Robert’s comments: Plum, Teal, Night blue, Forest, Wine, Moss and Sand gave way to Violet, Turquoise, Blue, Green, Coral, Orange and Lilac, on this board and on every cover across the canvas.
- Night copy beside it (Q01n): covers keep their colours at night; Ink turns #3A1547 so it stands off the black page, and every cover gets a faint white hairline.

## Q01n-CoversNight · Quality check: every cover colour at night
- Bundle: NEWLOOK-1 (Colours, type, components and the cover palette)
- Canvas page: Quality check
- Night copy of Q01-Covers

## Q02-BreakStory · Break test: the story page at its limits
- Bundle: NEWLOOK-QA (Night sweep and break tests)
- Canvas page: Quality check

**What changed**
- A break test, not a new page: the story page with the longest things a writer or the numbers can give it. An 89-character Romanian title, a 29-character pen name, 1,248 chapters, 12 million readers, chapter names of 80 characters, long tags and ranks.
- What broke, and the fix drawn here. At 1,440 px the 72 px title took five lines and pushed the blurb and chapters off the first screen: long titles now step down (72 px up to 40 characters, 56 px to 70, 44 px beyond; every title on the agreed boards stays 72 px). Chapter numbers such as 1,246 ran into their titles: the number column now widens to the longest number.
- At 1,024 px the three columns squeezed the blurb to two words a line, the title to twelve lines and pushed the box advert over the labels. Under 1,200 px: the cover sits beside the title with the buttons under it, the numbers stay beside the blurb with the chapters under it, and the lower sections go two across with the writer, First readers and the advert in a row under them.
- The sentence for search engines in the footer takes the long title and pen name without running past its 66 characters a line.

## Q03-BreakHome · Break test: Home in Romanian, 1024 px
- Bundle: NEWLOOK-QA (Night sweep and break tests)
- Canvas page: Quality check
- Live in Play: the board responds to clicks on the canvas

**What changed**
- A break test, not a new page: Home at the smallest website width with the interface words in Romanian, where they run longest (Acasă, Citește, Biblioteca, Împreună, Mesaje, Înscrie-te gratuit), from the live locale files.
- The Salt Mine Choir is renamed to the 89-character Romanian title and inkwolf to a 29-character pen name, so the next chapter card, Continue reading and the shelves carry the longest names.
- What broke, and the fix drawn here. Signed out, the Romanian top bar ran 60 px past the window and split Citește from its arrow: under 1,200 px the sides go to 32 px, the menu words never split, the language button says RO (its full name stays for screen readers) and Help moves to the footer.
- The passage card shrank to one word a line and the Write tab’s words to one word a line: under 1,200 px the passage keeps 380 px beside the title and the tab bands put their picture under the words.
- Signed in, the 400 px side column left the shelves about 70 px covers: it narrows to 320 px. A pen name with no spaces ran out of the eyebrow, and a 24-letter title ran under the next cover: both now break inside the word instead.
- The faces of members writing right now were squeezed into narrow ovals and pushed together, at 1,024 px most of all (Robert’s comment): a face never shrinks now. Each stays round at 44 px with the same 12 px overlap at every width; the words beside the faces wrap instead, and in the side column the line moves under the faces.

## Q04-NarrowRules · Quality check: rules for narrow windows
- Bundle: NEWLOOK-QA (Night sweep and break tests)
- Canvas page: Quality check

**What changed**
- Footer (Robert, 4 Dec 19:39 and 19:41 UTC): the App Store and Google Play badges sit beside the name on the first line, App Store first, 40 px tall and 12 px apart, as Apple’s badge rules ask. They are stand-ins: the live site shows Apple’s and Google’s own badges in the page’s language, and only once the apps are in the stores. The language button says Language, with no country and no language name; its menu lists English, Română, Svenska, Dansk and Norsk bokmål, each in its own name.

**What it does**
- A sheet for the Builder, not a page of the site.
- Under 1,024 px is not drawn: phones and tablets use the apps.
