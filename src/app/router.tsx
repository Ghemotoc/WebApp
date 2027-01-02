/**
 * The list of pages and their addresses (stories S1-E1-01 and S1-E1-03).
 *
 * Who uses it: src/main.tsx hands `appRoutes` to React Router's RouterProvider.
 * What it shows: every public page sits inside AppLayout (top bar, page, footer); each route
 * points to one page component inside src/features/<feature>/.
 * Every new screen adds its route here, and a line to docs/code-tour.md.
 */
import type { ComponentType } from 'react';
import { Navigate, type RouteObject } from 'react-router';

import { AppPageLanguageLayout } from '@/features/discovery/components/AppPageLanguageLayout';
import { ErrorPage } from '@/features/errors/components/ErrorPage';
import { prefetchChapter } from '@/features/reading/api/chapterPrefetch';
import { ACCOUNT_CLOSING_PATH } from '@/lib/account-closing-path';
import { prefixedAppPageLanguages } from '@/lib/appPageLanguages';
import { prefixedAddressLanguages } from '@/lib/websitePlace';

import { AppLayout } from './shell/AppLayout';
import { NotFoundPage } from './shell/NotFoundPage';
import { PageFallback, ReaderFallback, StoryFallback } from './shell/PageFallbacks';

/**
 * A page that is loaded only when someone opens it (QA-6, finding S4: the home page, help, landing pages, the
 * Legal centre, sign-up, log-in and set-up used to be in the first download of every page, the
 * chapter reader's included).
 *
 * @param path - the page's address
 * @param loadPage - imports the page's module and returns its component
 * @returns the route; grey placeholder blocks (PageFallback) show while the code downloads on a
 *   first visit
 */
function lazyPage(path: string, loadPage: () => Promise<ComponentType>): RouteObject {
  return {
    path,
    HydrateFallback: PageFallback,
    lazy: async () => ({ Component: await loadPage() }),
  };
}

/**
 * One staff page under /staff: its address and the code that loads its screen. Like lazyPage, but
 * with no HydrateFallback of its own, because the /staff route above it already has one. Kept this
 * short on purpose: every route entry ships in the first script every reader downloads
 * (e2e/reader-performance.spec.ts), so a shorter entry for each of the many staff pages keeps the
 * reader fast (GUIDES-4).
 *
 * @param path - the address under /staff, such as "moderation"
 * @param loadPage - loads the page's code and returns its component
 * @returns the route for the router
 */
function staffPage(path: string, loadPage: () => Promise<ComponentType>): RouteObject {
  return { path, lazy: async () => ({ Component: await loadPage() }) };
}

/**
 * Whether this build includes the /design components page: always in development, and on staging
 * when VITE_SHOW_DESIGN_PAGE is "true". Never in production (decided 17 Oct 2026). Vite replaces
 * these values at build time, so a production build drops the page's code entirely.
 */
export const isDesignPageIncluded =
  import.meta.env.DEV || import.meta.env.VITE_SHOW_DESIGN_PAGE === 'true';

/** The /design route, loaded only when someone opens it. */
const designRoute: RouteObject = {
  path: '/design',
  // Shown for the moment the page's code is loading when /design is the first page opened.
  HydrateFallback: PageFallback,
  lazy: async () => {
    const { DesignPage } = await import('@/features/design-system/DesignPage');
    return { Component: DesignPage };
  },
};

/**
 * The admin site, /staff and everything under it (S1-E11-01; architecture 1.8.1): one frame
 * (StaffLayout, with the staff bar and the areas the database allows the person) around each
 * staff page. Every part is loaded only when someone opens it, so staff code never ships in the
 * reader's bundle. Each story that adds a staff page adds its child route here and its area to
 * src/features/staff/staffAreas.ts.
 */
const staffRoutes: RouteObject = {
  path: '/staff',
  HydrateFallback: () => null,
  // A staff page that fails shows the same error page as the public ones (S1-E1-05).
  errorElement: <ErrorPage />,
  lazy: async () => {
    const { StaffLayout } = await import('@/features/staff/components/StaffLayout');
    return { Component: StaffLayout };
  },
  children: [
    {
      index: true,
      lazy: async () => {
        const { StaffHomePage } = await import('@/features/staff/components/StaffHomePage');
        return { Component: StaffHomePage };
      },
    },
    // The moderation queue and one case (S1-E10-03a; Lane C).
    staffPage(
      'moderation',
      async () =>
        (await import('@/features/moderation/components/ModerationQueuePage')).ModerationQueuePage,
    ),
    staffPage(
      'moderation/cases/:caseId',
      async () => (await import('@/features/moderation/components/CasePage')).CasePage,
    ),
    // Moderator mail (S1-E10-11): the team's shared inbox and one thread.
    staffPage(
      'moderator-mail',
      async () =>
        (await import('@/features/moderator-mail/components/StaffMailInboxPage'))
          .StaffMailInboxPage,
    ),
    staffPage(
      'moderator-mail/:reference',
      async () =>
        (await import('@/features/moderator-mail/components/StaffMailThreadPage'))
          .StaffMailThreadPage,
    ),
    // Support tickets (S1-E11-13; ADMIN-2h1): the inbox and one ticket, for owner, admin and
    // support.
    staffPage(
      'support',
      async () =>
        (await import('@/features/support/components/StaffSupportInboxPage')).StaffSupportInboxPage,
    ),
    // Canned replies (S1-E11-13; ADMIN-2h3b): the list support staff insert into tickets.
    staffPage(
      'support/canned',
      async () =>
        (await import('@/features/support/components/CannedRepliesPage')).CannedRepliesPage,
    ),
    staffPage(
      'support/:number',
      async () =>
        (await import('@/features/support/components/StaffSupportTicketPage'))
          .StaffSupportTicketPage,
    ),
    // Tags writers add, waiting for approval, and tags missing a name (CMS-1e): owner, admin and
    // moderator.
    staffPage(
      'tags/:view?',
      async () => (await import('@/features/tags/components/staff/TagsAdminPage')).TagsAdminPage,
    ),
    // Forum categories, forums and subforums (FORUMS-1a, S1-E8-01): owner and admin, the
    // settings area.
    staffPage(
      'forums',
      async () =>
        (await import('@/features/forums/components/staff/ForumsAdminPage')).ForumsAdminPage,
    ),
    // Moderation › Pictures to check (ADMIN-2e1b): the moderation team approves or rejects
    // pictures that wait for a person before anyone else sees them.
    staffPage(
      'pictures',
      async () =>
        (await import('@/features/moderation/components/PicturesToCheckPage')).PicturesToCheckPage,
    ),
    // Appeals against moderation decisions (S1-E10-07): owner, admin and moderator.
    staffPage(
      'appeals',
      async () => (await import('@/features/moderation/components/AppealsPage')).AppealsPage,
    ),
    // Safety contacts and their monthly check (S1-E10-13b): support, admin and owner act.
    staffPage(
      'safety-contacts',
      async () =>
        (await import('@/features/safety/components/SafetyContactsAdminPage'))
          .SafetyContactsAdminPage,
    ),
    // Writers' hub content (GAPS-12c): the writing prompts, kept by staff with the contests area.
    staffPage(
      'hub',
      async () => (await import('@/features/hub/components/staff/StaffHubPage')).StaffHubPage,
    ),
    // Contests (S1-E11-15; CONTESTS-13b1): owner and admin; the list and one contest's editor.
    staffPage(
      'contests',
      async () =>
        (await import('@/features/contests/components/staff/StaffContestsPage')).StaffContestsPage,
    ),
    staffPage(
      'contests/:contestId',
      async () =>
        (await import('@/features/contests/components/staff/ContestEditorPage')).ContestEditorPage,
    ),
    // Sponsors (S1-E12-02; SPONSORS-b2): owner and admin; campaigns, the review queue, sponsors
    // and what we never advertise, and one campaign's editor ("new" starts one).
    staffPage(
      'sponsors',
      async () =>
        (await import('@/features/sponsors/components/staff/StaffSponsorsPage')).StaffSponsorsPage,
    ),
    staffPage(
      'sponsors/campaigns/:campaignId',
      async () =>
        (await import('@/features/sponsors/components/staff/CampaignEditorPage'))
          .CampaignEditorPage,
    ),
    // The website CMS (S1-E11-06, S1-E11-10, S1-E11-12): owner and admin; the area picks the tab.
    staffPage(
      'website/:area?',
      async () =>
        (await import('@/features/website/components/staff/WebsiteAdminPage')).WebsiteAdminPage,
    ),
    // Writing guides (GUIDES-4): content editors write and review, owner and admins publish; the
    // tab is part of the address.
    staffPage(
      'guides/:tab?',
      async () =>
        (await import('@/features/guides/components/staff/GuidesStaffPage')).GuidesStaffPage,
    ),
    // The page builder (S1-E11-34): landing pages for anyone holding the landing_pages area.
    staffPage(
      'landing-pages',
      async () =>
        (await import('@/features/landing-pages/components/staff/LandingPagesAdminPage'))
          .LandingPagesAdminPage,
    ),
    // Content settings, markets and languages (S1-E11-03, S1-E11-05): owner and admin.
    staffPage(
      'settings',
      async () => (await import('@/features/settings/components/SettingsPage')).SettingsPage,
    ),
    // Staff roles and permissions (S1-E2-07a), now inside the shell.
    staffPage(
      'roles',
      async () => (await import('@/features/staff/components/StaffRolesPage')).StaffRolesPage,
    ),
    // Users: the Accounts tab, one account, and the Invites tab (S1-E11-02; Invites from
    // S1-E11-17, owner and admin). The old /staff/invites address still works.
    // The on-call rota for removal orders (S1-E10-09): owner and admin edit, moderators and
    // support see who is on call.
    staffPage(
      'on-call',
      async () => (await import('@/features/moderation/components/OnCallRotaPage')).OnCallRotaPage,
    ),
    staffPage(
      'users',
      async () => (await import('@/features/staff/components/users/UsersPage')).UsersPage,
    ),
    // Manual age checks (S1-E2-08b): owner, admin and moderator.
    staffPage(
      'users/age-checks',
      async () =>
        (await import('@/features/staff/components/age-checks/ManualAgeChecksPage'))
          .ManualAgeChecksPage,
    ),
    // The waiting list (WAITLIST-1): owner and admin let people in.
    staffPage(
      'waitlist',
      async () =>
        (await import('@/features/staff/components/waitlist/StaffWaitlistPage')).StaffWaitlistPage,
    ),
    staffPage(
      'users/invites',
      async () => (await import('@/features/staff/components/invites/InvitesPage')).InvitesPage,
    ),
    staffPage(
      'users/:userId',
      async () => (await import('@/features/staff/components/users/AccountPage')).AccountPage,
    ),
    { path: 'invites', element: <Navigate to="/staff/users/invites" replace /> },
    // Every story (S1-E11-07): owner, admin, moderator and support; one story's page beside it.
    staffPage(
      'stories',
      async () =>
        (await import('@/features/staff/components/stories/StaffStoriesPage')).StaffStoriesPage,
    ),
    staffPage(
      'stories/:storyId',
      async () =>
        (await import('@/features/staff/components/stories/StaffStoryPage')).StaffStoryPage,
    ),
    // Data requests (S1-E11-09; ADMIN-2c1): owner, admin and support; a new one and one request.
    staffPage(
      'data-requests',
      async () =>
        (await import('@/features/data-requests/components/staff/StaffDataRequestsPage'))
          .StaffDataRequestsPage,
    ),
    staffPage(
      'data-requests/new',
      async () =>
        (await import('@/features/data-requests/components/staff/NewDataRequestPage'))
          .NewDataRequestPage,
    ),
    staffPage(
      'data-requests/:requestId',
      async () =>
        (await import('@/features/data-requests/components/staff/StaffDataRequestPage'))
          .StaffDataRequestPage,
    ),
    // Stories › Featured: the ranking and the picks for Featured this week (S1-E5-10): owner and
    // admin.
    staffPage(
      'featured',
      async () => (await import('@/features/staff/components/featured/FeaturedPage')).FeaturedPage,
    ),
    // Classics: add, check and publish public-domain works (S1-E11-16): owner and admin.
    staffPage(
      'classics',
      async () => (await import('@/features/staff/components/classics/ClassicsPage')).ClassicsPage,
    ),
    // Schools › Verify teachers (S1-E2-11): owner, admin and moderators with the permission.
    staffPage(
      'schools/teachers',
      async () =>
        (await import('@/features/staff/components/schools/TeacherChecksPage')).TeacherChecksPage,
    ),
    // Schools › Class spaces (bundle CLASSES, part d; S1-E8-11 criterion 10): the same access.
    staffPage(
      'schools/classes',
      async () =>
        (await import('@/features/staff/components/schools/ClassSpacesPage')).ClassSpacesPage,
    ),
    // Schools › Certificates (bundle CLASSES, part e; S1-E8-12 criterion 7): the same access.
    staffPage(
      'schools/certificates',
      async () =>
        (await import('@/features/staff/components/schools/StaffCertificatesPage'))
          .StaffCertificatesPage,
    ),
    // Schools › Class points (bundle CLASS-POINTS; S1-E8-16): flags for the moderation team.
    staffPage(
      'schools/points',
      async () =>
        (await import('@/features/class-points/components/staff/StaffClassPointsPage'))
          .StaffClassPointsPage,
    ),
    // The March test numbers (S1-E15-02): owner and admin; moderators see a pointer to the queue.
    staffPage(
      'metrics',
      async () =>
        (await import('@/features/staff/components/metrics/MarchNumbersPage')).MarchNumbersPage,
    ),
    // The app's logs: calls, failures and crashes, for owner and admin (LOGS-1).
    staffPage(
      'logs',
      async () => (await import('@/features/staff/components/logs/LogsPage')).LogsPage,
    ),
    // The audit log: search and CSV export for owner and admin (S1-E11-01).
    staffPage(
      'audit-log',
      async () => (await import('@/features/staff/components/AuditLogPage')).AuditLogPage,
    ),
  ],
};

/**
 * The website's account deletion page (S1-E13-03, criterion 5; Google Play asks for a web address
 * where people can delete their account without the app). Loaded when opened.
 */
const accountDeletionRoutes: RouteObject[] = [
  {
    path: '/delete-account',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { DeleteAccountPage } =
        await import('@/features/account-deletion/components/DeleteAccountPage');
      return { Component: DeleteAccountPage };
    },
  },
  {
    // What Delete now opens (S1-E13-16); anyone else who opens it goes to the home page.
    path: '/account-deleted',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AccountDeletedPage } =
        await import('@/features/account-deletion/components/AccountDeletedPage');
      return { Component: AccountDeletedPage };
    },
  },
  {
    // Where the closing email's link lands after logging in (INACTIVE-2). While the account is
    // closing, AccountClosingGate shows the closing page here instead; this route only sends
    // everyone else on.
    path: ACCOUNT_CLOSING_PATH,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AccountClosingRedirect } =
        await import('@/features/account-deletion/components/AccountClosingRedirect');
      return { Component: AccountClosingRedirect };
    },
  },
];

/**
 * The age check (S1-E2-08, DIDIT-1a): the start page and where the check sends the person back,
 * then proof of age (DIDIT-1b) for a member and for their parent or guardian. Each is loaded when
 * opened.
 */
const ageCheckRoutes: RouteObject[] = [
  {
    path: '/age-check',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AgeCheckPage } = await import('@/features/age-check/components/AgeCheckPage');
      return { Component: AgeCheckPage };
    },
  },
  {
    path: '/age-check/return',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AgeCheckReturnPage } =
        await import('@/features/age-check/components/AgeCheckReturnPage');
      return { Component: AgeCheckReturnPage };
    },
  },
  // Proof of age (DIDIT-1b, boards H20, H20b and H22): sending a document, then "Proof received".
  {
    path: '/age-check/proof',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AgeProofPage } = await import('@/features/age-check/components/AgeProofPage');
      return { Component: AgeProofPage };
    },
  },
  {
    path: '/age-check/proof/sent',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ProofSentPage } = await import('@/features/age-check/components/ProofSentPage');
      return { Component: ProofSentPage };
    },
  },
  // The parent's or guardian's page from the proof-of-age email (board H21): works signed out.
  {
    path: '/age-check/guardian',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { GuardianProofPage } =
        await import('@/features/age-check/components/GuardianProofPage');
      return { Component: GuardianProofPage };
    },
  },
];

/**
 * Parental consent (S1-E2-03): the writer's page and the page a parent opens from the email. Each
 * is loaded when opened; the parent's page works signed out. The Teacher badge's link page
 * (S1-E2-11) sits here too: another page opened from an email with a token after "#".
 */
const parentConsentRoutes: RouteObject[] = [
  {
    path: '/parent-consent',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ParentConsentPage } =
        await import('@/features/parent-consent/components/ParentConsentPage');
      return { Component: ParentConsentPage };
    },
  },
  {
    path: '/parent-consent/answer',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ParentAnswerPage } =
        await import('@/features/parent-consent/components/ParentAnswerPage');
      return { Component: ParentAnswerPage };
    },
  },
  // The parent's separate yes to suggestions (S1-E2-03b, LOOK-4c): works signed out.
  {
    path: '/parent-consent/spotlight',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ParentSpotlightPage } =
        await import('@/features/parent-consent/components/ParentSpotlightPage');
      return { Component: ParentSpotlightPage };
    },
  },
  // A data request's link for an under-16's parent or guardian (ADMIN-2c3): works signed out.
  {
    path: '/data-request/parent',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { DataRequestParentPage } =
        await import('@/features/data-requests/components/parent/DataRequestParentPage');
      return { Component: DataRequestParentPage };
    },
  },
  // A banned person's data copy, from the link in our email (S1-E13-10): works signed out.
  {
    path: '/account-copy',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AccountCopyPage } =
        await import('@/features/account-copy/components/AccountCopyPage');
      return { Component: AccountCopyPage };
    },
  },
  // The Teacher badge's school email link (S1-E2-11): works signed out, on any device.
  {
    path: '/teacher-check/confirm',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { TeacherConfirmPage } =
        await import('@/features/teacher-badge/components/TeacherConfirmPage');
      return { Component: TeacherConfirmPage };
    },
  },
];

/**
 * The Writers' hub, the signed-in home the logo opens, its learning path (GAPS-12g) and Resources,
 * opened from the account menu (bundle G9 WRITING, part a), each loaded when opened.
 */
const hubRoutes: RouteObject[] = [
  lazyPage(
    '/hub',
    async () => (await import('@/features/hub/components/WritersHubPage')).WritersHubPage,
  ),
  // Contests and results (NEWLOOK-3c, board A03): open contests, class contests, published results.
  lazyPage(
    '/hub/contests',
    async () => (await import('@/features/hub/components/ContestsPage')).ContestsPage,
  ),
  // The learning path's lessons, one day at a time (GAPS-12g).
  lazyPage(
    '/hub/path',
    async () => (await import('@/features/hub/components/LearningPathPage')).LearningPathPage,
  ),
  lazyPage(
    '/resources',
    async () => (await import('@/features/hub/components/ResourcesPage')).ResourcesPage,
  ),
];

/**
 * A route that forwards an old address into the Inbox (NEWLOOK-9a). The forward is loaded when
 * opened, so the first load carries none of the Inbox's code.
 *
 * @param path - the old address
 * @param to - the part of the Inbox it opens: messages or notes
 * @returns the route
 */
function forwardToInbox(path: string, to: 'messages' | 'notes'): RouteObject {
  return {
    path,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ForwardToInbox } = await import('@/features/inbox/components/ForwardToInbox');
      return { Component: () => <ForwardToInbox to={to} /> };
    },
  };
}

/**
 * The Inbox (NEWLOOK-9a), loaded when opened: messages, notes and requests in one place. The old
 * /notifications (S1-E7-01) and /messages (S1-E9-01) addresses forward into it (ForwardToInbox),
 * since boards E14 to E17 placed their last pieces in the Inbox. And the one-click unsubscribe
 * from a notification email (S1-E7-02), which works signed out.
 */
const notificationRoutes: RouteObject[] = [
  // The Inbox (NEWLOOK-9a, boards E11 to E13): messages, notes and requests in one place.
  lazyPage('/inbox', async () => (await import('@/features/inbox/components/InboxPage')).InboxPage),
  // A chapter someone shared before it is published (S1-E3-24, board D21d).
  lazyPage(
    '/inbox/first-readers/:itemId',
    async () =>
      (await import('@/features/first-readers/components/FirstReadingPage')).FirstReadingPage,
  ),
  forwardToInbox('/notifications', 'notes'),
  {
    path: '/unsubscribe',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { UnsubscribePage } =
        await import('@/features/notifications/components/UnsubscribePage');
      return { Component: UnsubscribePage };
    },
  },
];

/**
 * Private messages (S1-E9-01) live in the Inbox since NEWLOOK-9a: /messages forwards to the Inbox
 * on Messages and /messages/:handle to that chat in the Inbox's panel, so emails and old links
 * keep working.
 */
const messagesRoutes: RouteObject[] = [
  forwardToInbox('/messages', 'messages'),
  forwardToInbox('/messages/:handle', 'messages'),
];

/**
 * My certificates, one certificate and the public check of a code (bundle CLASSES, part e;
 * S1-E8-12). Loaded when opened.
 */
const certificateRoutes: RouteObject[] = [
  {
    path: '/certificates',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MyCertificatesPage } =
        await import('@/features/certificates/components/MyCertificatesPage');
      return { Component: MyCertificatesPage };
    },
  },
  {
    path: '/certificates/:certificateId',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { CertificatePage } =
        await import('@/features/certificates/components/CertificatePage');
      return { Component: CertificatePage };
    },
  },
  {
    path: '/verify',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { VerifyCertificatePage } =
        await import('@/features/certificates/components/VerifyCertificatePage');
      return { Component: VerifyCertificatePage };
    },
  },
];

/**
 * Your support requests (S1-E11-13; ADMIN-2h1): the list, asking for help and one request.
 * Settings links to the list. Each is loaded when opened.
 */
const supportRoutes: RouteObject[] = [
  {
    path: '/support',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MySupportPage } = await import('@/features/support/components/MySupportPage');
      return { Component: MySupportPage };
    },
  },
  {
    path: '/support/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewSupportRequestPage } =
        await import('@/features/support/components/NewSupportRequestPage');
      return { Component: NewSupportRequestPage };
    },
  },
  {
    path: '/support/:number',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MySupportTicketPage } =
        await import('@/features/support/components/MySupportTicketPage');
      return { Component: MySupportTicketPage };
    },
  },
];

/**
 * Messages to the moderators (S1-E10-11): the list, a new message and one thread; a
 * moderator_mail_reply notification links to the thread. The three load together, from
 * memberMailPages, the first time one is opened (bundle G8c).
 */
const moderatorMailRoutes: RouteObject[] = [
  {
    path: '/moderator-mail',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MyMailPage } = await import('@/features/moderator-mail/memberMailPages');
      return { Component: MyMailPage };
    },
  },
  {
    path: '/moderator-mail/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewMailPage } = await import('@/features/moderator-mail/memberMailPages');
      return { Component: NewMailPage };
    },
  },
  {
    path: '/moderator-mail/:reference',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MailThreadPage } = await import('@/features/moderator-mail/memberMailPages');
      return { Component: MailThreadPage };
    },
  },
];

/**
 * Copies routes into every app page language (LANG-2; Robert, 17 Dec 2026): the English page at
 * its plain address ("/discover") and the same page under each prefix ("/ro/discover"). The
 * screens read their words from the interface language, so both addresses show the same screen.
 *
 * @param routes - routes with absolute paths at their plain (English) address
 * @returns those routes followed by their copies under each prefixed language
 */
function inEveryAppPageLanguage(routes: RouteObject[]): RouteObject[] {
  const copies = prefixedAppPageLanguages.flatMap((language) =>
    routes.map((route): RouteObject => ({ ...route, path: `/${language}${route.path ?? ''}` })),
  );
  return [...routes, ...copies];
}

/**
 * Discover (S1-E5-01), every list's See all page (S1-E5-09) and the forums list (FORUMS-1a),
 * inside AppPageLanguageLayout, which gives a first visit the address's language (LANG-2).
 */
const appPageRoutes: RouteObject[] = [
  {
    Component: AppPageLanguageLayout,
    children: inEveryAppPageLanguage([
      // Discover (S1-E5-01) and every list's See all page (S1-E5-09): the Discover shelves, a
      // category, a tag, someone's library and a search share one page; the address decides the list.
      {
        path: '/discover',
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { DiscoverPage } = await import('@/features/discovery/components/DiscoverPage');
          return { Component: DiscoverPage };
        },
      },
      ...[
        '/discover/all/:listKind',
        '/discover/c/:categorySlug',
        '/discover/t/:tag',
        // SEO-FIX-6: one genre's page, its own address for search engines.
        '/discover/g/:genreSlug',
        // MOODS-3: one mood's page, its own address for search engines.
        '/discover/m/:moodSlug',
        // SAVED-1: a saved search, two or three filters in one fixed order ("/discover/poetry/sad");
        // the static /all, /c, /g, /m and /t routes above rank first.
        '/discover/:first/:second',
        '/discover/:first/:second/:third',
      ].map((path): RouteObject => ({
        path,
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { StoryListPage } = await import('@/features/discovery/components/StoryListPage');
          return { Component: StoryListPage };
        },
      })),
      // The forums (FORUMS-1a, S1-E8-01): the index and one forum or subforum. Anyone can read them.
      {
        path: '/forums',
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { ForumsPage } = await import('@/features/forums/components/ForumsPage');
          return { Component: ForumsPage };
        },
      },
      // The writing prompts: the library, a page for each kind, topic and prompt, and the earlier
      // weekly ones with their stories (S1-E11-107, S1-E11-129). Anyone can read them.
      ...['/prompts', '/prompts/:first', '/prompts/:first/:second'].map((path): RouteObject => ({
        path,
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { PromptsRoute } = await import('@/features/prompts/components/PromptsRoute');
          return { Component: PromptsRoute };
        },
      })),
      // The names for characters: the generator, a page for each language and the lists by letter
      // (S1-E3-28). Anyone can read them.
      ...[
        '/character-names',
        '/character-names/:languageSlug',
        '/character-names/:languageSlug/:letter',
        '/character-names/:languageSlug/:letter/:page',
        // The same pages for last names (S1-E3-34).
        '/character-last-names',
        '/character-last-names/:languageSlug',
        '/character-last-names/:languageSlug/:letter',
        '/character-last-names/:languageSlug/:letter/:page',
      ].map((path): RouteObject => ({
        path,
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { NamesRoute } = await import('@/features/names/components/NamesRoute');
          return { Component: NamesRoute };
        },
      })),
      // The page of a classic writer with three works or more (S1-E5-17). Anyone can read it.
      {
        path: '/authors/:authorSlug',
        HydrateFallback: PageFallback,
        lazy: async () => {
          const { AuthorPage } = await import('@/features/authors/components/AuthorPage');
          return { Component: AuthorPage };
        },
      },
    ]),
  },
  // Someone's library, from their profile, when they let the reader see it (S1-E13-01), and every
  // story a search finds (S1-E5-04, the term in ?q=): the same list page, but member pages with
  // no search-engine copy, so they keep one address.
  ...['/u/:readerHandle/library', '/search/stories'].map((path): RouteObject => ({
    path,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StoryListPage } = await import('@/features/discovery/components/StoryListPage');
      return { Component: StoryListPage };
    },
  })),
];

/**
 * Lane A: writing and reading (S1-E3, S1-E4). The writer screens are loaded only when someone
 * opens them, so readers never download the form or (S1-E3-02a) the editor.
 */
const writeRoutes: RouteObject[] = [
  {
    path: '/write',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { YourWritingPage } = await import('@/features/writing/components/YourWritingPage');
      return { Component: YourWritingPage };
    },
  },
  // Story stats (PREMIUM-4): every story, or one story, opened from the dashboard and each story card.
  ...['/write/stats', '/write/stats/:storySlug'].map((path): RouteObject => ({
    path,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StoryStatsPage } = await import('@/features/story-stats/components/StoryStatsPage');
      return { Component: StoryStatsPage };
    },
  })),
  // Every comment on the writer's chapters (GAPS-5), opened from "See all comments" on /write.
  {
    path: '/write/comments',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ChapterCommentsPage } =
        await import('@/features/writing/components/ChapterCommentsPage');
      return { Component: ChapterCommentsPage };
    },
  },
  {
    path: '/write/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewStoryPage } = await import('@/features/writing/components/NewStoryPage');
      return { Component: NewStoryPage };
    },
  },
  // Story Atlas (S1-E17): the planning side of each of the writer's stories. /plan opens the story
  // planned last on this device; /plan/s/:storySlug is that story's at-a-glance page.
  {
    path: '/plan',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AtlasHomePage } = await import('@/features/atlas/components/AtlasHomePage');
      return { Component: AtlasHomePage };
    },
  },
  // A name from the names' pages becomes a character (S1-E21-10).
  {
    path: '/plan/new-character',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewCharacterPage } = await import('@/features/atlas/components/NewCharacterPage');
      return { Component: NewCharacterPage };
    },
  },
  // A writer's series (PREMIUM-2a, board E40): its books in order and its settings.
  {
    path: '/plan/series/:seriesSlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SeriesAtlasPage } = await import('@/features/atlas/components/SeriesAtlasPage');
      return { Component: SeriesAtlasPage };
    },
  },
  // What a book brings when it joins a series (PREMIUM-2c, board E41): Make a series and Add a
  // story send the writer here, one book at a time.
  {
    path: '/plan/series/:seriesSlug/add/:storySlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SeriesJoinPage } = await import('@/features/atlas/components/SeriesJoinPage');
      return { Component: SeriesJoinPage };
    },
  },
  // The reader's series page (PREMIUM-2a, board B20); a book above the reader's age isn't listed.
  {
    path: '/series/:seriesSlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { PublicSeriesPage } = await import('@/features/atlas/components/PublicSeriesPage');
      return { Component: PublicSeriesPage };
    },
  },
  {
    path: '/plan/s/:storySlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StoryAtlasPage } = await import('@/features/atlas/components/StoryAtlasPage');
      return { Component: StoryAtlasPage };
    },
  },
  // A story's characters in Story Atlas (S1-E17-08): the cast list, and one character's sheet.
  {
    path: '/plan/s/:storySlug/characters/:characterId?',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { CharactersPage } = await import('@/features/atlas/components/CharactersPage');
      return { Component: CharactersPage };
    },
  },
  // How a story's characters are connected (S1-E17-14 to 16): the map, the family tree and the
  // list of relationships.
  {
    path: '/plan/s/:storySlug/connections',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ConnectionsPage } = await import('@/features/atlas/components/ConnectionsPage');
      return { Component: ConnectionsPage };
    },
  },
  // A story's world, once called its bible (S1-E17-17 and 18): its sections and entries, and one
  // entry when it is open. Renamed "Story world" by Robert on 2 Nov 2026 (ADMIN-2a2); the old
  // /bible address still works through OldBibleAddressRedirect.
  {
    path: '/plan/s/:storySlug/bible/:entryId?',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { OldBibleAddressRedirect } =
        await import('@/features/atlas/components/OldBibleAddressRedirect');
      return { Component: OldBibleAddressRedirect };
    },
  },
  {
    path: '/plan/s/:storySlug/world/:entryId?',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { BiblePage } = await import('@/features/atlas/components/BiblePage');
      return { Component: BiblePage };
    },
  },
  // A story's storyline (S1-E17-19 to 22): the chapter board, the timeline and the
  // point-of-view lanes, one toggle apart.
  {
    path: '/plan/s/:storySlug/storyline',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StorylinePage } = await import('@/features/atlas/components/StorylinePage');
      return { Component: StorylinePage };
    },
  },
  // A story's questions and ideas (S1-E17-27 and 28): the quick-add box and the list to tick off.
  {
    path: '/plan/s/:storySlug/ideas',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { IdeasPage } = await import('@/features/atlas/components/IdeasPage');
      return { Component: IdeasPage };
    },
  },
  // A story's marketing notes (S1-E17-29), with the back-cover preview.
  {
    path: '/plan/s/:storySlug/marketing',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { MarketingPage } = await import('@/features/atlas/components/MarketingPage');
      return { Component: MarketingPage };
    },
  },
  // Search across one story (S1-E17-30): the results of the top bar's search box.
  {
    path: '/plan/s/:storySlug/search',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { AtlasSearchPage } = await import('@/features/atlas/components/AtlasSearchPage');
      return { Component: AtlasSearchPage };
    },
  },
  // What readers can see of a story's plan (S1-E17-32): the area switches, and the writer's
  // "Preview as a reader" of one area (or of one character's page).
  {
    path: '/plan/s/:storySlug/readers',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ReaderViewPage } = await import('@/features/atlas/components/ReaderViewPage');
      return { Component: ReaderViewPage };
    },
  },
  ...[
    '/plan/s/:storySlug/preview',
    '/plan/s/:storySlug/preview/:areaPath',
    '/plan/s/:storySlug/preview/:areaPath/:itemId',
  ].map((path): RouteObject => ({
    path,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { PlanPreviewPage } = await import('@/features/atlas/components/PlanPreviewPage');
      return { Component: PlanPreviewPage };
    },
  })),
  // Story settings (S1-E3-05): the writer changes a story's basics, cover, status and comments,
  // or deletes it.
  {
    path: '/write/s/:storySlug/settings',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StorySettingsPage } = await import('@/features/writing/components/StorySettingsPage');
      return { Component: StorySettingsPage };
    },
  },
  // The paragraphs of a story in "Guess the title" on the home page (S1-E11-114); while the
  // guess_game_members switch is off the page says that there is nothing to pick.
  {
    path: '/write/s/:storySlug/settings/guess-the-title',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { GuessGamePage } = await import('@/features/guess-game/components/GuessGamePage');
      return { Component: GuessGamePage };
    },
  },
  // A draft chapter for up to five people before it is published (S1-E3-24); while the
  // first_readers switch is off the page says that there is no such chapter.
  {
    path: '/write/s/:storySlug/c/:chapterCode/first-readers',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { FirstReadersPage } =
        await import('@/features/first-readers/components/FirstReadersPage');
      return { Component: FirstReadersPage };
    },
  },
  // One story in several languages (TRANSLATE-1c; Robert, 16 Nov 2026): the story's languages,
  // one language's chapter list, and one chapter translated side by side with its original.
  {
    path: '/write/s/:storySlug/languages',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StoryLanguagesPage } =
        await import('@/features/story-languages/components/StoryLanguagesPage');
      return { Component: StoryLanguagesPage };
    },
  },
  {
    path: '/write/s/:storySlug/translate',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { TranslateChaptersPage } =
        await import('@/features/story-languages/components/TranslateChaptersPage');
      return { Component: TranslateChaptersPage };
    },
  },
  {
    path: '/write/s/:storySlug/translate/:chapterCode',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { TranslationEditorPage } =
        await import('@/features/story-languages/components/TranslationEditorPage');
      return { Component: TranslationEditorPage };
    },
  },
  // Design it in Canva (S1-E3-12): the new tab's two pages, on the way to Canva and back.
  {
    path: '/canva/start',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { CanvaStartPage } = await import('@/features/canva/components/CanvaStartPage');
      return { Component: CanvaStartPage };
    },
  },
  {
    path: '/canva/return',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { CanvaReturnPage } = await import('@/features/canva/components/CanvaReturnPage');
      return { Component: CanvaReturnPage };
    },
  },
  // Manage chapters (S1-E3-04): reorder, rename, unpublish, delete and undo one story's chapters.
  {
    path: '/write/s/:storySlug/chapters',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ManageChaptersPage } =
        await import('@/features/writing/components/ManageChaptersPage');
      return { Component: ManageChaptersPage };
    },
  },
  // Import a manuscript into one story (S1-E3-31): choose a file, review the chapters, save drafts.
  {
    path: '/write/s/:storySlug/import',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ImportManuscriptPage } =
        await import('@/features/manuscript-import/components/ImportManuscriptPage');
      return { Component: ImportManuscriptPage };
    },
  },
  // The chapter editor (S1-E3-02a): the writer's own chapter, by the story's slug and the
  // chapter's 8-character code (never a position, so reordering keeps links alive).
  {
    path: '/write/s/:storySlug/c/:chapterCode',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ChapterEditorPage } = await import('@/features/writing/components/ChapterEditorPage');
      return { Component: ChapterEditorPage };
    },
  },
  // The parts of a story's plan its writer shares (S1-E17-33): /s/<story>/atlas/<area>, and one
  // character's or one world entry's page (GAPS-4). "atlas" is five letters, so it can never be a chapter's 8-character code.
  // "/s/<story>/atlas" alone opens the first part readers may see (S1-E17-36).
  ...[
    '/s/:storySlug/atlas',
    '/s/:storySlug/atlas/:areaPath',
    '/s/:storySlug/atlas/:areaPath/:itemId',
  ].map((path): RouteObject => ({
    path,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { PublicPlanPage } = await import('@/features/atlas/components/PublicPlanPage');
      return { Component: PublicPlanPage };
    },
  })),
  // The chapter reader (S1-E4-01a): a chapter by the story's slug and the chapter's code; the
  // same rules as the story page, through get_chapter() (ADR 0004).
  {
    path: '/s/:storySlug/:chapterCode',
    HydrateFallback: ReaderFallback,
    // Starts reading the chapter while the reader's code downloads (S1-E4-01b, the 2-second
    // budget); it returns at once, so it never holds the page back.
    loader: ({ params }) => {
      prefetchChapter(params.storySlug ?? '', params.chapterCode ?? '');
      return null;
    },
    lazy: async () => {
      const { ChapterReaderPage } = await import('@/features/reading/components/ChapterReaderPage');
      return { Component: ChapterReaderPage };
    },
  },
  // The same reader opened at a shared passage or picture (S1-E4-11): the spot is "p3" or "p3-5",
  // the blocks to highlight; the link preview for this address shows the passage.
  {
    path: '/s/:storySlug/:chapterCode/:spot',
    HydrateFallback: ReaderFallback,
    // Starts reading the chapter while the reader's code downloads (S1-E4-01b, the 2-second
    // budget); it returns at once, so it never holds the page back.
    loader: ({ params }) => {
      prefetchChapter(params.storySlug ?? '', params.chapterCode ?? '');
      return null;
    },
    lazy: async () => {
      const { ChapterReaderPage } = await import('@/features/reading/components/ChapterReaderPage');
      return { Component: ChapterReaderPage };
    },
  },
  // The Classics page (NEWLOOK-4e, board A18): the hero with a passage, the language chips and
  // the classics shelves. The full list with its filters stays at /discover/all/classics.
  {
    path: '/classics',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ClassicsPage } = await import('@/features/discovery/components/ClassicsPage');
      return { Component: ClassicsPage };
    },
  },
  // Discover, its lists and the forums list, in English at the plain address and in Romanian
  // under "/ro" (LANG-2, appPageRoutes).
  ...appPageRoutes,
  // Forum search (FORUMS-1f, S1-E8-10). A static path wins over /forums/:forumSlug, and no forum
  // may take "search" as its address (the forums_slug_not_reserved constraint).
  {
    path: '/forums/search',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ForumSearchPage } = await import('@/features/forums/components/ForumSearchPage');
      return { Component: ForumSearchPage };
    },
  },
  // New thread from Together, the forum picked on the page (BOOKS-7, board F04, user story 7.4).
  // A static path wins over /forums/:forumSlug; no forum may take "new" as its address (the
  // forums_slug_not_reserved constraint).
  {
    path: '/forums/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewThreadPage } = await import('@/features/forums/components/NewThreadPage');
      return { Component: NewThreadPage };
    },
  },
  {
    path: '/forums/:forumSlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ForumPage } = await import('@/features/forums/components/ForumPage');
      return { Component: ForumPage };
    },
  },
  // Threads and posts (FORUMS-1b, S1-E8-02): start a thread, and one thread with its posts.
  {
    path: '/forums/:forumSlug/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewThreadPage } = await import('@/features/forums/components/NewThreadPage');
      return { Component: NewThreadPage };
    },
  },
  {
    path: '/forums/:forumSlug/:threadNumber',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ThreadPage } = await import('@/features/forums/components/ThreadPage');
      return { Component: ThreadPage };
    },
  },
  // Spaces people create (FORUMS-2a, S1-E8-06): the list, a new space, one space, its settings
  // and a new thread in it. A static path wins over /spaces/:spaceSlug, and no space may take
  // "new" as its address (the spaces_slug_not_new constraint).
  {
    path: '/spaces',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpacesPage } = await import('@/features/spaces/components/SpacesPage');
      return { Component: SpacesPage };
    },
  },
  {
    path: '/spaces/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { NewSpacePage } = await import('@/features/spaces/components/NewSpacePage');
      return { Component: NewSpacePage };
    },
  },
  {
    path: '/spaces/:spaceSlug',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpacePage } = await import('@/features/spaces/components/SpacePage');
      return { Component: SpacePage };
    },
  },
  {
    path: '/spaces/:spaceSlug/new',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpaceNewThreadPage } =
        await import('@/features/spaces/components/SpaceNewThreadPage');
      return { Component: SpaceNewThreadPage };
    },
  },
  // A class invite link (bundle CLASSES, part a; S1-E8-11): under /class/ so a code never
  // clashes with a space's address.
  // With no code, the same page asks for one (bundle CLASSES, part b).
  {
    path: '/class',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { JoinClassPage } = await import('@/features/spaces/components/JoinClassPage');
      return { Component: JoinClassPage };
    },
  },
  {
    path: '/class/:code',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { JoinClassPage } = await import('@/features/spaces/components/JoinClassPage');
      return { Component: JoinClassPage };
    },
  },
  {
    path: '/spaces/:spaceSlug/settings',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpaceSettingsPage } = await import('@/features/spaces/components/SpaceSettingsPage');
      return { Component: SpaceSettingsPage };
    },
  },
  // Every story shared only with a class, the See all of its shelf (bundle CLASSES, part c).
  {
    path: '/spaces/:spaceSlug/stories',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ClassStoriesPage } = await import('@/features/spaces/components/ClassStoriesPage');
      return { Component: ClassStoriesPage };
    },
  },
  // A class's points table, for its teacher (bundle CLASS-POINTS; S1-E8-14).
  {
    path: '/spaces/:spaceSlug/points',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ClassPointsPage } =
        await import('@/features/class-points/components/ClassPointsPage');
      return { Component: ClassPointsPage };
    },
  },
  // A class competition, for its teacher (bundle CLASS-POINTS, part 2; S1-E8-15, 17 and 19):
  // the form, the teacher's criteria templates and the results. One file holds the three pages.
  {
    path: '/spaces/:spaceSlug/competition',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const pages = await import('@/features/class-competitions/competitionPages');
      return { Component: pages.CompetitionFormPage };
    },
  },
  {
    path: '/spaces/:spaceSlug/competition/templates',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const pages = await import('@/features/class-competitions/competitionPages');
      return { Component: pages.CriteriaTemplatesPage };
    },
  },
  {
    path: '/spaces/:spaceSlug/competition/:competitionId/results',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const pages = await import('@/features/class-competitions/competitionPages');
      return { Component: pages.CompetitionResultsPage };
    },
  },
  // A class's certificates, for its teacher (bundle CLASSES, part e; S1-E8-12).
  {
    path: '/spaces/:spaceSlug/certificates',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ClassCertificatesPage } =
        await import('@/features/certificates/components/ClassCertificatesPage');
      return { Component: ClassCertificatesPage };
    },
  },
  // A space's members and its moderation log (FORUMS-2b, S1-E8-07).
  {
    path: '/spaces/:spaceSlug/members',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpaceMembersPage } = await import('@/features/spaces/components/SpaceMembersPage');
      return { Component: SpaceMembersPage };
    },
  },
  {
    path: '/spaces/:spaceSlug/log',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SpaceLogPage } = await import('@/features/spaces/components/SpaceLogPage');
      return { Component: SpaceLogPage };
    },
  },
  // The reader's library (S1-E4-03) and each shelf's See all page, which is a story list.
  {
    path: '/library',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { LibraryPage } = await import('@/features/library/components/LibraryPage');
      return { Component: LibraryPage };
    },
  },
  // One reading list (GAPS-6). Listed before /library/:shelf; the router also ranks its fixed
  // "lists" part above a shelf's name, so the two never mix.
  {
    path: '/library/lists/:listId',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ReadingListPage } = await import('@/features/library/components/ReadingListPage');
      return { Component: ReadingListPage };
    },
  },
  {
    path: '/library/:shelf',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { StoryListPage } = await import('@/features/discovery/components/StoryListPage');
      return { Component: StoryListPage };
    },
  },
  // Search (S1-E5-04): the page with stories, writers and tags, and the writers' and tags' own
  // See all pages; the term is in ?q=.
  {
    path: '/search',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SearchPage } = await import('@/features/search/components/SearchPage');
      return { Component: SearchPage };
    },
  },
  ...(['writers', 'tags'] as const).map((group): RouteObject => ({
    path: `/search/${group}`,
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { SearchGroupPage } = await import('@/features/search/components/SearchGroupPage');
      return { Component: () => <SearchGroupPage group={group} /> };
    },
  })),
  // Every story a writer published, from "See every story" on their profile and "More by" at the
  // end of a story (board C05, bundle 3 of the user stories): Ongoing, Completed and Both.
  {
    path: '/u/:handle/stories',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ProfileStoriesPage } =
        await import('@/features/people/components/ProfileStoriesPage');
      return { Component: ProfileStoriesPage };
    },
  },
  // A person's public bookshelves, from "Also on" on their profile (board C06, bundle 3 of the
  // user stories): only public bookshelves, through profile_bookshelves().
  {
    path: '/u/:handle/bookshelves',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { ProfileBookshelvesPage } =
        await import('@/features/people/components/ProfileBookshelvesPage');
      return { Component: ProfileBookshelvesPage };
    },
  },
  // A writer's public profile (S1-E5-05): by username, never the user ID (architecture 1.6);
  // the page reaches the profile only through get_writer_profile() (ADR 0004).
  {
    path: '/u/:handle',
    HydrateFallback: PageFallback,
    lazy: async () => {
      const { WriterProfilePage } = await import('@/features/people/components/WriterProfilePage');
      return { Component: WriterProfilePage };
    },
  },
  // The public story page (S1-E3-05): readers reach a story only through get_story_page()
  // (ADR 0004); the address carries the story's slug, never an ID.
  {
    path: '/s/:storySlug',
    HydrateFallback: StoryFallback,
    lazy: async () => {
      const { StoryPage } = await import('@/features/reading/components/StoryPage');
      return { Component: StoryPage };
    },
  },
];

const websitePages: RouteObject[] = [
  // The public home page, all of its copy from the website CMS (S1-E5-08, S1-E11-06).
  {
    index: true,
    HydrateFallback: PageFallback,
    lazy: async () => ({
      Component: (await import('@/features/website/components/WebsiteHomePage')).WebsiteHomePage,
    }),
  },
  // Help: the CMS help pages and questions in the address's language (S1-E11-12).
  lazyPage(
    'help',
    async () => (await import('@/features/website/components/HelpCentrePage')).HelpCentrePage,
  ),
  lazyPage(
    'help/:slug',
    async () => (await import('@/features/website/components/HelpPageView')).HelpPageView,
  ),
  // Writing guides (GUIDES-2, GUIDES-3; boards A11 to A15): the Guides home, the author pages,
  // each area and each guide, as one entry whose pages are listed in GuidesRoutes, so this list
  // (in every reader's first script) stays small.
  lazyPage(
    'guides/*',
    async () => (await import('@/features/guides/components/GuidesRoutes')).GuidesRoutes,
  ),
  // S1-E11-14: a landing page for a contest, campaign or information, from the CMS.
  lazyPage(
    'c/:slug',
    async () =>
      (await import('@/features/landing-pages/components/LandingPageScreen')).LandingPageScreen,
  ),
];

/**
 * The last child of a language's own tree ("/ro/…"): an older address whose country shares its
 * code with a language ("/ro/en", "/ro/ro/help") lands here, not on the "/:country/:language/*"
 * route, because the static "/ro" wins. OlderAddressForward sends it on, and shows "page not
 * found" for anything else ("/ro/nothing"; LANG-1).
 */
const olderAddressInLanguageTree: RouteObject = lazyPage(
  '*',
  async () =>
    (await import('@/features/website/components/OlderAddressForward')).OlderAddressForward,
);

/**
 * The website pages under one address language, as the router lists them.
 *
 * @param path - "/" for English at the plain address, or "/ro" and the like for another language
 * @returns the route: LocalisedWebsiteLayout around the home page, Help, the guides and landing
 *   pages. Only a language's own tree ends in its own catch-all (older addresses forward, anything
 *   else is "page not found", "/ro/nothing");
 *   at the plain address the app's own catch-all answers instead.
 */
function websiteLanguageRoute(path: string): RouteObject {
  const isPlainAddress = path === '/';
  return {
    path,
    HydrateFallback: PageFallback,
    lazy: async () => ({
      Component: (await import('@/features/website/components/LocalisedWebsiteLayout'))
        .LocalisedWebsiteLayout,
    }),
    children: isPlainAddress ? websitePages : [...websitePages, olderAddressInLanguageTree],
  };
}

/**
 * The public website: the home page, Help, landing pages and the Legal centre.
 *
 * LANG-1 (Robert, 17 Dec 2026): English lives at the plain address ("/help"); every other
 * language puts its code in front ("/ro/help"), one static route per language so no app address
 * is ever read as a language. The older LOCALISE-1 addresses ("/<country>/<language>/…", such as
 * "/se/sv/help") forward to the new ones (OlderAddressForward; the server answers them with a 301
 * first). The Legal centre's texts are documents, not CMS pages, so it follows the app pages: English
 * at "/legal/terms", Romanian at "/ro/legal/terms" (S1-E14-10).
 */
const websiteRoutes: RouteObject[] = [
  websiteLanguageRoute('/'),
  ...prefixedAddressLanguages.map((language) => websiteLanguageRoute(`/${language}`)),
  lazyPage(
    '/:country/:language/*',
    async () =>
      (await import('@/features/website/components/OlderAddressForward')).OlderAddressForward,
  ),
  // About us (bundle ABOUT-1): a landing page staff edit in Website › Landing pages, at /c/about;
  // the short address forwards there (public/_redirects does the same for a first visit).
  { path: '/about', element: <Navigate to="/c/about" replace /> },
  // The Legal centre (S1-E14-01): /legal opens the terms; each document has its own address.
  { path: '/legal', element: <Navigate to="/legal/terms" replace /> },
  // Cookies have no document of their own: the privacy notice's section 7 is about them.
  { path: '/legal/cookies', element: <Navigate to="/legal/privacy#section-7" replace /> },
  {
    Component: AppPageLanguageLayout,
    children: inEveryAppPageLanguage([
      lazyPage(
        '/legal/:documentSlug',
        async () => (await import('@/features/legal/components/LegalCentrePage')).LegalCentrePage,
      ),
    ]),
  },
];

/**
 * Signing up, signing in and the first set-up, all loaded when opened (QA-6), so a reader who is
 * already signed in never downloads them.
 */
const signInRoutes: RouteObject[] = [
  // Sign-up (S1-E2-01): /join/<code> is an invite link (S1-E11-17); /auth/confirm is where the
  // confirmation and log-in emails land (supabase/templates/).
  lazyPage(
    '/sign-up',
    async () => (await import('@/features/auth/components/SignUpPage')).SignUpPage,
  ),
  lazyPage(
    '/join/:code',
    async () => (await import('@/features/auth/components/SignUpPage')).SignUpPage,
  ),
  lazyPage(
    '/auth/confirm',
    async () => (await import('@/features/auth/components/ConfirmEmailPage')).ConfirmEmailPage,
  ),
  // Where Google, Apple and Microsoft send the person back (S1-E2-09).
  lazyPage(
    '/auth/social-return',
    async () => (await import('@/features/auth/components/SocialReturnPage')).SocialReturnPage,
  ),
  // Log in and password reset (S1-E2-05): /reset-password is where the reset email lands.
  lazyPage(
    '/sign-in',
    async () => (await import('@/features/auth/components/SignInPage')).SignInPage,
  ),
  lazyPage(
    '/forgot-password',
    async () => (await import('@/features/auth/components/ForgotPasswordPage')).ForgotPasswordPage,
  ),
  lazyPage(
    '/reset-password',
    async () => (await import('@/features/auth/components/ResetPasswordPage')).ResetPasswordPage,
  ),
  // Set up your profile (S1-E2-04, S1-E2-06): the steps after the email is confirmed (and, for
  // under-18s, the age check); names are changed later in Settings.
  lazyPage(
    '/setup',
    async () => (await import('@/features/onboarding/components/OnboardingPage')).OnboardingPage,
  ),
  // Finish account (DOB-1b, board H17): the date of birth and the email confirmation an older
  // account still owes, asked once per log-in while the date-of-birth rules are on.
  lazyPage(
    '/finish-account',
    async () =>
      (await import('@/features/finish-account/components/FinishAccountPage')).FinishAccountPage,
  ),
];

/**
 * Every route in the app, in one list so a reader can see the whole map at a glance.
 * Exported separately from the router so tests can render a route in memory.
 */
export const appRoutes: RouteObject[] = [
  // The staff sign-in page (board S13, NEWLOOK-14) stands outside the staff frame: a visitor
  // isn't staff yet. Kept to one short entry (e2e/reader-performance.spec.ts).
  {
    path: '/staff/sign-in',
    HydrateFallback: () => null,
    lazy: async () => ({
      Component: (await import('@/features/staff/components/signIn/StaffSignInPage'))
        .StaffSignInPage,
    }),
  },
  // The admin site has its own frame (the staff bar), so it sits beside the public layout.
  staffRoutes,
  {
    element: <AppLayout />,
    // If the frame itself fails, the error page shows on its own (S1-E1-05).
    errorElement: <ErrorPage />,
    children: [
      {
        // A page that fails shows "Something went wrong on our side" inside the frame, and the
        // error goes to our own error log without anything personal (S1-E1-05, board 7.4).
        errorElement: <ErrorPage />,
        children: pageRoutes(),
      },
    ],
  },
];

/**
 * The pages inside the frame.
 *
 * @returns one route per page, in the order a reader meets them
 */
function pageRoutes(): RouteObject[] {
  return [
    ...websiteRoutes,
    ...signInRoutes,
    // Settings loads when opened (PEOPLE-1): its bio and blocked-accounts sections bring the
    // people feature, which the first download of every page (the chapter reader's included)
    // shouldn't carry.
    {
      path: '/settings',
      HydrateFallback: PageFallback,
      lazy: async () => {
        const { SettingsPage } = await import('@/features/account/components/SettingsPage');
        return { Component: SettingsPage };
      },
    },
    ...accountDeletionRoutes,
    ...ageCheckRoutes,
    ...parentConsentRoutes,
    ...notificationRoutes,
    ...hubRoutes,
    // My reports and decisions (S1-E10-04): statements of reasons and the reports a person sent;
    // a decision's notification links here. Loaded when opened.
    {
      path: '/my-reports',
      HydrateFallback: PageFallback,
      lazy: async () => {
        const { MyReportsPage } = await import('@/features/statements/components/MyReportsPage');
        return { Component: MyReportsPage };
      },
    },
    ...certificateRoutes,
    ...moderatorMailRoutes,
    ...supportRoutes,
    ...messagesRoutes,
    // Lane A: writing and reading (S1-E3, S1-E4).
    ...writeRoutes,
    // Contact us: the form for users and visitors (S1-E14-04; Lane C), loaded when opened; in
    // English at "/contact" and in Romanian at "/ro/contact" (LANG-2).
    {
      Component: AppPageLanguageLayout,
      children: inEveryAppPageLanguage([
        {
          path: '/contact',
          lazy: async () => {
            const { ContactPage } = await import('@/features/contact/components/ContactPage');
            return { Component: ContactPage };
          },
        },
      ]),
    },
    // Report illegal content: the public report form and the authorities' contact point
    // (S1-E10-02; Lane C), loaded when opened.
    {
      path: '/report',
      lazy: async () => {
        const { NoticePage } = await import('@/features/notices/components/NoticePage');
        return { Component: NoticePage };
      },
    },
    ...(isDesignPageIncluded ? [designRoute] : []),
    // Any other address: "We can't find that page" in the reader's language (S1-E2-QA, board
    // 7.4). Its search button waits for Search (S1-E5-04).
    { path: '*', element: <NotFoundPage /> },
  ];
}
