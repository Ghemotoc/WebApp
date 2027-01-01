/**
 * HelpNote: the yellow note at the right of Help's band, with the three pages people ask about most
 * (S1-E20-04, board R3-HelpRows; approved by Robert, 31 Dec 2026).
 *
 * Staff pick the pages in Website › Help, once for every language. Nothing about a reader is
 * counted. Without three live pages the note stays away, so it never says something untrue.
 * Who shows it: HelpCentrePage, in the card's place of PageHeader. What it calls: withBrand and
 * WebsiteLink (a link keeps the page's language).
 */
import { languageAttributes } from '@/lib/text-direction';
import type { HelpPageContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';
import { withBrand } from '../lib/brandText';
import { useHelpPageTranslation } from '../registerHelpPageTranslations';

import { WebsiteLink } from './WebsiteLink';

/**
 * Renders the note.
 *
 * @param props.pages - the three pages, from pagesInNote()
 * @returns the note
 */
export function HelpNote({ pages }: { pages: ParsedEntry<HelpPageContent>[] }) {
  const { t } = useHelpPageTranslation();
  return (
    <section
      aria-labelledby="help-asked-most"
      className="flex w-full max-w-[320px] -rotate-2 flex-col gap-2 rounded-card bg-card-yellow p-6 text-on-card min-[1200px]:justify-self-end"
    >
      <h2 id="help-asked-most" className="m-0 type-card-title text-on-card">
        {t('note.heading')}
      </h2>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {pages.map((page) => (
          <li key={page.entryKey} {...languageAttributes(page.languageCode)}>
            <WebsiteLink
              to={`/help/${page.entryKey}`}
              className="inline-flex min-h-8 items-center type-body wrap-anywhere text-on-card underline underline-offset-3"
            >
              {withBrand(page.content.title)}
            </WebsiteLink>
          </li>
        ))}
      </ul>
    </section>
  );
}
