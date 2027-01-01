/**
 * The links in the top bar and the footer (story S1-E1-03).
 *
 * Rule: a link appears only once its page exists, so nobody lands on a page that isn't built yet
 * (docs/board-fixes.md). The boards draw the full top bar (Home, Read, Library, Together, then
 * Messages as an icon) and footer (Help, Community guidelines, Terms, Privacy, Accessibility, Contact us,
 * Report without an account); each story that builds one of those pages adds its link here.
 * Who reads it: TopBar and Footer (src/app/shell/). The /design page shows the full board version.
 */

/** One link: where it goes and the locale key of its text. */
export interface NavigationItem {
  href: string;
  labelKey: string;
  /** Shown only to a signed-in member (TRIAL-WALL: Library and Together leave a visitor's bar). */
  isForMembers?: boolean;
  /** Where the link goes for a signed-in member, when that differs (Home becomes Hub). */
  memberHref?: string;
  /** The link's text for a signed-in member, when that differs. */
  memberLabelKey?: string;
}

/**
 * The links for whoever is looking: a visitor sees every link but those for members (Robert,
 * 23 Nov 2026: "library and together should disappear fully from the navbar when they are signed
 * out"); a member sees every link, each with its member address and text where it has one
 * (Robert, 25 Nov 2026: signed in, Home is renamed Hub and opens the Writers' hub).
 *
 * @param items - the full list
 * @param isSignedIn - whether someone is signed in
 * @returns the member's version of the list, or the visitor's without the members' links
 */
export function linksFor<Item extends NavigationItem>(
  items: readonly Item[],
  isSignedIn: boolean,
): Item[] {
  // Step 1: a visitor never sees the members' links, and keeps each link's own address and text.
  if (!isSignedIn) return items.filter((item) => item.isForMembers !== true);
  // Step 2: a member gets the member address and text wherever a link has them.
  return items.map((item) => ({
    ...item,
    href: item.memberHref ?? item.href,
    labelKey: item.memberLabelKey ?? item.labelKey,
  }));
}

/**
 * The address that stands for "Home" in the list. NavTrack swaps this placeholder for the real
 * address from useHomeAddress (G9a) when it draws the link; since user story 1.1 that is "/" for
 * everyone, where WebsiteHomePage shows the member's Home or the public home page.
 */
export const homeNavigationPlaceholder = '#home';

/**
 * The member's top bar words, as board A01 of the website new look draws them (NEWLOOK-2;
 * approved by Robert, 4 Dec 2026): Home, Read, Library, Write and Together. Home opens "/", the
 * member's Home (A01; the Writers' hub, A03, stays at /hub, reached from Write and the account
 * menu since S1-E21-01; it was the member's "Hub" link from 25 Nov 2026 until the new look). Read is the page at
 * /discover (S1-E5-01), Write the writer's desk at /write (D01) and Together the page at /forums
 * (FORUMS-1a, S1-E8-01). Library and Together show only to members (TRIAL-WALL, Robert, 23 Nov
 * 2026); a visitor sees the menus in visitorMenus instead (A02).
 */
export const primaryNavigation: NavigationItem[] = [
  { href: homeNavigationPlaceholder, labelKey: 'nav.home' },
  { href: '/discover', labelKey: 'nav.read' },
  { href: '/library', labelKey: 'nav.library', isForMembers: true },
  { href: '/write', labelKey: 'nav.write', isForMembers: true },
  { href: '/forums', labelKey: 'nav.together', isForMembers: true },
];

/** One of the visitor's top bar menus: its word and the links it opens. */
export interface NavigationMenu {
  labelKey: string;
  links: NavigationItem[];
}

/**
 * The Write links, the same in the visitor's menu and in the footer (S1-E11-100; Robert, 23 Dec
 * 2026: approved the drawing "Top menu, footer and links"). Story Atlas asks a visitor to log in at
 * /plan, so a visitor reads its public page (S1-E11-97); a member goes to /plan.
 */
const writeLinks: NavigationItem[] = [
  { href: '/c/write', labelKey: 'nav.menu.aboutWriting' },
  { href: '/c/story-atlas', memberHref: '/plan', labelKey: 'nav.menu.storyAtlas' },
  { href: '/c/plays', labelKey: 'nav.menu.plays' },
  { href: '/c/cookbooks', labelKey: 'nav.menu.cookbooks' },
  { href: '/guides', labelKey: 'nav.menu.writingGuides' },
  // Every prompt and its stories, open to visitors too (S1-E21-01).
  { href: '/prompts', labelKey: 'promptLinks:writingPrompts' },
  // Four things to check before posting a text, here or anywhere else (S1-E20-22).
  { href: '/c/where-to-post-your-writing', labelKey: 'promptLinks:whereToPost' },
  { href: '/write/new', labelKey: 'nav.menu.startStory' },
];

/**
 * The visitor's four top bar menus (board A02: "Read ▾", "Write ▾", "Together ▾", "Classes ▾"),
 * one entry per page that already exists. LANDING-CTA (boards A10d to A10g) puts each menu's
 * landing page first: About reading (/c/read), About writing (/c/write), About the community
 * (/c/together) and For teachers (/c/teachers), the pages staff edit in Website › Landing pages.
 * S1-E11-100 adds the product pages, each once it is live: Plays, Cookbooks, Story Atlas and Book
 * clubs and writing groups (S1-E11-98). A page for members only asks a visitor to join first, as
 * everywhere else (TRIAL-WALL).
 */
export const visitorMenus: NavigationMenu[] = [
  {
    labelKey: 'nav.read',
    links: [
      { href: '/c/read', labelKey: 'nav.menu.aboutReading' },
      { href: '/discover', labelKey: 'nav.menu.discover' },
      { href: '/classics', labelKey: 'nav.menu.classics' },
      { href: '/discover/c/poetry', labelKey: 'nav.menu.poetry' },
    ],
  },
  {
    labelKey: 'nav.write',
    links: writeLinks,
  },
  {
    labelKey: 'nav.together',
    links: [
      { href: '/c/together', labelKey: 'nav.menu.aboutTogether' },
      { href: '/c/book-clubs', labelKey: 'nav.menu.bookClubs' },
      { href: '/forums', labelKey: 'nav.menu.forums' },
      { href: '/spaces', labelKey: 'nav.menu.spaces' },
    ],
  },
  {
    labelKey: 'nav.classes',
    links: [
      { href: '/c/teachers', labelKey: 'nav.menu.forTeachers' },
      { href: '/class', labelKey: 'nav.menu.joinClass' },
    ],
  },
];

/** One column of footer links: its heading's locale key and its links. */
export interface FooterColumn {
  titleKey: string;
  links: NavigationItem[];
}

/**
 * The footer's five columns (S1-E11-100, the drawing Robert approved on 23 Dec 2026; four columns
 * since NEWLOOK-2): Read, Write, Together, the site's own name and Legal. The link words are the
 * menu's own wherever a page is in both, so one page never has two names.
 * About us goes straight to /c/about, because only a landing page's own address has a copy at /ro.
 * Report a problem is the one report form (S1-E10-02; DSA art. 16). Accessibility stays one click
 * from every page (the European Accessibility Act, S1-E14-03).
 * The site's name heads the fourth column: its titleKey is left empty and the footer writes the
 * brand name there (names are settings, CLAUDE.md).
 */
export const footerColumns: FooterColumn[] = [
  {
    titleKey: 'nav.read',
    links: [
      { href: '/c/read', labelKey: 'nav.menu.aboutReading' },
      { href: '/discover', labelKey: 'nav.menu.discover' },
      { href: '/classics', labelKey: 'nav.menu.classics' },
      { href: '/discover/c/poetry', labelKey: 'nav.menu.poetry' },
    ],
  },
  { titleKey: 'nav.write', links: writeLinks },
  {
    titleKey: 'nav.together',
    links: [
      { href: '/c/together', labelKey: 'nav.menu.aboutTogether' },
      { href: '/c/book-clubs', labelKey: 'nav.menu.bookClubs' },
      { href: '/forums', labelKey: 'nav.menu.forums' },
      { href: '/c/teachers', labelKey: 'nav.menu.forTeachers' },
      { href: '/class', labelKey: 'nav.menu.joinClass' },
    ],
  },
  {
    titleKey: '',
    links: [
      { href: '/c/about', labelKey: 'shell.footer.aboutUs' },
      { href: '/c/plans', labelKey: 'shell.footer.plans' },
      // "The apps" (/c/apps) rests until the apps can be downloaded (src/lib/restingPages.ts).
      { href: '/c/partners', labelKey: 'shell.footer.forPartners' },
      // Help: the CMS help pages and questions (S1-E11-12).
      { href: '/help', labelKey: 'nav.help' },
      // The one "Contact us": the form (S1-E14-04).
      { href: '/contact', labelKey: 'shell.footer.contact' },
      { href: '/report', labelKey: 'shell.footer.reportProblem' },
    ],
  },
  {
    titleKey: 'shell.footer.legal',
    links: [
      { href: '/legal/terms', labelKey: 'shell.footer.terms' },
      { href: '/legal/privacy', labelKey: 'shell.footer.privacy' },
      // Cookies (board A02 footer): there is no cookie page of its own, so the link opens the
      // privacy notice's "7. Cookies and storage" (LegalSectionCard scrolls to #section-7).
      { href: '/legal/privacy#section-7', labelKey: 'shell.footer.cookies' },
      { href: '/legal/guidelines', labelKey: 'shell.footer.communityRules' },
      { href: '/legal/accessibility', labelKey: 'nav.accessibility' },
    ],
  },
];

/** The full top bar from the boards, for the /design page only. */
export const boardPrimaryNavigation: NavigationItem[] = [
  { href: '/design#top-bar', labelKey: 'nav.home' },
  { href: '/design', labelKey: 'nav.read' },
  { href: '/design#library', labelKey: 'nav.library' },
  { href: '/design#forums', labelKey: 'nav.together' },
  { href: '/design#messages', labelKey: 'nav.messages' },
];

/** The staff areas from the admin boards, for the /design page until S1-E11-01. */
export const boardStaffNavigation: NavigationItem[] = [
  { href: '/design', labelKey: 'staff.nav.queue' },
  { href: '/design#appeals', labelKey: 'staff.nav.appeals' },
  { href: '/design#users', labelKey: 'staff.nav.users' },
  { href: '/design#stories', labelKey: 'staff.nav.stories' },
  { href: '/design#settings', labelKey: 'staff.nav.settings' },
];
