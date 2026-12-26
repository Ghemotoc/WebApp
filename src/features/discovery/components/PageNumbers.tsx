/**
 * PageNumbers: the numbers under a story list, "1 2 3 … 11 … 101 … 1205" (S1-E5-35, 26 Dec 2026).
 *
 * Why: "Show 20 more" is a button a crawler can't press, and a reader who wants the end of a long
 * list would press it a thousand times. Each number is an ordinary link to that part of the list.
 * The server writes the same links into the page's first HTML (server/page-links.ts).
 * Who uses it: StoryListPage, under the grid, on a list no filter narrows.
 * What it calls: src/lib/pageNumbers.ts for the numbers and their addresses.
 */
import { Link, useLocation } from 'react-router';

import { lastPageOf, pageAddress, shownPages } from '@/lib/pageNumbers';
import { cn } from '@/lib/utils';

import { usePageNumbersTranslation } from '../registerPageNumbersTranslations';

/**
 * Shows the list from its first story: only the address's query changes, and the shell opens a page
 * at its top for a new path alone (PageScrollRestoration), so that a filter doesn't jump.
 */
function showTopOfPage() {
  window.scrollTo({ top: 0, left: 0, behavior: 'instant' });
}

/** One number's box: 36 px like a chip, wider for a long number. */
const numberClasses =
  'inline-flex h-9 min-w-9 items-center justify-center rounded-field border px-2 type-meta font-semibold no-underline';

/**
 * Renders the numbers.
 *
 * @param props.current - the page the address names, or null while a filter narrows the list
 * @param props.total - how many stories the list holds, or null until that is known
 * @returns the row of links, or nothing for a list of one page
 */
export function PageNumbers({ current, total }: { current: number | null; total: number | null }) {
  const { t } = usePageNumbersTranslation();
  const { pathname } = useLocation();
  if (current === null || total === null) return null;
  const pages = shownPages(current, lastPageOf(total));
  if (pages.length === 0) return null;
  return (
    <nav aria-label={t('label')}>
      <ul className="m-0 flex list-none flex-wrap items-center justify-center gap-2 p-0">
        {pages.map((page, index) => {
          const isCurrent = page === current;
          // Three dots where numbers are left out between this one and the one before.
          const previous = pages[index - 1];
          const hasGap = previous !== undefined && page - previous > 1;
          return (
            <li key={page} className="flex items-center gap-2">
              {hasGap && (
                <span aria-hidden="true" className="type-meta text-ink-muted">
                  …
                </span>
              )}
              <Link
                to={pageAddress(pathname, page)}
                onClick={showTopOfPage}
                aria-label={t('page', { number: page })}
                aria-current={isCurrent ? 'page' : undefined}
                className={cn(
                  numberClasses,
                  isCurrent
                    ? 'border-chip-on bg-chip-on text-chip-on-text'
                    : 'border-control-border bg-paper text-ink-heading hover:bg-tint',
                )}
              >
                {page}
              </Link>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}
