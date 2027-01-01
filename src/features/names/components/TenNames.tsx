/**
 * TenNames: "Names and meanings": ten random names, the languages to choose from and, under them,
 * every language or every letter (S1-E3-28).
 *
 * "Show new names" swaps the ten in place. A phone shows three of them. On a language's own page
 * the heading is the page's title, so this box only has a name for screen readers.
 * Who shows it: NamesPage. What it calls: useRandomNames → random_character_names().
 */
import type { ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';

import type { NameCardData, NamesPageData } from '../api/characterNames';
import { useRandomNames } from '../hooks/useCharacterNames';
import { spokenLanguageOf, useLanguagesLine } from '../hooks/useNameOrigin';
import { useNamesTranslation } from '../registerNamesTranslations';

import { LanguageMenu } from './LanguageMenu';
import { LoadFailedLine } from './LoadFailedLine';
import { NameMeaning } from './NameMeaning';
import { UseNameLink } from './UseNameLink';

/** How many names the box shows at once. */
const namesShown = 10;

/**
 * One name on a white card; on a phone a row of one white box.
 *
 * @param props.name - the name
 * @param props.showsOrigin - false on a language's own page, where every name has that language
 * @returns the list item
 */
function NameItem({ name, showsOrigin }: { name: NameCardData; showsOrigin: boolean }) {
  const languagesOf = useLanguagesLine();
  return (
    <li className="flex min-w-0 items-center justify-between gap-3 border-hairline py-3 not-first:border-t max-sm:nth-[n+4]:hidden sm:flex-col sm:items-stretch sm:justify-start sm:rounded-card sm:border-0! sm:bg-surface-inner sm:px-5 sm:py-6">
      <div className="flex min-w-0 flex-col gap-2">
        {/* bdi: a name in Arabic or Hebrew runs from right to left, and still stands at the card's edge. */}
        <b className="type-heading font-semibold text-ink-heading wrap-anywhere">
          <bdi lang={spokenLanguageOf(name)}>{name.name}</bdi>
        </b>
        <NameMeaning name={name} className="type-body text-ink" />
        {showsOrigin && <span className="type-meta text-ink-muted">{languagesOf(name)}</span>}
      </div>
      <UseNameLink isShort name={name.name} className="sm:mt-auto sm:self-start" />
    </li>
  );
}

/** What the box needs. */
interface TenNamesProps {
  page: NamesPageData;
  /** The languages or the letters, under the names. */
  children: ReactNode;
}

/**
 * Renders the box.
 *
 * @returns the section
 */
export function TenNames({ page, children }: TenNamesProps) {
  const { t } = useNamesTranslation();
  const more = useRandomNames();
  const names = more.data ?? page.names;
  const isMainPage = page.language === null;
  const showMore = () =>
    more.mutate({
      languageSlug: page.language?.slug ?? null,
      letter: null,
      howMany: namesShown,
    });
  return (
    <section aria-labelledby="names-ten" className="rounded-card bg-card-green px-4 py-5 sm:p-10">
      <h2
        id="names-ten"
        className={
          isMainPage ? 'm-0 mb-5 type-h2 text-balance text-on-card sm:type-title' : 'sr-only'
        }
      >
        {t(page.has_meanings ? 'list.title' : 'list.titlePlain')}
      </h2>
      <LanguageMenu languages={page.languages} language={page.language} />
      {/* The names change in place, so the new ones are read out. */}
      <ul
        aria-live="polite"
        className="m-0 mt-3 mb-4 grid list-none grid-cols-[minmax(0,1fr)] rounded-card bg-surface-inner px-4 py-0 sm:my-6 sm:grid-cols-2 sm:gap-4 sm:rounded-none sm:bg-transparent sm:px-0 lg:grid-cols-5"
      >
        {names.map((name) => (
          <NameItem key={name.name} name={name} showsOrigin={isMainPage} />
        ))}
      </ul>
      <button
        type="button"
        onClick={showMore}
        className={buttonClassName({ variant: 'secondary' }, 'h-auto min-h-11 py-2 max-sm:w-full')}
      >
        {t('list.showNew')}
      </button>
      {more.isError && <LoadFailedLine />}
      {page.has_meanings && (
        <p className="m-0 mt-4 type-body text-on-card">{t('list.noMeaningNote')}</p>
      )}
      {children}
    </section>
  );
}
