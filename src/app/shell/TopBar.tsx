/**
 * TopBar: the website's top bar on every public page from 1024 px (story S1-E1-03; redrawn in
 * NEWLOOK-2 from boards A01 and A02 of the website new look, approved by Robert, 4 Dec 2026).
 *
 * The bar is one flat strip across the whole window, 72 px tall, in the matte lilac #F6F1FB with
 * the #E6DCEF line under it by day and #141416 at night. Nothing is glass: no blur, no shadow
 * (Robert, 4 Dec 2026: "No glass anywhere in the new look"). Its sides are 64 px from 1200 px and
 * 32 px from 1024 px (kit/ag.css, `.bar`).
 * From left to right:
 * - the logo and wordmark (BrandMark), one link to Home;
 * - for a member, the words Home, Read, Library, Write and Together, the page on screen in
 *   semibold and underlined (A01);
 * - for a visitor, Read, Write, Together and Classes as menus, then Help, which steps aside under
 *   1,320 px, so the bar stays one line in every language (A02, S1-E18-59);
 * - the end slot AppLayout fills: Search, the Inbox and the avatar for a member; Search,
 *   the language, Log in and Join free for a visitor.
 * Below 1024 px AppLayout draws PhoneHeader or FocusHeader instead.
 * Decisions: links appear only when their page exists (src/app/navigation.ts).
 * Who uses it: AppLayout, and the /design page with the full board links.
 * What it calls: React Router's NavLink, MenuButton for the visitor's menus, BrandMark,
 * useWebsiteLink to keep a visitor in their language and useHomeAddress for where Home goes.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, NavLink, useLocation } from 'react-router';

import {
  homeNavigationPlaceholder,
  linksFor,
  primaryNavigation,
  visitorMenus,
  type NavigationItem,
} from '@/app/navigation';
import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { MenuButton } from '@/components/ui/MenuButton';
import { brand } from '@/config/brand';
import { BrandMark } from '@/features/branding/components/BrandMark';
import { useSession } from '@/features/auth/hooks/useSession';
import { useHomeAddress } from '@/features/hub/hooks/useHomeAddress';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';

/** What the top bar needs. All optional: AppLayout uses the defaults. */
export interface TopBarProps {
  navigationItems?: NavigationItem[];
  /** Controls at the right-hand end: Search, the Inbox and the account, or Log in and Join free. */
  endSlot?: ReactNode;
  /** The navigation's accessible name; a specimen on /design passes its own so it isn't a second "Main". */
  navigationLabel?: string;
  /** Links after the list that decide themselves whether to show (the /design specimen's extras). */
  navigationEnd?: ReactNode;
}

/**
 * The look of one link in the bar: ink words, and the page on screen in semibold, underlined 6 px
 * below the words with a 2 px line (kit/ag.css, `.nav a[aria-current=page]`).
 *
 * @param state - React Router's NavLink state
 * @returns the class names
 */
function topBarLinkClasses({ isActive }: { isActive: boolean }): string {
  const base =
    'inline-flex min-h-11 items-center type-body text-ink no-underline hover:underline hover:underline-offset-[6px]';
  if (!isActive) return base;
  return `${base} font-semibold underline decoration-2 underline-offset-[6px]`;
}

/**
 * The member's words in the bar, each a plain link.
 *
 * @param props.items - the links to show
 * @param props.end - extra links from the /design specimen
 * @returns the list of links
 */
function MemberLinks({ items, end }: { items: readonly NavigationItem[]; end?: ReactNode }) {
  const { t } = useTranslation();
  // Where "Home" goes: "/", the member's Home or the public home page (user story 1.1).
  const homeAddress = useHomeAddress();
  // Story Atlas (/plan) belongs to Write, so the bar says where the writer is (S1-E17-36).
  const isInStoryAtlas = /^\/plan(\/|$)/.test(useLocation().pathname);
  return (
    // 20 px apart under 1,200 px, 24 px from there (kit/ag.css .nav).
    <ul className="m-0 flex list-none flex-wrap items-center gap-x-5 p-0 min-[1200px]:gap-x-6">
      {items.map((item) => (
        <li key={item.href} className="flex">
          <NavLink
            to={item.href === homeNavigationPlaceholder ? homeAddress : item.href}
            end={item.href !== '/write'}
            className={({ isActive }) =>
              topBarLinkClasses({
                isActive: isActive || (isInStoryAtlas && item.href === '/write'),
              })
            }
          >
            {t(item.labelKey)}
          </NavLink>
        </li>
      ))}
      {end}
    </ul>
  );
}

/**
 * The visitor's words in the bar: four menus, then Help (A02). Help leaves the bar under 1,320 px,
 * where the footer still has it, so the bar never wraps, in German neither (S1-E18-59).
 *
 * @returns the list of menus
 */
function VisitorMenus() {
  const { t } = useTranslation();
  // "Writing prompts" in the Write menu comes from a text file of its own (S1-E21-01).
  usePromptLinksTranslation();
  // On a page at "/ro/…" the links open the Romanian copy, where there is one (S1-E11-100).
  const linkTo = useWebsiteLink();
  return (
    // 16 px apart under 1,200 px (kit/ag.css .nav.vis), 24 px from there (the board's 28 px is off
    // the spacing scale), and 12 px under 1,100 px, so the bar stays one 72 px line at 1024 px in
    // German too.
    <ul className="m-0 flex list-none flex-wrap items-center gap-x-4 p-0 max-[1100px]:gap-x-3 min-[1200px]:gap-x-6">
      {visitorMenus.map((menu) => (
        <li key={menu.labelKey} className="flex">
          <MenuButton
            label={t(menu.labelKey)}
            isLabelTheButtonName
            // The categories open on hover as well as on click (BUGS, Robert, 12 Dec 2026).
            opensOnHover
            triggerClassName="inline-flex min-h-11 items-center gap-1 type-body font-semibold text-ink"
            items={menu.links.map((link) => ({
              key: link.href,
              label: t(link.labelKey),
              to: linkTo(link.href),
            }))}
          >
            {t(menu.labelKey)}
            {/* The board's "▾" after the name, as an SVG (DoD: icons are never glyphs). */}
            <ChevronDownIcon size={10} />
          </MenuButton>
        </li>
      ))}
      <li className="flex max-[1320px]:hidden">
        <NavLink to={linkTo('/help')} className={topBarLinkClasses}>
          <span className="font-semibold">{t('nav.help')}</span>
        </NavLink>
      </li>
    </ul>
  );
}

/**
 * Renders the top bar.
 *
 * @returns the header with the main navigation
 */
export function TopBar({
  navigationItems = primaryNavigation,
  endSlot,
  navigationLabel,
  navigationEnd,
}: TopBarProps) {
  const { t } = useTranslation();
  // The logo opens Home at "/": the member's Home signed in, the public home page signed out (1.1).
  const homeAddress = useHomeAddress();
  // A visitor sees the four menus; a member the five words (A01, A02).
  const { userId } = useSession();
  const isSignedIn = userId !== null;
  const visibleItems = linksFor(navigationItems, isSignedIn);
  // The /design specimen passes its own list, which always draws as words.
  const isSpecimen = navigationItems !== primaryNavigation;
  const showsVisitorMenus = !isSignedIn && !isSpecimen;

  return (
    // NAV-1 (Robert, 10 Nov 2026): the bar stays at the top however far the page scrolls.
    <header className="site-bar sticky top-0 z-30 flex min-h-18 flex-wrap items-center gap-x-6 gap-y-2 border-b px-8 min-[1200px]:gap-x-8 min-[1200px]:px-16">
      <Link
        to={homeAddress}
        aria-label={t('shell.home', { productName: brand.productName })}
        className="inline-flex min-h-11 items-center text-ink-heading no-underline"
      >
        <BrandMark wordmarkSize="bar" />
      </Link>
      <nav aria-label={navigationLabel ?? t('shell.mainNavigation')}>
        {showsVisitorMenus ? (
          <VisitorMenus />
        ) : (
          <MemberLinks items={visibleItems} end={navigationEnd} />
        )}
      </nav>
      {/* Wraps when the window is only just wide enough, so the end slot never pushes the page
          sideways (S1-E2-05; CLAUDE.md rule 21). 12 px apart, 8 px under 1,200 px (A01). */}
      <div className="ml-auto flex flex-wrap items-center justify-end gap-2 min-[1200px]:gap-3">
        {endSlot}
      </div>
    </header>
  );
}
