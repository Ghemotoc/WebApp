/**
 * LegalDocumentNav: the list of documents in the Legal centre's side column (story S1-E14-01).
 *
 * Since NEWLOOK-12b it is the new look's settings menu (kit `.setnav`, board J08): one 44 px link
 * per document, one under another, the current one on the selected fill (Revolver by day, violet
 * at night) in semibold, so it shows by fill and weight, not colour alone (WCAG 2.2, 1.4.1). They
 * are links, one web address per document, so the sign-up form, Settings and the footer can link
 * straight to "the privacy notice" and the browser's back button works; the current one carries
 * aria-current="page". Under 1024 px the side column, and this list, sit above the document.
 * Who uses it: LegalCentrePage. What it calls: React Router's NavLink.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { legalDocumentSlugs } from '../lib/legalDocumentList';

/**
 * The classes of one link: plain, or on the selected fill when it is the page on screen.
 *
 * @param isActive - whether this link is the page on screen
 * @returns the link's classes
 */
function linkClasses({ isActive }: { isActive: boolean }): string {
  const shared = 'flex min-h-11 items-center rounded-field px-4 type-label no-underline';
  return isActive
    ? `${shared} bg-chip-on font-semibold text-chip-on-text`
    : `${shared} font-normal text-ink hover:bg-tint`;
}

/**
 * Renders the list.
 *
 * @returns the documents' navigation
 */
export function LegalDocumentNav() {
  const { t } = useTranslation('legal');
  return (
    <nav aria-label={t('documentsNavLabel')}>
      {/* Unboxed, as on the board: the links sit straight on the page. */}
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {legalDocumentSlugs.map((slug) => (
          <li key={slug} className="flex">
            <NavLink to={`/legal/${slug}`} className={(state) => `w-full ${linkClasses(state)}`}>
              {t(`documents.${slug}.tab`)}
            </NavLink>
          </li>
        ))}
      </ul>
    </nav>
  );
}
