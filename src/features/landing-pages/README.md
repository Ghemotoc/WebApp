# Landing pages

Pages at `/c/<name>` for contests, campaigns and information, built by staff from fixed blocks in
Romanian and English (story S1-E11-14), and in any other language of the site (S1-E18-21). Built in bundle CONTESTS-13a1; pictures and featured stories
in 13a2a; Remind me in 13a2b; the link preview (`server/landing-preview.ts`) and CMS links to /c/ in 13a2c, contests themselves in 13b.

- `api/landingPages.ts`: the one way the app reads and writes landing pages: `landing_page()` for
  visitors, the tables and `admin_*_landing_page*` functions for staff.
- `hooks/usePublicLandingPage.ts` (visitors) and `hooks/useLandingPageEditor.ts` (the staff list
  and one page's editor).
- `components/LandingPageScreen.tsx` (the route), `LandingPageView.tsx` and `LandingBlockView.tsx`
  (the page, also used by the editor's preview).
- `src/lib/restingPages.ts`: the pages that are off the site for now, such as `/c/apps` until the apps
  can be downloaded (S1-E20-19). Their address leads to the home page.
- `components/staff/`: the Landing pages tab of Staff › Website and its editor.
- `hooks/useLandingPictures.ts`, `components/LandingPicture.tsx`, `components/FeaturedStoriesBlock.tsx`
  and `components/staff/BlockPictureField.tsx`, `FeaturedFields.tsx`: pictures and featured stories
  (part 13a2a).
- `hooks/useLandingReminder.ts` and `components/RemindMeBlock.tsx`: Remind me (part 13a2b).
- `components/ContestResultsBlock.tsx`: a contest's published winners and finalists by pen name
  (contests part 13b2b).
- `components/staff/LandingPagesAdminPage.tsx` (Staff › Page builder, the `landing_pages` area),
  `components/BuilderBlocks.tsx`, `components/staff/EntryItemsFields.tsx`, `lib/entries.ts` and
  `lib/builderKinds.ts`: the easier page builder and its five blocks (story S1-E11-34, CMS-2b).
- `lib/layouts.ts`, `components/staff/NewLandingPageForm.tsx` and `CopyPageForm.tsx`: ready-made
  layouts with starter words from the locale files, Copy block and Copy page (story S1-E11-35, CMS-2c).
- `components/LandingHero.tsx`, `components/LandingJoinButton.tsx`,
  `hooks/useLandingWordsThisMonth.ts`, `hooks/useLandingWritersThisMonth.ts` and `lib/anchors.ts`:
  the hero of board A10 (the website new look since NEWLOOK-3d), with its kicker, raspberry second
  line, Join button (a visitor's opens Sign up with the hero's link remembered,
  `features/auth/lib/pathAfterSignUp.ts`; the same button sits under the steps), a quiet "How it
  works", the staff's optional note, and the live count in a yellow box from
  `landing_words_this_month()` with the writers from `landing_writers_this_month()` (BOOKS-A10,
  user story 1.10).
- `components/LandingQuestions.tsx`: "Before you start" of board A10, questions that open and
  close with the contact line under the heading (NEWLOOK-3d).
- `components/PlanCardsBlock.tsx`, `components/PlanTableBlock.tsx` and `lib/planBlocks.ts`: the
  Plans page's Plan cards and Plan table (bundle PLANS-1, board A10b), read from plain lines in
  ordinary text fields; under 768 px the table's values stand under their plan's name and nothing
  scrolls sideways. The page itself, `/c/plans`, has two versions from `…101638_s1_e20_14_plans_page.sql`:
  one with the early member offer and one from 1 February 2027 without it (S1-E20-14).
- `components/WordsCardHero.tsx`: a hero of words only, the "White card with a few words" look:
  title, line and button on a tint, and an optional white card with a few words beside them (S1-E20-14).
- `components/showcase/` (`LandingShowcase` and its four drawings), `lib/showcaseLines.ts`,
  `components/TryEditorBlock.tsx`, `components/FirstChapterBlock.tsx` and
  `components/staff/HeroShowcaseFields.tsx`: the menus' landing pages Write, Read, Together and
  Classes (bundle LANDING-CTA, boards A10d to A10g): a hero that shows the product, its direct
  button, Try the editor, Read a first chapter now and a quote with its note.
- `lib/classicsCount.ts`, `hooks/useLandingClassicsCount.ts` and `lib/heroTitle.ts`: the real
  classics count for `{{classicsCount}}` and the hero's raspberry line on its own line when the
  title is a finished sentence (bundle LANDING-FIX-1a).
- `lib/heroLook.ts`, `components/HeroLooks.tsx`, `components/HeroText.tsx`,
  `components/FirstChapterPaper.tsx`, `components/SignatureBlocks.tsx` (with
  `ThreeWaysBlock.tsx`, `NoticeboardBlock.tsx` and `TermBlocks.tsx`) and `lib/signatureLines.ts`:
  each landing page's own hero and signature section (bundle LANDING-FIX-1b, boards A10dp to
  A10gp).
- `components/tools/`, `lib/typedPlay.ts`, `lib/pictureCardLines.ts`, `lib/tints.ts` and
  `hooks/useTriedValue.ts`: the product pages (S1-E11-92, Plays first): a hero with a try box, the
  rename box, picture cards and the closing band, in a lazy chunk of their own.
- `components/tools/MoreLinksBlock.tsx` and `lib/moreLinkLines.ts`: "More to try", links to other
  pages above a page's last band (S1-E11-100).
- `components/tools/TryEditorTool.tsx`, `AtlasMapBlock.tsx`, `AtlasMapSample.tsx`,
  `PictureCardNote.tsx`, `lib/atlasSample.ts` and `lib/atlasSampleCast.ts`: the Write page's
  editor hero, the Story Atlas's real map with a sample story and the cards' notes (S1-E11-93).
- `components/tools/TryRecipeBlock.tsx`, `CookViewBlock.tsx`, `GuideCardBlock.tsx`, `SplitBand.tsx`
  and `lib/recipeSample.ts`: the Cookbooks page, with the recipe reader's own parts in two lazy
  chunks (S1-E11-99).
- `components/tools/TryAtlasBlock.tsx`, `PlanShareBlock.tsx`, `PictureCardPlanNotes.tsx`, `plan/` and
  `lib/planSample.ts`: the Story Atlas page, with the planner's own map, faces and chapter cards in
  one lazy chunk (S1-E11-97).
- `components/tools/TryReaderBlock.tsx`, `TryReaderSample.tsx`, `ClassicsLanguagesBlock.tsx`,
  `PictureCardReadNotes.tsx` and `lib/readingSample.ts`: the Read page, with the reader's own paper,
  typeface and size controls in a lazy chunk (S1-E11-94).
- `components/tools/TryCommentsBlock.tsx`, `TwoListsBlock.tsx` and `lib/talkLines.ts`: the Together
  page, a story's lines with their comments and two lists side by side (S1-E11-95), a class, class
  points and a certificate to change (S1-E11-96), and a space to name and color (S1-E11-98).
- `components/SideCardHero.tsx`, `components/showcase/WhoCanReadCard.tsx`,
  `components/tools/IconCardsBlock.tsx`, `components/PhoneFold.tsx`, `src/components/ui/useIsPhoneWidth.ts` and
  `lib/iconCardLines.ts`: the page on where to post, with a card beside the title and cards with an
  icon that fold into rows on a phone (S1-E20-22). The card's three choices work, and the line
  below says who can read the story then (S1-E20-26).
- `lib/blockLanguages.ts`, `lib/editedLanguages.ts` and `components/staff/EditedLanguagePicker.tsx`:
  a block's words in any language, and the language staff see beside English with the count of its
  missing texts (S1-E18-21).
- `lib/blocks.ts`: adding, moving and changing blocks without a server; `lib/problemLabels.ts`:
  names the fields the server says to fix.

The block kinds and their limits are in `src/schemas/landingPages.ts`, mirrored by
`landing_block_field_rules()` in the database. The interface text is the `landingPages`
namespace, registered by `registerLandingPageTranslations.ts`; the page's own words come from the
CMS, never from the locale files.

The About us page (ABOUT-3) has its own block kinds, drawn by `components/about/`; their
line formats are read by `lib/aboutLines.ts` and checked again by `landing_about_problems()`.
Its journey moves with `hooks/useJourneyGlide.ts` and `hooks/useJourneyStops.ts`, and
`lib/arrangeCoverWall.ts` keeps covers of one colour apart in the hero (ABOUT-5).
- `components/about/AboutNumbers.tsx` (with `AboutCountries.tsx` and `CountingNumber.tsx`),
  `hooks/useAboutNumbers.ts` and `api/aboutNumbers.ts`: the live numbers, the last section of
  `/c/about` (S1-E5-15). It isn't a staff block: `LandingPageScreen` adds it, and the totals come
  from `about_page_numbers()`, which a job counts every 10 minutes. `lib/aboutNumberCards.ts` leaves out
  the card of a 0 and closes the row; one or two cards show too, and with none there is no section.
