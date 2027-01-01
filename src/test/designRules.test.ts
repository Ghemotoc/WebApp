/**
 * The design-rules guard (bundle CALM-7a; Robert, 21 Nov 2026: "make the rules the defaults, so a
 * page can't drift from them").
 *
 * It reads every TypeScript and TSX file under src/ and the stylesheets in src/styles/, and fails the build when a page breaks one
 * of the simplified design's rules (handover doc linked in design/README.md; canvas v47):
 *   1. GlassTag is gone: a rank or a reading level is a `Badge` (src/components/ui/Badge.tsx).
 *   2. A page never paints its own colour with a raw value in a class (`bg-[#…]`, `text-[rgb(…)]`):
 *      colours come only from src/styles/tokens.css (CLAUDE.md, Designs). The certificates
 *      (printed on paper), the provider's own sign-in buttons and the staff logo preview are left out.
 *   3. Every date and time a member types uses `DateTimeField` (CALM-1c). A time of day on its own
 *      (quiet hours, a reading reminder) may keep a plain time or date input; the class fields that
 *      move in CALM-7d, and the staff forms the staff sweep (S1-E11-55) moves, are listed until they do.
 *   4. Fact pills become a meta line (CALM-2). InfoPill is not taken away in one go: the files that
 *      still use it are listed, no other file may start using it, and a file that stops using it
 *      must leave the list, so the list only shrinks (CALM-9 sweeps the rest).
 *   5. No 3D bevel or shine on member screens (canvas v47 is flat): the top edge light and the dark
 *      sheen are transparent in every member theme, and no CSS draws an inset bottom bevel. The
 *      staff area at night keeps its own pure black and grey token set.
 *   6. Corners (the new look, NEWLOOK-1a, Rules › Components; it replaces the design books'
 *      three corners): 16 px boxes (rounded-card), 12 px buttons, fields, chips, drop-downs and
 *      tiles (rounded-field, rounded-nav), 20 px dialogs (rounded-dialog) and 6 px covers
 *      (rounded-cover); fully round only for faces, dots and switches. A class never names its own
 *      corner (rounded-[20px], rounded-2xl), and the shared buttons, chips, tabs, drop-downs and
 *      search fields in src/components/ui are never pills.
 * Rules 7 to 9 began as the design books (Robert, approved 23 Nov 2026, 13:25 UTC) and take the new
 * look's values since NEWLOOK-1a (Robert, 4 Dec 2026), applied to member and staff screens alike
 * (staff look matches the member site, S1-E11-40):
 *   7. No hand-typed text size (text-[15px], text-sm): a member screen uses the type styles in
 *      src/styles/index.css (type-figure to type-reading).
 *   8. Two weights for Inter and Literata (400 and 600), and Funnel Display 700 only in the
 *      wordmark: no font-medium, font-extrabold, font-black, font-light or font-thin, and the
 *      wordmark font only in the wordmark utility.
 *   9. Space comes from the scale 4, 8, 12, 16, 20, 24, 32, 40, 48, 56, 64, 72, 80 and 96 px: no
 *      padding, margin or gap in between (p-2.5, gap-7) and none typed by hand (mt-[18px]).
 *  10. Text colours are ink, ink-muted, ink-heading, link and the state colours: a member screen
 *      writes text-ink-muted and text-ink-heading (not text-body, text-meta or text-heading), and
 *      no component types a hex colour (a QR code's black on white is the one exception).
 *  11. Form and dialog buttons sit on the left, the main one first (design books item 8): a member
 *      file never pushes a row of buttons to the right edge with justify-end; it uses ButtonRow
 *      (src/components/ui/ButtonRow.tsx). Staff screens follow it too (S1-E11-40).
 *  12. A member form's button never greys out until something is typed (design books item 9):
 *      pressed with a field empty, it says what is missing beside the field
 *      (src/lib/forms/useMissingField.ts). Disabled only while sending or saving. Staff screens
 *      keep their behaviour until Robert decides (staff redesign, open question 3; S1-E11-40).
 *  13. Where a line ends is said once, in the base styles (S1-E20-20a): no component picks
 *      its own line rule in a class, and no stylesheet uses the short form of the property.
 *  14. A member page starts with the shared PageHeader (src/components/ui/PageHeader.tsx;
 *      S1-E20-01): no page writes an h1 of its own. The pages that still do are listed, and the
 *      list only shrinks. Staff pages have their own heads.
 *  15. No small capital label above a heading (Robert, 14 Dec 2026, EYEBROWS-1; S1-E20-21): a
 *      member screen gives the label style only to a real heading, a legend or a form label, the
 *      one name its block has. A plain paragraph or span in that style is refused; the places
 *      that still have one are listed, and the list only shrinks.
 *  16. A button never takes the gray text style of dates and captions (type-meta), because gray words
 *      make it look switched off (S1-E18-57; Sasha, DESIGN, 1 Jan 2027): a small button writes
 *      type-label-small, which leaves the colour to the button.
 * Who runs it: Vitest (`npm test`), in CI on every pull request. Its sister guard is
 * src/test/noDoodles.test.ts.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** Every TypeScript and TSX file under src/, as text, loaded by Vite. */
const sourceFiles = import.meta.glob<string>('/src/**/*.{ts,tsx}', {
  eager: true,
  query: '?raw',
  import: 'default',
});

/** The stylesheets, read from disk: Vitest hands CSS files over empty, even with ?raw. */
const stylesFolder = join(process.cwd(), 'src/styles');
const styleSheets: [string, string][] = readdirSync(stylesFolder)
  .filter((name) => name.endsWith('.css'))
  .map((name) => [`/src/styles/${name}`, readFileSync(join(stylesFolder, name), 'utf8')]);

/** The text with its comments taken out, so a comment that names a rule never trips it. */
function withoutComments(text: string): string {
  return text.replace(/\/\*[\s\S]*?\*\/|\/\/.*$/gm, '');
}

/** True for a test file, which may name the patterns on purpose. */
function isTestFile(path: string): boolean {
  return path.includes('/test/') || /\.test\.tsx?$/.test(path);
}

/**
 * True for a staff screen. Since S1-E11-40 staff follow every rule here except the one on greyed-out
 * buttons, which waits for Robert's answer (staff redesign, open question 3).
 */
function isStaffFile(path: string): boolean {
  return path.includes('/staff/') || path.includes('/features/staff/');
}

/** The TS and TSX files a rule reads, without tests and without comments. */
function codeFiles(): [string, string][] {
  return Object.entries(sourceFiles)
    .filter(([path]) => !isTestFile(path))
    .map(([path, text]) => [path, withoutComments(text)]);
}

/** A colour written straight into a utility class, such as bg-[#fff] or text-[rgb(0 0 0)]. */
const rawColourClass =
  /\b(bg|text|border|ring|fill|stroke|from|to|via|outline|shadow|decoration)-\[(#|rgb|rgba|hsl|color-mix)/;

/** Files allowed to paint their own colours, with why. */
const ownColourExceptions = [
  '/src/features/certificates/', // printed on paper: the certificate keeps its own colours
  '/src/features/auth/components/SocialButtons.tsx', // the provider's own button (DoD, brand kits)
  // The staff sign-in page's Google button (board S13): Google's own light button, unchanged.
  '/src/features/staff/components/signIn/StaffGoogleButton.tsx',
  // Staff › Branding: a sample of the logo on the member day and night pages, whatever the staff theme.
  '/src/features/branding/components/staff/BrandSlotPreview.tsx',
];

/** A plain browser date, time or date-and-time input. */
const plainDateInput = /type(=|: ?)["'](date|datetime-local|time)["']/;

/** Files that may keep a plain date or time input, with why. */
const plainDateInputExceptions = [
  '/src/components/ui/DateTimeField.tsx', // the one field everyone else uses
  '/src/features/reading/components/NightHours.tsx', // a time of day on its own
  // Staff forms the staff sweep moves to DateTimeField (S1-E11-49, S1-E11-55); the list only shrinks.
  '/src/features/contests/components/staff/ContestFieldGroups.tsx',
  '/src/features/data-requests/components/staff/NewDataRequestForm.tsx',
  '/src/features/guides/components/staff/GuideActions.tsx',
  '/src/features/guides/components/staff/GuideBasicsFields.tsx',
  '/src/features/hub/components/staff/CallForm.tsx',
  '/src/features/hub/components/staff/PromptDayFields.tsx',
  '/src/features/hub/components/staff/SessionForm.tsx',
  '/src/features/hub/components/staff/SpotlightForm.tsx',
  '/src/features/landing-pages/components/staff/BlockSharedFields.tsx',
  '/src/features/landing-pages/components/staff/LandingPublishBar.tsx',
  '/src/features/sponsors/components/staff/CampaignFieldGroups.tsx',
  '/src/features/sponsors/components/staff/placements/BookSlotForm.tsx',
  '/src/features/sponsors/components/staff/placements/HouseAdForm.tsx',
  '/src/features/staff/components/AuditLogFilters.tsx',
  '/src/features/staff/components/metrics/ComplianceEntryForm.tsx',
  '/src/features/staff/components/metrics/LaunchTaskCard.tsx',
  '/src/features/website/components/staff/NoticeForm.tsx',
  '/src/features/website/components/staff/PublishControls.tsx',
  '/src/features/reading-habit/components/ReadingDaysForm.tsx', // a time of day on its own
  '/src/features/messages/components/MessageEmailSettings.tsx', // a time of day on its own
  '/src/features/moderation/components/AddShiftForm.tsx', // staff: the on-call rota
  '/src/features/interface-text/components/LocaleTextPanel.tsx', // staff: interface text
];

/** An import from the InfoPill module. */
const infoPillImport = /from ['"]@\/components\/ui\/InfoPill['"]/;

/**
 * The files that still import InfoPill (22 Nov 2026). The list only shrinks: CALM-9 turns each
 * one's fact pills into a meta line and takes it out.
 */
const infoPillUsers = new Set([
  '/src/features/atlas/components/CrossLinkChips.tsx',
  '/src/features/atlas/components/PlanGuardPill.tsx',
  '/src/features/atlas/components/PublicWorld.tsx',
  '/src/features/atlas/components/WritingStatusPill.tsx',
  '/src/features/class-points/components/staff/StaffFlagCard.tsx',
  '/src/features/contests/components/staff/ContestEntriesSection.tsx',
  '/src/features/data-requests/components/staff/DataRequestUrgencyPill.tsx',
  '/src/features/data-requests/lib/dataRequestDates.ts',
  '/src/features/design-system/components/PillSection.tsx',
  '/src/features/discovery/api/listPageBackground.ts',
  '/src/features/discovery/components/ListedStoryCard.tsx',
  '/src/features/discovery/hooks/useListPageBackground.ts',
  '/src/features/discovery/lib/categoryAccents.ts',
  '/src/features/errors/components/ErrorPage.tsx',
  '/src/features/forums/components/staff/ForumAdminRow.tsx',
  '/src/features/hub/components/staff/CallItem.tsx',
  '/src/features/hub/components/staff/SessionItem.tsx',
  '/src/features/hub/components/staff/SpotlightItem.tsx',
  '/src/features/landing-pages/components/staff/BlockListRow.tsx',
  '/src/features/moderation/components/AccountSanctions.tsx',
  '/src/features/moderation/components/AppealCard.tsx',
  '/src/features/moderation/components/AppealOwnerReview.tsx',
  '/src/features/moderation/components/CaseAccountLinks.tsx',
  '/src/features/moderation/components/CaseSignals.tsx',
  '/src/features/moderation/components/TierPill.tsx',
  '/src/features/moderator-mail/components/StaffMailInboxPage.tsx',
  '/src/features/reading/components/TeaserStoryCard.tsx',
  '/src/features/safety/components/SafetyChecksPanel.tsx',
  '/src/features/sponsors/components/staff/BlockedCategoriesSection.tsx',
  '/src/features/sponsors/components/staff/CampaignList.tsx',
  '/src/features/sponsors/components/staff/placements/PlacementGrid.tsx',
  '/src/features/staff/components/StaffFooter.tsx',
  '/src/features/staff/components/classics/ClassicCard.tsx',
  '/src/features/staff/components/classics/ClassicEditionsTable.tsx',
  '/src/features/staff/components/classics/ClassicSuggestionsPanel.tsx',
  '/src/features/staff/components/classics/FreeMarketsList.tsx',
  '/src/features/staff/components/featured/HomeCommentSection.tsx',
  '/src/features/staff/components/invites/InviteStatusPill.tsx',
  '/src/features/staff/components/metrics/AnalyticsCards.tsx',
  '/src/features/staff/components/metrics/LaunchTaskCard.tsx',
  '/src/features/staff/components/metrics/MarchNumbersPage.tsx',
  '/src/features/staff/components/stories/StaffStoriesPage.tsx',
  '/src/features/staff/components/stories/StaffStoryChapters.tsx',
  '/src/features/staff/components/stories/StaffStoryCover.tsx',
  '/src/features/staff/components/stories/StaffStoryPage.tsx',
  '/src/features/staff/components/stories/StaffStoryResults.tsx',
  '/src/features/staff/hooks/useStaffStoryWords.ts',
  '/src/features/support/components/FirstReplyPill.tsx',
  '/src/features/support/components/StaffSupportInboxPage.tsx',
  '/src/features/support/lib/ticketStatusPill.ts',
  '/src/features/teacher-badge/components/TeacherBadgePill.tsx',
  '/src/features/website/api/staff/listPageBackgrounds.ts',
  '/src/features/website/components/staff/ListBackgroundEditor.tsx',
  '/src/features/website/components/staff/SearchSharingTab.tsx',
  '/src/features/website/hooks/useListPageBackgrounds.ts',
  '/src/features/website/lib/listBackgrounds.ts',
  '/src/features/writing/components/ChapterEmbedNodeView.tsx',
  '/src/features/writing/components/ChapterPictureCard.tsx',
]);

/**
 * A small label that is no heading: a paragraph, span or block in the label style, the shared
 * Eyebrow component, or a component handed its words as `eyebrow`.
 */
const smallLabel =
  /<(p|span|div|strong|em)\s[^>]*["'`\s](eyebrow|eyebrow-type)(?=[\s"'`])|<p\s[^>]*\btype-kicker\b|<Eyebrow[\s>]|\seyebrow=/;

/** Files whose label in this style names nothing under it, with why. These stay. */
const smallLabelExceptions = new Set([
  '/src/components/ui/Eyebrow.tsx', // the style itself, for the design page
  '/src/features/design-system/DesignPage.tsx', // shows the style
  '/src/features/design-system/components/TypeSection.tsx', // shows the style
  '/src/features/certificates/components/CertificateLookPreview.tsx', // printed on paper
  '/src/features/atlas/components/BackCoverPreview.tsx', // words on a drawn back cover
  '/src/features/data-export/components/DownloadMyStoriesBlock.tsx', // the drop-down's own label
  '/src/features/moderation/components/TierSummary.tsx', // staff: the name of a number
]);

/**
 * The member screens that still put a small label above a heading (1 Jan 2027, S1-E20-21). The
 * list only shrinks.
 */
const smallLabelUsers = new Set([
  '/src/features/discovery/components/FeaturedSlide.tsx', // goes with the Read page (S1-E20-10)
  '/src/features/hub/components/HomeHubCard.tsx', // goes with Home (S1-E20-11)
  '/src/features/hub/components/HomeNewChapter.tsx', // goes with Home (S1-E20-11)
  '/src/features/hub/components/HomeWritingCard.tsx', // goes with Home (S1-E20-11)
  // Lines that staff write in the CMS; they show only when somebody fills them in.
  '/src/features/landing-pages/components/FirstChapterBlock.tsx',
  '/src/features/landing-pages/components/HeroText.tsx',
  '/src/features/landing-pages/components/TryEditorBlock.tsx',
  '/src/features/website/components/landing/LandingHero.tsx',
  '/src/features/landing-pages/components/LandingHero.tsx', // "Live count" on a landing page
]);

/** An h1 drawn by hand: the tag itself, or a heading part told to be one. */
const handWrittenTitle = /<h1[\s>]|as="h1"/;

/** Files whose title is not a page header's, with why. These stay. */
const ownTitleExceptions = new Set([
  '/src/components/ui/PageHeader.tsx', // the shared header itself
  '/src/features/landing-pages/components/HeroText.tsx', // the hero of a landing page
  '/src/features/website/components/landing/LandingHero.tsx', // the home page's hero
  '/src/components/ui/JoinBandTitle.tsx', // the joining pages, which have no site header (boards H01d, G01)
  '/src/components/ui/JoinHeroWithBubbles.tsx', // the same, with the speech bubbles
  '/src/features/reading/components/StoryHero.tsx', // a story's own title beside its cover
  '/src/features/reading/components/ChapterReaderHeader.tsx', // a chapter's own title, in the reader's font
  '/src/features/certificates/components/CertificatePage.tsx', // printed on paper
  '/src/features/reading/recipe/BookPrintSheet.tsx', // printed on paper
  '/src/features/reading/recipe/HowToSheet.tsx', // printed on paper
  '/src/features/reading/recipe/RecipeSheet.tsx', // printed on paper
]);

/**
 * The pages that still write an h1 of their own (1 Jan 2027, S1-E20-01). Read, the story lists,
 * Together, Classics, Help, the Guides home and Stories from prompts use PageHeader; the others
 * move area by area, and the list only shrinks.
 */
const handWrittenTitlePages = new Set([
  '/src/components/ui/MessagePage.tsx',
  '/src/components/ui/NoticeCard.tsx',
  '/src/features/account/components/SettingsPage.tsx',
  '/src/features/account/components/SettingsSideMenu.tsx',
  '/src/features/atlas/components/AtlasHomePage.tsx',
  '/src/features/atlas/components/AtlasPageHeading.tsx',
  '/src/features/atlas/components/PublicPlanHero.tsx',
  '/src/features/atlas/components/PublicSeriesHero.tsx',
  '/src/features/atlas/components/SeriesAtlasPage.tsx',
  '/src/features/atlas/components/SeriesJoinPage.tsx',
  '/src/features/auth/components/SignInPage.tsx',
  '/src/features/authors/components/AuthorHero.tsx',
  '/src/features/canva/components/CanvaTripPage.tsx',
  '/src/features/certificates/components/ClassCertificatesPage.tsx',
  '/src/features/certificates/components/MyCertificatesPage.tsx',
  '/src/features/certificates/components/VerifyCertificatePage.tsx',
  '/src/features/class-competitions/components/CompetitionForm.tsx',
  '/src/features/class-competitions/components/CompetitionFormPage.tsx',
  '/src/features/class-competitions/components/CompetitionResultsPage.tsx',
  '/src/features/class-competitions/components/CriteriaTemplatesPage.tsx',
  '/src/features/class-points/components/ClassPointsPage.tsx',
  '/src/features/design-system/DesignPage.tsx',
  '/src/features/errors/components/ErrorPage.tsx',
  '/src/features/first-readers/components/ClosedReading.tsx',
  '/src/features/first-readers/components/FirstReadersPage.tsx',
  '/src/features/first-readers/components/FirstReadingPage.tsx',
  '/src/features/first-readers/components/SharedChapterReading.tsx',
  '/src/features/forums/components/ForumPage.tsx',
  '/src/features/forums/components/ForumSearchPage.tsx',
  '/src/features/forums/components/NewThreadPage.tsx',
  '/src/features/forums/components/ThreadHeader.tsx',
  '/src/features/forums/components/ThreadPage.tsx',
  '/src/features/guides/components/GuideAreaPage.tsx',
  '/src/features/guides/components/GuideAuthorPage.tsx',
  '/src/features/guides/components/GuideMissing.tsx',
  '/src/features/guides/components/GuidePage.tsx',
  '/src/features/hub/components/ContestsPage.tsx',
  '/src/features/hub/components/HomeGreeting.tsx',
  '/src/features/hub/components/LearningPathPage.tsx',
  '/src/features/hub/components/ResourcesPage.tsx',
  '/src/features/hub/components/WritersHubPage.tsx',
  '/src/features/inbox/components/InboxListColumn.tsx',
  '/src/features/inbox/components/InboxPage.tsx',
  '/src/features/inbox/components/InboxPanel.tsx',
  '/src/features/legal/components/LegalCentrePage.tsx',
  '/src/features/legal/components/LegalDocumentView.tsx',
  '/src/features/library/components/LibraryHeader.tsx',
  '/src/features/library/components/ReadingListPage.tsx',
  '/src/features/maintenance/components/MaintenancePage.tsx',
  '/src/features/moderation/components/AppealsPage.tsx',
  '/src/features/moderation/components/ModerationQueuePage.tsx',
  '/src/features/moderation/components/OnCallRotaPage.tsx',
  '/src/features/moderation/components/PicturesToCheckPage.tsx',
  '/src/features/moderator-mail/components/StaffMailInboxPage.tsx',
  '/src/features/moderator-mail/components/StaffMailThreadPage.tsx',
  '/src/features/onboarding/components/OnboardingPage.tsx',
  '/src/features/people/components/ProfileBand.tsx',
  '/src/features/people/components/ProfileUnavailable.tsx',
  '/src/features/reading/components/AdultQuestionNotice.tsx',
  '/src/features/reading/components/AppOnlyNotice.tsx',
  '/src/features/reading/components/ChapterMissing.tsx',
  '/src/features/reading/components/MissingTranslationNotice.tsx',
  '/src/features/reading/components/NoPreviewNotice.tsx',
  '/src/features/reading/components/StoryPage.tsx',
  '/src/features/reading/components/TeaserStoryCard.tsx',
  '/src/features/safety/components/SafetyContactsAdminPage.tsx',
  '/src/features/search/components/SearchGroupPage.tsx',
  '/src/features/search/components/SearchPage.tsx',
  '/src/features/settings/components/SettingsPage.tsx',
  '/src/features/spaces/components/ClassInviteTitle.tsx',
  '/src/features/spaces/components/ClassSpaceHeader.tsx',
  '/src/features/spaces/components/ClassStoriesPage.tsx',
  '/src/features/spaces/components/JoinClassPage.tsx',
  '/src/features/spaces/components/NewClassSpaceForm.tsx',
  '/src/features/spaces/components/NewSpaceSide.tsx',
  '/src/features/spaces/components/SpaceFormCard.tsx',
  '/src/features/spaces/components/SpaceHeaderCard.tsx',
  '/src/features/spaces/components/SpaceNewThreadPage.tsx',
  '/src/features/spaces/components/SpaceNotFound.tsx',
  '/src/features/spaces/components/SpaceToolsLayout.tsx',
  '/src/features/spaces/components/SpacesPage.tsx',
  '/src/features/statements/components/MyReportsPage.tsx',
  '/src/features/story-languages/components/StoryLanguagesPage.tsx',
  '/src/features/story-languages/components/TranslateChaptersPage.tsx',
  '/src/features/story-languages/components/TranslationEditorHeader.tsx',
  '/src/features/story-stats/components/StoryStatsPage.tsx',
  '/src/features/support/components/CannedRepliesPage.tsx',
  '/src/features/support/components/StaffSupportInboxPage.tsx',
  '/src/features/support/components/StaffSupportTicketPage.tsx',
  '/src/features/trial/components/ComputerOnlyPage.tsx',
  '/src/features/waitlist/components/WaitlistHoldingPage.tsx',
  '/src/features/website/components/HelpPageView.tsx',
  '/src/features/website/components/WebsiteHomePage.tsx',
  '/src/features/writing/components/ChapterCommentsPage.tsx',
  '/src/features/writing/components/ChapterEditorPage.tsx',
  '/src/features/writing/components/ManageChaptersPage.tsx',
  '/src/features/writing/components/NewStoryPage.tsx',
  '/src/features/writing/components/StorySettingsPage.tsx',
  '/src/features/writing/components/StorySettingsSide.tsx',
  '/src/features/writing/components/WriteEmptyState.tsx',
  '/src/features/writing/components/WritingHeader.tsx',
  // Built in the same days as PageHeader (S1-E3-28, S1-E21-10, S1-E3-31, S1-E11-129); they move next.
  '/src/features/atlas/components/NewCharacterPage.tsx',
  '/src/features/manuscript-import/components/ImportManuscriptPage.tsx',
  '/src/features/names/components/NamesListPage.tsx',
  '/src/features/names/components/NamesPage.tsx',
  '/src/features/prompts/components/OnePromptPage.tsx',
  '/src/features/prompts/components/PromptLibraryPage.tsx',
  '/src/features/prompts/components/PromptListPage.tsx',
]);

/**
 * The member files whose code matches a pattern (staff screens, the certificates and the
 * provider's own sign-in buttons keep their own look).
 *
 * @param pattern - what a member file may not contain
 * @returns the paths of the files that contain it
 */
function memberOffenders(pattern: RegExp): string[] {
  return codeFiles()
    .filter(([path]) => !isListed(path, ownColourExceptions))
    .filter(([, text]) => pattern.test(text))
    .map(([path]) => path);
}

/** Starts with any of the given path prefixes. */
function isListed(path: string, prefixes: string[]): boolean {
  return prefixes.some((prefix) => path.startsWith(prefix));
}

/**
 * The selector of the block each line of a CSS file sits in, so a rule can tell a staff block
 * from a member one.
 *
 * @param css - the file's text
 * @returns one entry per line: the line and the selector above it
 */
function linesWithSelector(css: string): { line: string; selector: string }[] {
  let selector = '';
  return css.split('\n').map((line) => {
    // Step 1: a line that opens a block (`[data-theme='night'] {`) names the block that follows.
    if (/^\s*[^\s/*].*\{\s*$/.test(line)) selector = line.trim();
    return { line, selector };
  });
}

describe('the design rules are the defaults', () => {
  it('finds the source files', () => {
    expect(Object.keys(sourceFiles).length).toBeGreaterThan(500);
  });

  it('no file uses GlassTag: a rank or a reading level is a Badge', () => {
    const offenders = codeFiles()
      .filter(([, text]) => /\bGlassTag\b/.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('no member screen paints its own colour with a raw value in a class', () => {
    const offenders = codeFiles()
      .filter(([path]) => !isListed(path, ownColourExceptions))
      .filter(([, text]) => rawColourClass.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('every date and time a member types goes through DateTimeField', () => {
    const offenders = codeFiles()
      .filter(([path]) => !isListed(path, plainDateInputExceptions))
      .filter(([, text]) => plainDateInput.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('no new file starts using InfoPill: fact pills become a meta line', () => {
    const newUsers = codeFiles()
      .filter(([path]) => !path.endsWith('/InfoPill.tsx'))
      .filter(([path, text]) => infoPillImport.test(text) && !infoPillUsers.has(path))
      .map(([path]) => path);
    expect(newUsers).toEqual([]);
  });

  it('a file that stops using InfoPill leaves the list, so the list only shrinks', () => {
    const stale = [...infoPillUsers].filter((path) => {
      const text = sourceFiles[path];
      return text === undefined || !infoPillImport.test(withoutComments(text));
    });
    expect(stale).toEqual([]);
  });

  it('no page writes a title of its own: PageHeader draws it', () => {
    const newPages = codeFiles()
      .filter(([path]) => path.endsWith('.tsx') && !isStaffFile(path))
      .filter(([path, text]) => handWrittenTitle.test(text) && !ownTitleExceptions.has(path))
      .map(([path]) => path)
      .filter((path) => !handWrittenTitlePages.has(path));
    expect(newPages).toEqual([]);
  });

  it('a page that moves to PageHeader leaves the list, so the list only shrinks', () => {
    const stale = [...handWrittenTitlePages, ...ownTitleExceptions].filter((path) => {
      const text = sourceFiles[path];
      return text === undefined || !handWrittenTitle.test(withoutComments(text));
    });
    expect(stale).toEqual([]);
  });

  it('a member screen puts no small label above a heading', () => {
    const users = codeFiles()
      .filter(([path]) => path.endsWith('.tsx') && !isStaffFile(path))
      .filter(([path]) => !smallLabelExceptions.has(path))
      .filter(([, text]) => smallLabel.test(text))
      .map(([path]) => path);
    expect(users.filter((path) => !smallLabelUsers.has(path))).toEqual([]);
    // The list only shrinks: a file that lost its label leaves it.
    expect([...smallLabelUsers].filter((path) => !users.includes(path))).toEqual([]);
  });

  it('where a line ends is said once, in the base styles', () => {
    const offenders = codeFiles()
      .filter(([, text]) => /\btext-(balance|pretty|wrap)\b/.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
    // The short text-wrap also switches line breaking on again inside a one-line text.
    const shortForm = styleSheets
      .filter(([, text]) => /^\s*text-wrap:/m.test(text))
      .map(([path]) => path);
    expect(shortForm).toEqual([]);
  });

  it('member themes draw no top edge light and no dark sheen (canvas v47 is flat)', () => {
    const tokens = styleSheets.find(([path]) => path.endsWith('/tokens.css'))?.[1] ?? '';
    const offenders = linesWithSelector(tokens)
      .filter(({ selector }) => !selector.includes('staff'))
      .filter(({ line }) => /--(glass-highlight|lg-dark-sheen):/.test(line))
      .filter(({ line }) => !/transparent/.test(line))
      .map(({ line, selector }) => `${selector} ${line.trim()}`);
    expect(tokens.length).toBeGreaterThan(0);
    expect(offenders).toEqual([]);
  });

  it('no stylesheet draws a 3D bevel or a white shine', () => {
    const bevel = /inset 0 -\d|inset 0 1px 0 (rgba?\(255|#fff|white)/;
    const offenders = styleSheets.flatMap(([path, text]) =>
      linesWithSelector(text)
        .filter(({ selector }) => !selector.includes('staff'))
        .filter(({ line }) => bevel.test(line))
        .map(({ line }) => `${path}: ${line.trim()}`),
    );
    expect(offenders).toEqual([]);
  });

  it('a member screen uses the named corners only: card, field, dialog, cover and full', () => {
    const ownCorner = /\brounded(-(t|b|l|r|s|e|tl|tr|bl|br))?-(\[[^\]]+\]|sm|md|lg|xl|2xl|3xl)\b/;
    expect(memberOffenders(ownCorner)).toEqual([]);
  });

  it('the shared buttons, chips, tabs, drop-downs and search fields are never pills', () => {
    // NEWLOOK-1a: every shape is a rounded rectangle; only faces, dots and switches are round.
    // The staff area keeps its round drop-downs and search until the staff bundle (NEWLOOK-14),
    // so a staff-only class (in-data-[area=staff]:rounded-full) is allowed.
    const sharedShapes = [
      '/src/components/ui/buttonStyles.ts',
      '/src/components/ui/Chip.tsx',
      // ChoiceChips is left out: its chips share Chip's shape, but a choice may carry a round
      // colour dot (a category's colour), which is a dot, not a pill.
      '/src/components/ui/Tabs.tsx',
      '/src/components/ui/SegmentedControl.tsx',
      '/src/components/ui/Select.tsx',
      '/src/components/ui/SearchInput.tsx',
    ];
    const memberPill = /(^|[\s"'`])rounded-full\b/m;
    const offenders = sharedShapes.filter((path) => {
      const text = sourceFiles[path];
      return text === undefined || memberPill.test(withoutComments(text));
    });
    expect(offenders).toEqual([]);
  });

  it('nothing is glass: every member colour set turns the nav blur off', () => {
    const tokens = styleSheets.find(([path]) => path.endsWith('/tokens.css'))?.[1] ?? '';
    const blurs = linesWithSelector(tokens)
      .filter(({ selector }) => !selector.includes('staff'))
      .filter(({ line }) => /--nav-blur:/.test(line))
      .filter(({ line }) => !/--nav-blur: none;/.test(line))
      .map(({ line, selector }) => `${selector} ${line.trim()}`);
    expect(blurs).toEqual([]);
  });

  it('Funnel Display is drawn only by the wordmark', () => {
    const wordmarkFont = /font-wordmark|Funnel Display/;
    const offenders = codeFiles()
      .filter(([path]) => path.endsWith('.tsx'))
      .filter(([, text]) => wordmarkFont.test(withoutComments(text)))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('a member screen never types a text size of its own: it uses a type style', () => {
    const ownSize =
      /(^|[\s"'`:])text-(\[\d+(\.\d+)?(px|rem)\]|xs|sm|base|lg|xl|[2-9]xl)(?=[\s"'`}]|$)/m;
    expect(memberOffenders(ownSize)).toEqual([]);
    // A size that grows with the screen (clamp) is a size of its own too (user stories Section 1).
    const growingSize = /(^|[\s"'`:])text-\[(clamp|calc|min|max)\(/m;
    expect(memberOffenders(growingSize)).toEqual([]);
  });

  it('a member screen uses Inter at 400 and 600 and Funnel Display at 700 only', () => {
    const otherWeight = /\bfont-(medium|extrabold|black|light|thin|extralight)\b/;
    expect(memberOffenders(otherWeight)).toEqual([]);
  });

  it('a member screen takes its padding, margins and gaps from the spacing scale', () => {
    const spacing =
      '(p|px|py|pt|pr|pb|pl|ps|pe|m|mx|my|mt|mr|mb|ml|ms|me|gap|gap-x|gap-y|space-x|space-y)';
    const offScale = new RegExp(
      // pr-9 is the drop-down's 36 px (DoD, drop-downs: a 14 px chevron 14 px from the edge, 8 px gap).
      `(^|[\\s"'\`:])-?(?!pr-9\\b)${spacing}-(0\\.5|1\\.5|2\\.5|3\\.5|7|9|11|13|15|22|28|36|40|44|52|56|60|72|96|\\[\\d+(\\.\\d+)?px\\])(?=[\\s"'\`}]|$)`,
      'm',
    );
    expect(memberOffenders(offScale)).toEqual([]);
    // Spacing that grows with the screen (clamp) lands between the steps (user stories Section 1).
    const growingSpacing = new RegExp(`(^|[\\s"'\`:])-?${spacing}-\\[(calc\\()?clamp\\(`, 'm');
    expect(memberOffenders(growingSpacing)).toEqual([]);
  });

  it('a member screen writes text in ink, ink-muted, ink-heading, link or a state colour', () => {
    const oldName = /(^|[\s"'`:])(text|decoration)-(body|meta|heading)(?=[\s"'`}]|$)/m;
    expect(memberOffenders(oldName)).toEqual([]);
  });

  it('no member component types a hex colour', () => {
    // A QR code is pure black on pure white in every theme, so a phone can always read it.
    const qrCodes = [
      '/src/features/atlas/components/StoryQrCard.tsx',
      '/src/features/spaces/components/SpaceShareDialog.tsx',
      '/src/features/spaces/components/ClassInviteQrCode.tsx',
    ];
    const hexColour = /['"`]#[0-9a-fA-F]{3}([0-9a-fA-F]{3})?([0-9a-fA-F]{2})?['"`]/;
    const offenders = memberOffenders(hexColour).filter(
      (path) => path.endsWith('.tsx') && !qrCodes.includes(path),
    );
    expect(offenders).toEqual([]);
  });

  it('buttons and fields draw in the page font, never the browser default', () => {
    const base = styleSheets.find(([path]) => path.endsWith('/index.css'))?.[1] ?? '';
    expect(base).toMatch(/button,\s*input,\s*select,\s*textarea\s*\{\s*font: inherit;/);
  });

  it('a quiet or main button never takes the gray text style of dates and captions', () => {
    // One class list that has both the button's look and the gray style, in either order.
    const grayButton =
      /['"`][^'"`\n]*(button-(glass|main)[^'"`\n]*type-meta|type-meta[^'"`\n]*button-(glass|main))/;
    // A shared quiet button that is given the gray style from outside.
    const grayShared =
      /<Button\s[^>]*?variant="(secondary|primary)"[^>]*?className="[^"]*type-meta/;
    const offenders = codeFiles()
      .filter(([, text]) => grayButton.test(text) || grayShared.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('no member form or dialog pushes its buttons to the right edge', () => {
    // A justify-end row whose next line opens a button: the footer ButtonRow replaced (item 8).
    const rightButtons = /justify-end[^\n]*>\s*\n\s*<(Button|Link)\b/;
    // Not a footer: the Share button under a chapter picture lines up with the picture's edge.
    const notFooters = ['/src/features/sharing/components/PictureShareButton.tsx'];
    const offenders = codeFiles()
      .filter(([path]) => !notFooters.includes(path))
      .filter(([, text]) => rightButtons.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });

  it('no member form greys out its button until something is typed', () => {
    // A button disabled while a typed value is empty; useMissingField says so on press instead.
    const greyedUntilTyped = /disabled=\{[^}]*\.trim\(\) === ''/;
    // Staff screens outside a staff folder: the safety contacts editor and the settings lists.
    const staffScreens = [
      '/src/features/safety/components/SafetyContactAdminCard.tsx',
      '/src/features/settings/components/NudgeWordsSection.tsx',
      '/src/features/settings/components/NameWordsSection.tsx',
      '/src/features/settings/components/ReservedNamesSection.tsx',
    ];
    const offenders = codeFiles()
      .filter(([path]) => !isStaffFile(path) && !staffScreens.includes(path))
      .filter(([, text]) => greyedUntilTyped.test(text))
      .map(([path]) => path);
    expect(offenders).toEqual([]);
  });
});
