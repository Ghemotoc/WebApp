/**
 * AppLayout: the frame around every public page: skip link, top bar, the page, footer
 * (story S1-E1-03).
 *
 * Who uses it: the router (src/app/router.tsx) wraps every public route in it; the page itself
 * appears where <Outlet /> is. The admin site gets its own frame with the staff bar (S1-E11-01).
 * Language (S1-E1-04): the footer's "Language" button opens a menu that names each language in
 * itself, a visitor's top bar shows the language too (NEWLOOK-2, every new-look board; it
 * replaces FIX-3's footer-only drop-down of 9 Nov 2026), and Settings has a Language group. useAccountLanguage shows a signed-in person's account language on every device;
 * useFirstVisitLanguage shows a first-time visitor the language for their country (MARKETS-2a);
 * useAccountAppearance does the same for their mode and look (bundle G2).
 * Accessibility: the first thing a keyboard user reaches is "Skip to content", which jumps past the
 * top bar to the page (WCAG 2.2, 2.4.1 Bypass blocks). The page sits in the one <main> landmark.
 * Legal updates (S1-E14-01): LegalUpdateNotice sits at the top of <main> on every page and shows
 * "We've updated our Terms" when a signed-in person must accept a new version before posting.
 * Usernames (S1-E2-04): SetupProfileNotice sits under it and links a signed-in person without a
 * username to /setup.
 * Age check (S1-E2-08): AgeCheckNotice sits under that and links an account that waits for an age
 * check to /age-check.
 * Parental consent (S1-E2-03): ParentConsentNotice sits under that and links an under-16 whose
 * account waits for a parent or guardian to /parent-consent.
 * Error, offline and maintenance states (S1-E1-05): OfflineBanner sits under the top bar;
 * MaintenanceGate swaps the notices and the page for the maintenance page while maintenance mode is
 * on (staff and the log-in pages excepted); useTrackRoutePattern remembers which page is on screen
 * for error reports, as a pattern such as "/join/:code", never the address itself.
 * Inbox (NEWLOOK-9a, board A01): one quiet Inbox button sits after Search while signed in, with a
 * small count (1 to 9, then 9+) of chats and notes when something is new and the full count in its
 * name; it replaced the Messages icon and the bell of S1-E7-01 and CALM-2.
 * Investor numbers (S1-E15-04): ActiveMinutesCounter says "here" once a minute while someone is
 * signed in, for the day's totals; it draws nothing.
 * Time zone (S1-E7-04): TimeZoneKeeper keeps the signed-in member's device zone, so quiet hours
 * follow their own clock; it draws nothing.
 * The join prompt for visitors (board A19): LazyJoinPromptHost loads it only for a visitor who
 * isn't logged in, after the page.
 * The offer banner (board A10c, PLANS-1): OfferBanner draws a slim lilac strip above the header
 * for a visitor who isn't logged in, with the staff's offer line and "See plans"; never for a
 * member.
 * Pictures (S1-E10-05): usePendingPictureRetry asks once per signed-in visit for the check of any
 * picture whose services were down when it was uploaded.
 * The account notices (Terms, the country question, username, age check, consent and sanctions)
 * live in AccountNotices, at the top of <main> (MARKETS-1 split them out).
 * Deleting an account (S1-E13-03): AccountClosingGate swaps the notices and the page for the
 * closing-account page ("Keep the account" or "Log out") while the account waits to be deleted.
 * Members only (TRIAL-WALL): SignedOutGate, the outermost of the gates in PageGates, sends a
 * signed-out visitor to the home page while the members_only flag is on (Read stays open as a preview).
 * The waiting list (WAITLIST-1): WaitlistGate, inside it, swaps them for the holding page while
 * the signed-in person still waits for their place.
 * Narrow screens (bundle G4 SHELL; handoff "App header and tab bar"): from 1024 px every page has
 * the website TopBar. Below that, a page where a person types, edits or reads gets header A
 * (FocusHeader: Back and a title, no tab bar), a getting-in page (Log in, Join, password reset)
 * gets PhoneHeader with the logo alone and no tab bar, and every other page gets header B (PhoneHeader)
 * with the floating TabBar; shellScreens.ts lists which is which. Only one header is drawn at a
 * time (useIsNarrowScreen), so the page never holds two "Main" navigations.
 * Scroll (BUGS, 12 Dec 2026): PageScrollRestoration, in PageGates, opens each new page at its
 * top; Back and Forward keep the place the browser remembers.
 * Every header floats over the page however far it scrolls (NAV-1, Robert, 10 Nov 2026): it is
 * sticky, and `scroll-padding-top` in src/styles/index.css keeps anchors and focus below it.
 * A page that draws its own bar (the reader's chapter bar, CALM-5) says so through
 * PageHeaderContext, and on a narrow screen header A then steps aside, so one bar floats over
 * the paper; the reader's bar stands in for the website's top bar too (board B02, NEWLOOK-5b).
 */
import { useRemoveBootPlaceholder } from '@/lib/loading/bootPlaceholder';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { shellScreenFor } from '@/app/shellScreens';

import { ActiveMinutesCounter } from '@/features/analytics/components/ActiveMinutesCounter';
import { AccountLinks } from '@/features/auth/components/AccountLinks';
import { VisitorBarLinks } from '@/features/auth/components/VisitorBarLinks';
import { BrandTabIcon } from '@/features/branding/components/BrandTabIcon';
import { LanguageMenu } from '@/features/language/components/LanguageMenu';
import type { StoryStatement } from '@/features/reading/api/storyStatement';
import { useRememberReadSource } from '@/features/reading/hooks/useRememberReadSource';
import { useTrackRoutePattern } from '@/features/errors/hooks/useTrackRoutePattern';
import { useAccountLanguage } from '@/features/language/hooks/useAccountLanguage';
import { useFirstVisitLanguage } from '@/features/language/hooks/useFirstVisitLanguage';
import { useAccountAppearance } from '@/features/theme/hooks/useAccountAppearance';
import { InboxHeaderLink } from '@/features/inbox/components/InboxHeaderLink';
import { OfflineBanner } from '@/features/offline/components/OfflineBanner';
import { PresenceHeartbeat } from '@/features/privacy/components/PresenceHeartbeat';
import { useSession } from '@/features/auth/hooks/useSession';
import { LazyJoinPromptHost } from '@/features/join-prompt/components/LazyJoinPromptHost';
import { OfferBanner } from '@/features/join-prompt/components/OfferBanner';
import { usePendingPictureRetry } from '@/features/pictures/hooks/usePictures';
import { NoticeStrip } from '@/features/website/components/NoticeStrip';
import { DesktopOnlyGate } from '@/features/trial/components/DesktopOnlyGate';
import { TrialFeedback } from '@/features/trial/components/TrialFeedback';
import { TimeZoneKeeper } from '@/features/time-zone/components/TimeZoneKeeper';

import { PageGates } from './PageGates';
import { FocusHeader } from './FocusHeader';
import { HeaderSearch } from './HeaderSearch';
import { PageHeaderContext, type PageHeaderOwnership } from './pageHeaderContext';
import { FooterAboutContext } from './footerAboutContext';
import { FooterPageContext, type FooterPageValues } from './footerPageContext';
import { PageFooter } from './PageFooter';
import { PhoneHeader } from './PhoneHeader';
import { TabBar } from './TabBar';
import { TopBar } from './TopBar';
import { useIsNarrowScreen } from './useIsNarrowScreen';
import { useServerHeadReset } from './useServerHeadReset';
import { useServerPageAddress } from './useServerPageAddress';

/**
 * The website top bar, for windows from 1024 px (NEWLOOK-2, boards A01 and A02 of the website new
 * look). A member's end: the quiet Search button, the quiet Inbox button with one count for chats
 * and notes (NEWLOOK-9a, which replaced the Messages and bell icon buttons) and the avatar's menu.
 * A visitor's end: Search as a magnifying glass,
 * the language, Log in and Join free. Write is a word in the member's links (A01), so the quiet
 * Write button of CALM-2 has left the end.
 *
 * @returns the top bar
 */
function WideHeader() {
  const { userId, isKnown } = useSession();
  if (userId !== null) {
    return (
      <TopBar
        endSlot={
          <>
            <HeaderSearch look="words" />
            {/* The quiet Inbox button with one count for chats and notes (A01; NEWLOOK-9a). */}
            <InboxHeaderLink />
            {/* The avatar and its menu (S1-E2-05). */}
            <AccountLinks />
          </>
        }
      />
    );
  }
  return (
    <TopBar
      endSlot={
        <>
          <HeaderSearch look="icon" />
          {/* The language by name, or its code under 1,200 px (A02). */}
          <LanguageMenu placement="bar" />
          {/* Drawn once the session is known, so a member never sees them flash (GETIN-1). */}
          {isKnown && <VisitorBarLinks />}
        </>
      }
    />
  );
}

/**
 * Picks the header for the window's width and the page on screen.
 *
 * @param ownership - which headers the page draws its own bar in place of (CALM-5, NEWLOOK-5b)
 * @returns the header (null when the page draws its own), and whether the tab bar is on screen
 */
function useShellHeader(ownership: PageHeaderOwnership) {
  const isNarrow = useIsNarrowScreen();
  const { pathname } = useLocation();
  // NEWLOOK-5b, board B02: the reader's bar is the only bar at every width.
  if (ownership === 'every') return { header: null, hasTabBar: false };
  const isOwnedByPage = ownership === 'narrow';
  if (!isNarrow) {
    return { header: <WideHeader />, hasTabBar: false };
  }
  const screen = shellScreenFor(pathname);
  if (screen.kind === 'focus') {
    // CALM-5: the reader's chapter bar is the only bar while reading on a phone.
    if (isOwnedByPage) return { header: null, hasTabBar: false };
    return {
      header: <FocusHeader titleKey={screen.titleKey} backTo={screen.backTo} />,
      hasTabBar: false,
    };
  }
  // Log in, Join and the like: the logo is the way home, and the card says where you are.
  if (screen.kind === 'entry') return { header: <PhoneHeader isLogoOnly />, hasTabBar: false };
  return { header: <PhoneHeader />, hasTabBar: true };
}

/**
 * The small parts that keep something up to date for a signed-in member and draw nothing.
 *
 * @returns the three parts, once for the whole site
 */
function SignedInKeepers() {
  return (
    <>
      {/* "Show when I'm online": a beat a minute, only while switched on (S1-E13-01). */}
      <PresenceHeartbeat />
      {/* The minutes a member is active, for the investor numbers' totals. */}
      <ActiveMinutesCounter />
      {/* The member's time zone, for quiet hours (S1-E7-04). */}
      <TimeZoneKeeper />
    </>
  );
}

/**
 * Renders the frame and the current page inside it.
 *
 * @returns the whole page layout
 */
export function AppLayout() {
  const { t } = useTranslation();
  // Show a signed-in person's account language, whichever device they are on.
  useAccountLanguage();
  // MARKETS-2a: a first-time visitor sees the language for their country.
  useFirstVisitLanguage();
  // The member's mode and look, from their account on every device (bundle G2).
  useAccountAppearance();
  // The grey start-up page from index.html goes once this frame has drawn (skeleton screens).
  useRemoveBootPlaceholder();
  // Remember the page on screen for error reports (S1-E1-05).
  useTrackRoutePattern();
  // Where a read starts, as one of six words, for Story stats (PREMIUM-4).
  useRememberReadSource();
  // The server's title for the first page goes back to the site's name on the next (S1-E11-37).
  useServerHeadReset();
  // The canonical link follows the reader to the same page in another language (S1-E14-19).
  useServerPageAddress();
  // Check again any picture whose check couldn't run when it was uploaded (S1-E10-05).
  usePendingPictureRetry(useSession().userId);
  // Whether the page draws its own narrow-screen bar (the reader's chapter bar, CALM-5).
  const [headerOwnership, setHeaderOwnership] = useState<PageHeaderOwnership>('none');
  // The story statement a story's page puts in the footer, or null (CALM-9s).
  const [storyStatement, setStoryStatement] = useState<StoryStatement | null>(null);
  // The words another page gives the footer's page summary, or null (FOOTER-SEO-1).
  const [footerPageValues, setFooterPageValues] = useState<FooterPageValues | null>(null);
  // Header A, header B with the tab bar, or the website top bar (bundle G4 SHELL).
  const { header, hasTabBar } = useShellHeader(headerOwnership);

  // No background of its own: the flat page colour comes from <html> (src/styles/index.css), so
  // every page and theme share one place for it.
  return (
    // While the trial runs on computers only, a phone or tablet sees one page instead (TRIAL-DESKTOP).
    <DesktopOnlyGate>
      {/* With the tab bar on screen, the frame leaves room at its foot so the footer's last line is
        never hidden under it: 64 px bar + 14 px gap + 26 px air, plus a phone's home bar. */}
      <div
        className={`flex min-h-dvh flex-col text-ink ${hasTabBar ? 'pb-[calc(104px+env(safe-area-inset-bottom))]' : ''}`}
      >
        <a
          href="#main"
          className="sr-only z-40 rounded-full bg-surface-solid px-4 py-2 focus:not-sr-only focus:absolute focus:top-2 focus:left-2"
        >
          {t('shell.skipToContent')}
        </a>
        {/* The tab's emblem (BRAND-1b); the visitors' offer strip above the sticky header (A10c). */}
        <BrandTabIcon />
        <OfferBanner />
        {header}
        {/* "You're offline" and "You're back online" (S1-E1-05). */}
        <OfflineBanner />
        {/* The notice banner staff publish from Website › Notice banners (S1-E11-10). */}
        <NoticeStrip />
        <main id="main" tabIndex={-1} className="flex-1 focus:outline-none">
          <PageHeaderContext.Provider value={setHeaderOwnership}>
            <FooterAboutContext.Provider value={setStoryStatement}>
              <FooterPageContext.Provider value={setFooterPageValues}>
                <PageGates />
              </FooterPageContext.Provider>
            </FooterAboutContext.Provider>
          </PageHeaderContext.Provider>
        </main>
        <SignedInKeepers />
        <LazyJoinPromptHost />
        {/* On a story's pages the footer starts with the story statement (CALM-9s); on the
            others with the page's own summary (FOOTER-SEO-1). */}
        <PageFooter storyStatement={storyStatement} pageValues={footerPageValues} />
        {/* The floating tab bar, on narrow browse pages only (handoff "App header and tab bar"). */}
        {hasTabBar && <TabBar />}
        {/* "Report a bug" on the right edge, for members while the trial runs (TRIAL-FEEDBACK). */}
        <TrialFeedback />
      </div>
    </DesktopOnlyGate>
  );
}
