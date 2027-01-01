/**
 * NameRows: one page of a list, up to 200 names from A to Z, and the links to its other pages
 * (S1-E3-28).
 *
 * A list with more pages has a row of links with the letters each page starts with ("Pa", "Pe").
 * "More names" opens the next page; the last page has no such button.
 * Who shows it: NamesPage, for a language with one list, and NamesListPage. What it calls: nothing
 * outside React Router and the reading direction of a language.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { textDirectionOf } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

import type { NamesList } from '../api/characterNames';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { listPageClass } from '../lib/letterGrid';
import { useNamesTranslation } from '../registerNamesTranslations';

import { NameMeaning } from './NameMeaning';
import { UseNameLink } from './UseNameLink';

/**
 * The links to the other pages of the list.
 *
 * @param props.list - the list
 * @returns the links, or nothing for a list with one page
 */
export function ListPageLinks({ list }: { list: NamesList }) {
  const { t } = useNamesTranslation();
  const linkTo = useNamesLinks();
  const pages = list.pages ?? [];
  if (pages.length < 2) return null;
  return (
    <nav
      aria-label={t('letters.more')}
      className={cn(
        'mt-4 flex flex-wrap gap-2',
        // A thin line keeps the lists apart from the letters above them.
        list.letters.length > 0 && 'border-t border-hairline pt-4',
      )}
    >
      {pages.map(({ page, starts_with: startsWith }) => (
        <Link
          key={page}
          to={linkTo({ languageSlug: list.language.slug, letter: list.letter, page })}
          aria-label={t('letters.label', { letter: startsWith })}
          aria-current={page === list.page ? 'page' : undefined}
          className={listPageClass}
        >
          {startsWith}
        </Link>
      ))}
    </nav>
  );
}

/**
 * Renders the names.
 *
 * @param props.list - the list
 * @returns the rows, read down each column: three columns on a wide window, two on a tablet
 *   and a phone. A language that is read from right to left has its first column at the right
 */
export function NameRows({ list }: { list: NamesList }) {
  const { t } = useNamesTranslation();
  const linkTo = useNamesLinks();
  const hasNextPage = (list.pages ?? []).some(({ page }) => page === list.page + 1);
  const next = { languageSlug: list.language.slug, letter: list.letter, page: list.page + 1 };
  const isRightToLeft = textDirectionOf(list.language.code) === 'rtl';
  return (
    <div className="flex flex-col items-start gap-8">
      <ul
        dir={isRightToLeft ? 'rtl' : undefined}
        className="m-0 w-full list-none columns-2 gap-4 p-0 sm:gap-8 lg:columns-3"
      >
        {(list.names ?? []).map((name) => (
          <li
            key={name.name}
            className="flex min-w-0 break-inside-avoid flex-col gap-x-3 border-b border-hairline py-3 sm:flex-row sm:items-center sm:justify-between"
          >
            <div className="flex min-w-0 flex-col">
              <b className="font-story type-long font-semibold text-ink-heading wrap-anywhere">
                <bdi lang={list.language.code ?? undefined}>{name.name}</bdi>
              </b>
              <NameMeaning name={name} className="type-body text-ink" />
            </div>
            {/* Under the name on a phone: two names stand side by side there. */}
            <UseNameLink isShort name={name.name} className="self-start sm:self-center" />
          </li>
        ))}
      </ul>
      {hasNextPage && (
        <Link to={linkTo(next)} className={buttonClassName({ variant: 'secondary' })}>
          {t('letters.more')}
        </Link>
      )}
    </div>
  );
}
