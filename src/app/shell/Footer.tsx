/**
 * Footer: the bottom of every member and public screen (story S1-E1-03; redrawn in NEWLOOK-2 from
 * the footer on every new-look board, kit .foot).
 *
 * One slim dark band (Robert, 4 Dec 2026, 19:17 UTC: "it becomes too big when we include the
 * description of the page for SEO"), Revolver by day and #141416 at night, 40 px above and below,
 * no hairlines, every word on it white (Robert, 27 Nov 2026: size and weight set the order, never a
 * faded tint):
 * - first line: the emblem alone, 32 px tall and white, without the name beside it (Robert, 1 Jan
 *   2027, S1-E20-24; a screen reader still hears "<brand name>, Home"), with the App Store and
 *   Google Play badges beside it once their links are set (StoreBadges; Robert, 19:39 UTC); at the
 *   right the two small controls, Night (or Day) and Language (Robert, 19:41 UTC: the button says
 *   only Language; its menu names each language in itself);
 * - then one row of six: the words for search engines in a wider first column (the page's own
 *   summary, FOOTER-SEO-1, or on a story's pages the story statement, CALM-9s; PageFooter picks
 *   them; the site's short line when none is given), beside Read, Write, Together, the
 *   site's name and Legal (footerColumns in src/app/navigation.ts; five columns since S1-E11-100). Never a band of its own. Under the words, one
 *   line says what the site does with AI, on every page (S1-E11-127; Robert, 31 Dec 2026: "most
 *   pages somehow should bring this back"; "that writes for you" keeps its meaning in every
 *   language, and LEGAL sees the line again before a writing tool that uses AI is built). Then the
 *   official social profiles (FooterSocialLinks; SOCIAL-FOOT-1, board J36).
 * From 1,200 px the band's sides are 64 px, as the top bar's, and everything stands in one row;
 * from 1,024 px they are 32 px (Rules › Narrow windows). Under 1,200 px the words run across the
 * top, then the columns three by three, two by two under 768 px.
 * Decisions: no company line ("An app by …" was taken out everywhere, Robert, 27 Nov 2026); the
 * full Device / Light / Night choice stays in Settings › Appearance.
 * Who uses it: PageFooter (for AppLayout). What it calls: FooterEmblem, useHomeAddress, useWebsiteLink, StoreBadges, FooterSocialLinks, FooterLinkColumn,
 * NightModeButton and the end slot AppLayout passes (LanguageMenu).
 */
import { lazy, type ReactNode, Suspense, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { type FooterColumn, footerColumns, linksFor } from '@/app/navigation';
import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { brand } from '@/config/brand';
import { useSession } from '@/features/auth/hooks/useSession';
import { FooterEmblem } from '@/features/branding/components/FooterEmblem';
import { useHomeAddress } from '@/features/hub/hooks/useHomeAddress';
import { NightModeButton } from '@/features/theme/components/NightModeButton';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';

import { StoreBadges } from './StoreBadges';

/** The social row and the colour past the page's end, loaded on their own so the first download stays inside its budget (SOCIAL-FOOT-1). */
const FooterSocialLinks = lazy(() => import('./FooterSocialLinks'));

/** What the footer needs. */
export interface FooterProps {
  /** The words in the first place; the site's own words when left out. */
  about?: ReactNode;
  /** Extra controls after the Night button, such as the Language menu. */
  endSlot?: ReactNode;
  /** True while the floating tab bar is on screen, so the band leaves room for it at its foot. */
  hasTabBar?: boolean;
}

/**
 * One column: its heading and its links, each a named navigation landmark. A column whose
 * heading key is empty is headed by the site's name (names are settings, CLAUDE.md).
 *
 * @param props.column - the column's heading key and links
 * @returns the column
 */
function FooterLinkColumn({ column }: { column: FooterColumn }) {
  const { t } = useTranslation();
  // "Writing prompts" in the Write column comes from a text file of its own (S1-E21-01).
  usePromptLinksTranslation();
  // On a page at "/ro/…" the links open the Romanian copy, where there is one (S1-E11-86).
  const linkTo = useWebsiteLink();
  // A member's Story Atlas is the planner itself; a visitor's is the page about it (S1-E11-100).
  const { userId } = useSession();
  const heading = column.titleKey === '' ? brand.productName : t(column.titleKey);
  return (
    <nav aria-label={heading}>
      <h2 className="m-0 font-body type-body font-semibold text-on-footer">{heading}</h2>
      <ul className="mt-3 mb-0 flex list-none flex-col p-0">
        {linksFor(column.links, userId !== null).map((link) => (
          <li key={`${link.href}-${link.labelKey}`}>
            {/* One link every 30 px, as kit/ag.css .foot .links draws it (24 px lines 6 px apart):
                each target is 30 px tall, above WCAG 2.2's 24 px; underlined on hover and focus. */}
            <Link
              to={linkTo(link.href)}
              className="inline-flex min-h-[30px] items-center type-body text-on-footer no-underline hover:underline"
            >
              {t(link.labelKey)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/**
 * The first line: the emblem and the store badges at the left, the two small controls at the right.
 *
 * @param props.endSlot - the controls after the Night button
 * @returns the line
 */
function FooterTopLine({ endSlot }: { endSlot?: ReactNode }) {
  const { t } = useTranslation();
  // The emblem goes where the top bar's logo goes: Home, at "/" (user story 1.1).
  const homeAddress = useHomeAddress();
  return (
    <div className="mb-6 flex flex-wrap items-center justify-between gap-4">
      <div className="flex min-w-0 flex-wrap items-center gap-6">
        {/* A press area of 45 by 48 px around a cat of 29 by 32: the negative margins pull it out,
            so the cat still lines up with the words below and the line stays 32 px tall. The focus
            ring is white, as in the social row. */}
        <Link
          to={homeAddress}
          aria-label={t('shell.home', { productName: brand.productName })}
          className="-m-2 inline-flex shrink-0 p-2 rounded-field no-underline [--focus-halo:var(--footer-band)] [--focus-ring:var(--on-footer)] hover:bg-on-footer/12"
        >
          <FooterEmblem />
        </Link>
        <StoreBadges />
      </div>
      <div className="flex flex-wrap items-center gap-2">
        <NightModeButton />
        {endSlot}
      </div>
    </div>
  );
}

/**
 * Renders the footer band.
 *
 * @param props.about - the words in the first place; the site's own words when left out
 * @param props.endSlot - the controls after the Night button, such as the Language menu
 * @param props.hasTabBar - true while the floating tab bar is on screen
 * @returns the footer
 */
export function Footer({ about, endSlot, hasTabBar = false }: FooterProps) {
  const { t } = useTranslation();
  const footerRef = useRef<HTMLElement>(null);
  // With the tab bar on screen, the band leaves room at its foot so its last line is never hidden:
  // its own 40 px, then 64 px bar + 14 px gap + 26 px air, plus a phone's home bar.
  const footRoom = hasTabBar ? 'pb-[calc(144px+env(safe-area-inset-bottom))]' : 'pb-10';
  return (
    <footer
      ref={footerRef}
      className={`mt-24 bg-footer-band px-4 pt-10 text-on-footer min-[1024px]:px-8 min-[1200px]:px-16 ${footRoom}`}
    >
      <FooterTopLine endSlot={endSlot} />
      <div className="grid grid-cols-2 gap-x-4 gap-y-6 sm:gap-8 min-[768px]:grid-cols-3 min-[1200px]:grid-cols-[minmax(0,2fr)_repeat(5,minmax(0,1fr))]">
        {/* The words: the whole width under 1,200 px, then the wider first column. Long words
            break inside the column rather than run past it (board B23, the break test). */}
        <div className="col-span-full min-w-0 wrap-anywhere min-[1200px]:col-span-1">
          {about ?? (
            <p className="m-0 max-w-[56ch] type-meta text-on-footer">{t('shell.footer.about')}</p>
          )}
          <p className="mt-3 mb-0 max-w-[56ch] type-meta text-on-footer">
            {t('shell.footer.aiPromise')}
          </p>
          <Suspense fallback={null}>
            <FooterSocialLinks footerRef={footerRef} />
          </Suspense>
        </div>
        {footerColumns.map((column) => (
          <FooterLinkColumn
            key={column.titleKey === '' ? 'site' : column.titleKey}
            column={column}
          />
        ))}
      </div>
    </footer>
  );
}
