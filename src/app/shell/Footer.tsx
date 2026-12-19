/**
 * Footer: the bottom of every member and public screen (story S1-E1-03; redrawn in NEWLOOK-2 from
 * the footer on every new-look board, kit .foot).
 *
 * One slim dark band (Robert, 4 Dec 2026, 19:17 UTC: "it becomes too big when we include the
 * description of the page for SEO"), Revolver by day and #141416 at night, 40 px above and below,
 * no hairlines, every word on it white (Robert, 27 Nov 2026: size and weight set the order, never a
 * faded tint):
 * - first line: the name as the wordmark (a "<brand name>, Home" link) with the App Store and
 *   Google Play badges beside it once their links are set (StoreBadges; Robert, 19:39 UTC); at the
 *   right the two small controls, Night (or Day) and Language (Robert, 19:41 UTC: the button says
 *   only Language; its menu names each language in itself);
 * - then one row of five: the words for search engines in a wider first column (the site's line,
 *   or on a story's pages the story statement, CALM-9s), beside Read, Write, the site's name and
 *   Legal (footerColumns in src/app/navigation.ts). Never a band of its own. Under the words, the
 *   official social profiles (FooterSocialLinks; SOCIAL-FOOT-1, board J36).
 * From 1,200 px the band's sides are 64 px, as the top bar's; from 1,024 px 32 px with 24 px
 * between the columns (Rules › Narrow windows); under 1,024 px it keeps the earlier responsive
 * grid: the words across the top, then the columns two by two.
 * Decisions: no company line ("An app by …" was taken out everywhere, Robert, 27 Nov 2026); the
 * full Device / Light / Night choice stays in Settings › Appearance.
 * The social row's file is fetched only when the footer comes near the screen (useIsNear), so a
 * cold chapter load stays inside the reader's script budget (e2e/reader-performance.spec.ts).
 * Who uses it: AppLayout. What it calls: useHomeAddress, StoreBadges, FooterSocialLinks, FooterLinkColumn,
 * NightModeButton and the end slot AppLayout passes (LanguageMenu).
 */
import { lazy, type ReactNode, Suspense, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { type FooterColumn, footerColumns } from '@/app/navigation';
import { brand } from '@/config/brand';
import { useHomeAddress } from '@/features/hub/hooks/useHomeAddress';
import { NightModeButton } from '@/features/theme/components/NightModeButton';
import { useIsNear } from '@/lib/use-is-near';

import { StoreBadges } from './StoreBadges';

/** The social row, loaded on its own so the first download stays inside its budget (SOCIAL-FOOT-1). */
const FooterSocialLinks = lazy(() => import('./FooterSocialLinks'));

/**
 * The social row once the footer is within 400 px of the screen; until then an empty marker
 * holds its place. The footer is below the fold on most pages, so most visits never wait for it.
 *
 * @returns the marker, then the row
 */
function FooterSocialWhenNear() {
  const marker = useRef<HTMLDivElement>(null);
  const isNear = useIsNear(marker, '400px');
  if (!isNear) return <div ref={marker} />;
  return (
    <Suspense fallback={null}>
      <FooterSocialLinks />
    </Suspense>
  );
}

/** What the footer needs. */
export interface FooterProps {
  /** The words in the first place; the site's own words when left out. */
  about?: ReactNode;
  /** Extra controls after the Night button, such as the Language menu. */
  endSlot?: ReactNode;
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
  const heading = column.titleKey === '' ? brand.productName : t(column.titleKey);
  return (
    <nav aria-label={heading}>
      <h2 className="m-0 font-body type-body font-semibold text-on-footer">{heading}</h2>
      <ul className="mt-3 mb-0 flex list-none flex-col p-0">
        {column.links.map((link) => (
          <li key={`${link.href}-${link.labelKey}`}>
            {/* One link every 30 px, as kit/ag.css .foot .links draws it (24 px lines 6 px apart):
                each target is 30 px tall, above WCAG 2.2's 24 px; underlined on hover and focus. */}
            <Link
              to={link.href}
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
 * The first line: the name and the store badges at the left, the two small controls at the right.
 *
 * @param props.endSlot - the controls after the Night button
 * @returns the line
 */
function FooterTopLine({ endSlot }: { endSlot?: ReactNode }) {
  const { t } = useTranslation();
  // The name goes where the top bar's logo goes: Home, at "/" (user story 1.1).
  const homeAddress = useHomeAddress();
  return (
    <div className="mb-6 flex flex-wrap items-center justify-between gap-4">
      <div className="flex min-w-0 flex-wrap items-center gap-6">
        <Link
          to={homeAddress}
          aria-label={t('shell.home', { productName: brand.productName })}
          className="wordmark inline-flex min-h-8 items-center text-on-footer no-underline"
        >
          {brand.productName}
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
 * @returns the footer
 */
export function Footer({ about, endSlot }: FooterProps) {
  const { t } = useTranslation();
  return (
    <footer className="mt-24 bg-footer-band px-4 py-10 text-on-footer min-[1024px]:px-8 min-[1200px]:px-16">
      <FooterTopLine endSlot={endSlot} />
      <div className="grid grid-cols-2 gap-x-4 gap-y-6 sm:gap-8 min-[1024px]:grid-cols-[minmax(0,2.4fr)_repeat(4,minmax(0,1fr))] min-[1024px]:gap-6 min-[1200px]:gap-8">
        {/* The words: the whole width under 1,024 px, then the wider first column. Long words
            break inside the column rather than run past it (board B23, the break test). */}
        <div className="col-span-2 min-w-0 wrap-anywhere min-[1024px]:col-span-1">
          {about ?? (
            <p className="m-0 max-w-[56ch] type-meta text-on-footer">{t('shell.footer.about')}</p>
          )}
          <FooterSocialWhenNear />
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
