# website

The public website pages and the staff CMS that writes them (stories S1-E11-06, S1-E11-10,
S1-E11-12 and S1-E5-08; architecture 1.8.6). Website page text comes only from here, never from
the locale files; the buttons and labels around it are interface text in `common.json` and
`websiteAdmin.json`.

- `api/websiteContentStore.ts`: the `WebsiteContentStore` contract and its March store, the app's
  own database. The schemas are in `src/schemas/websiteContent.ts`.
- `hooks/useWebsiteContent.ts`: what a visitor sees of one kind, parsed and with the last known copy
  as a fallback. `hooks/useWebsiteEditor.ts`: one kind for the editors, the shared pages or one
  country's own wording. `hooks/useMarkets.ts`: the markets and their languages.
- Addresses (LANG-1, replacing LOCALISE-1): every page here is English at its plain address
  (`/help`) and at `/<language>/…` in another language (`/ro/help`).
  `components/LocalisedWebsiteLayout.tsx` checks the language and keeps the address and interface in
  one language; `components/OlderAddressForward.tsx` sends the older `/<country>/<language>/…`
  addresses to their new ones; `components/WebsiteLink.tsx` and `hooks/useWebsitePlace.ts` keep a
  reader's language in links;
  `hooks/useWebsiteMarkets.ts` reads which places exist. The text handling is in
  `src/lib/websitePlace.ts`, shared with the server.
- Public pages: `components/WebsiteHomePage.tsx` (with the landing's blocks in
  `components/landing/`, `QuestionList`, `QuestionsStructuredData`), `NoticeStrip.tsx`,
  `HelpCentrePage.tsx` (with `HelpNote`, `HelpGroups` and `HelpStillStuck`), `HelpPageView.tsx` and
  `CmsMarkdown.tsx`, which shows the safe Markdown subset. G5b gave them the glass look.
- Staff pages: `components/staff/WebsiteAdminPage.tsx` with the language picker at the side
  (`PagePlacePicker`, with `hooks/useInterfaceLanguages.ts`: one page per entry, edited in the
  picked language), the three editors (`HomePageEditor`,
  `NoticeEditor`, `HelpEditor`) and the parts they share (`CountedField`, `MarkdownField`,
  `PublishControls`, `VersionHistory`, `EditorFeedback`).
- `lib/`: small pure helpers, each with a test where it holds logic (`versionState.ts` sorts an
  entry's versions into draft, live, scheduled and earlier).

The staff texts are the `websiteAdmin` namespace, registered when the page opens
(`registerWebsiteAdminTranslations.ts`). The home page sketch's words (its toolbar, rows and
choices) are the `sketch` namespace (`registerSketchTranslations.ts`), so they travel with the home
page and stay out of the chapter reader's first download.
- The landing page of the new look (bundle NEWLOOK-3b; board A02): `components/landing/` holds `LandingHero` (the two-colour title, the buttons and `LandingPassagePanel`, a random paragraph from any chapter of a classic, a poem with its lines (`PassageLines`, S1-E5-20), through `hooks/useLandingPassage.ts` → `api/landingPassage.ts` → `landing_passage()`, with `LandingPassageGuess` asking "Which story is this?" from its three `choices`, HERO-1), `LandingFacts` (the faces strip through `hooks/useWritingRightNow.ts` → `api/writingRightNow.ts` → `writing_right_now()`, HERO-2; hidden while nobody writes, and the facts line no longer shows on the home page), `LandingStoryParts` (four tabs; Write holds `LandingWriteSketch`, whose word count is `lib/sketchWords.ts`, and whose Prose/Poem/Play choice and Aa text-size button work, BUGS 12 Dec 2026; its bar is `LandingSketchToolbar`, which changes with the layout (`sketchToolsByLayout`; poem and play commands in `lib/sketchLayoutCommands.ts`), with no Picture (Robert, 13 Dec 2026: pictures aren't available yet), its story field the lazy TipTap `LandingSketchEditor` (which takes the chapter editor's poem or play look, and whose title prompt follows the layout), its Link row `LandingSketchRows`, and its formatting `lib/sketchEditor.ts`, which turns the text into chapter Markdown for the kept draft, Robert 12 Dec 2026), `LandingSteps` and `LandingStay`, with `LandingCovers` for the small rows of covers. `components/HomeShelves.tsx` exports Trending and Completed on their own, so the page can place them apart. Their words are the optional `heroNote`, `factsLine`, `storyParts`, `steps` and `stay` of the home page in `src/schemas/websiteContent.ts`, edited in the staff Home page editor (`lib/homePageFields.ts`). The LOOK-2 and LOOK-3 hero, cover wall, "Why write here", safety row and four bands left with this bundle; `BandButtons` stays for the guides' join band.
- The home page's drawing of 23 Dec 2026 (story S1-E11-85): `components/landing/` also holds `LandingStyles` (the rules classes can't say), `LandingPartPicture` (what sits beside each tab's words), `LandingSketchFields` with `lib/sketchFields.ts` (the boxes of a recipe or a how-to in the small editor), `LandingMoreLink` and `LandingClosing` (the last band, the optional `closing` of the home page); `hooks/useThreadReveal.ts` draws the thread through the three steps.
- The reader comment on the landing's passage panel (bundle GAPS-13; story S1-E5-13): `api/homeComment.ts` (the card, the reader's invitations and the staff picks), `hooks/useHomeComment.ts` and `hooks/useStaffHomeComments.ts`, `components/HomeCommentCard.tsx` (shown by `LandingPassagePanel`) and `components/HomeCommentWords.tsx` (the comment's words, sanitised, never with a link). The invitation is drawn by the hub (`src/features/hub/components/HubHomeCommentInvitations.tsx`) and the staff section by the Featured page (`src/features/staff/components/featured/HomeCommentSection.tsx`).
- Seasonal looks (bundle G12a) were removed with the seasonal themes in the flat themes bundle (part 3): no Staff › Website › Seasonal looks tab, no `seasonal_look_dates` setting and no `admin_set_seasonal_look_dates()`.
- Genre and tag page backgrounds (bundle G12b): `components/staff/ListBackgroundsTab.tsx`, `ListBackgroundRows.tsx` and `ListBackgroundEditor.tsx` (Staff › Website › Genre and tag pages), `hooks/useListPageBackgrounds.ts`, `api/staff/listPageBackgrounds.ts` and `lib/listBackgrounds.ts`. The visitor side is in `src/features/discovery/` (`api/listPageBackground.ts`, `hooks/useListPageBackground.ts`, read by `StoryListHeader`).
- The line under a genre or tag title (BOOKS-A06, BOOKS-A09): `components/staff/ListLinesSection.tsx` and `ListLineForm.tsx` ("Lines under the title" on the same tab), `hooks/useListPageLines.ts` and `api/staff/listPageLines.ts`. The visitor side is `src/features/discovery/api/listPageLine.ts` and `hooks/useListPageLine.ts`, read by `StoryListHeader`.
- Page titles and descriptions (SEO-META-1): `components/staff/PageSearchWordsSection.tsx`, `PageSearchWordsRow.tsx`, `PageSearchWordsForm.tsx` and `AddPageAddress.tsx` (top of Staff › Website › Search and sharing), `hooks/usePageSearchWords.ts`, `api/staff/pageSearchWords.ts` and `lib/pageSearchCatalogue.ts`. The pages read the words in `server/page-search-override.ts` (first HTML) and `src/lib/usePageSearchOverride.ts` (the app's `<title>`). Fields open with the page's automatic words (SEO-META-1b): `PageSearchWordsLanguage.tsx`, `hooks/useAutomaticPageSearchWords.ts`, `api/staff/automaticPageSearchWords.ts`.
