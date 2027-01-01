/**
 * TenNames: "Names and meanings": ten random names, the languages to choose from and, under them,
 * every language or every letter (S1-E3-28).
 *
 * "Show new names" swaps the ten in place. A phone shows three of them. On a language's own page
 * the heading is the page's title, so this box only has a name for screen readers.
 * The bar over them also leads from first names to last names and back (S1-E3-34).
 * "Search by meaning" puts the names it finds in their place, until "Clear search" (S1-E3-35).
 * Who shows it: NamesPage. What it calls: useRandomNames → random_character_names(), and
 * useNamesSearch → search_character_names().
 */
import type { ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import type { NameCardData, NamesPageData } from '../api/characterNames';
import { useRandomNames } from '../hooks/useCharacterNames';
import { useKindWords } from '../hooks/useKindWords';
import { spokenLanguageOf, useLanguagesLine } from '../hooks/useNameOrigin';
import { useNamesSearch, type NamesSearch } from '../hooks/useNamesSearch';
import { useNamesTranslation } from '../registerNamesTranslations';

import { KindSwitch } from './KindSwitch';
import { LanguageMenu } from './LanguageMenu';
import { LoadFailedLine } from '@/components/ui/LoadFailedLine';
import { NameMeaning } from './NameMeaning';
import { NamesSearchForm } from './NamesSearchForm';
import { UseNameLink } from './UseNameLink';

/** How many names the box shows at once. */
const namesShown = 10;

/** The quiet button under the names. */
const moreButtonClass = buttonClassName(
  { variant: 'secondary' },
  'h-auto min-h-11 py-2 max-sm:w-full',
);

/**
 * One name on a white card; on a phone a row of one white box.
 *
 * @param props.name - the name
 * @param props.showsOrigin - false on a language's own page, where every name has that language
 * @param props.isRandom - true for a name by chance: a phone shows only the first three of those
 * @returns the list item
 */
function NameItem(props: { name: NameCardData; showsOrigin: boolean; isRandom: boolean }) {
  const { name, showsOrigin, isRandom } = props;
  const languagesOf = useLanguagesLine();
  return (
    <li
      className={cn(
        'flex min-w-0 items-center justify-between gap-3 border-hairline py-3 not-first:border-t sm:flex-col sm:items-stretch sm:justify-start sm:rounded-card sm:border-0! sm:bg-surface-inner sm:px-5 sm:py-6',
        isRandom && 'max-sm:nth-[n+4]:hidden',
      )}
    >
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

/**
 * The list of names, by chance or found.
 *
 * @param props.names - the names, in their order
 * @param props.showsOrigin - whether each name says its language
 * @param props.isRandom - true for names by chance, which are read out when they change; found names
 *   are announced by the heading instead
 * @returns the list, or nothing without names
 */
function NameCards(props: { names: NameCardData[]; showsOrigin: boolean; isRandom: boolean }) {
  if (props.names.length === 0) return null;
  return (
    <ul
      aria-live={props.isRandom ? 'polite' : undefined}
      className="m-0 mt-3 mb-4 grid list-none grid-cols-[minmax(0,1fr)] rounded-card bg-surface-inner px-4 py-0 sm:my-6 sm:grid-cols-2 sm:gap-4 sm:rounded-none sm:bg-transparent sm:px-0 lg:grid-cols-5"
    >
      {props.names.map((name) => (
        <NameItem
          key={name.name}
          name={name}
          showsOrigin={props.showsOrigin}
          isRandom={props.isRandom}
        />
      ))}
    </ul>
  );
}

/**
 * The ten names by chance with "Show new names".
 *
 * @param props.page - the page, with its first ten
 * @returns the list and its button
 */
function RandomNames({ page }: { page: NamesPageData }) {
  const { t } = useNamesTranslation();
  const more = useRandomNames();
  const showMore = () =>
    more.mutate({ languageSlug: page.language?.slug ?? null, letter: null, howMany: namesShown });
  return (
    <>
      <NameCards names={more.data ?? page.names} showsOrigin={page.language === null} isRandom />
      <button type="button" onClick={showMore} className={moreButtonClass}>
        {t('list.showNew')}
      </button>
      {more.isError && <LoadFailedLine />}
      {page.has_meanings && (
        <p className="m-0 mt-4 type-body text-on-card">{t('list.noMeaningNote')}</p>
      )}
    </>
  );
}

/**
 * The names a search found, ten at first.
 *
 * @param props.found - what was found
 * @param props.showsOrigin - whether each name says its language
 * @param props.onMore - shows more of them
 * @returns the list, "More names" when there are more, and why some may be missing
 */
function FoundNames(props: {
  found: NonNullable<NamesSearch['found']>;
  showsOrigin: boolean;
  onMore: () => void;
}) {
  const { t } = useNamesTranslation();
  const { names, hasMore, isSpelling } = props.found;
  const meansTheWord = names.length > 0 && !isSpelling;
  return (
    <>
      <NameCards names={names} showsOrigin={props.showsOrigin} isRandom={false} />
      {hasMore && (
        <button type="button" onClick={props.onMore} className={moreButtonClass}>
          {t('letters.more')}
        </button>
      )}
      {meansTheWord && <p className="m-0 mt-4 type-body text-on-card">{t('search.more')}</p>}
    </>
  );
}

/**
 * What the box says: its heading, and a line when no name means the word.
 *
 * @param page - the page
 * @param found - what was found, or null without a search
 * @returns the heading, whether it shows (else it is for screen readers only), and the line or null
 */
function useBoxWords(page: NamesPageData, found: NamesSearch['found']) {
  const { t } = useNamesTranslation();
  const { listTitle } = useKindWords();
  if (found === null) {
    const heading = listTitle(page.has_meanings);
    return { heading, isShown: page.language === null, line: null };
  }
  const { word, isSpelling, names } = found;
  if (names.length > 0 && !isSpelling) {
    return { heading: t('search.found', { word }), isShown: true, line: null };
  }
  const line = t(isSpelling ? 'search.similar' : 'search.simpler');
  return { heading: t('search.none', { word }), isShown: true, line };
}

/**
 * The bar over the names: first or last, the language, and the search where names have meanings.
 *
 * @param props.page - the page
 * @param props.search - the search of the page
 * @returns the bar
 */
function NamesBar({ page, search }: { page: NamesPageData; search: NamesSearch }) {
  return (
    <div className="flex gap-2 rounded-card bg-surface-inner p-2 max-xl:flex-col sm:p-3">
      {page.has_last_names && (
        <KindSwitch languageSlug={page.language?.slug ?? null} hasOtherKind={page.has_other_kind} />
      )}
      <LanguageMenu languages={page.languages} language={page.language} />
      {page.has_meanings && <NamesSearchForm search={search} />}
    </div>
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
  const search = useNamesSearch(page.language?.slug ?? null);
  const words = useBoxWords(page, search.found);
  return (
    <section aria-labelledby="names-ten" className="rounded-card bg-card-green px-4 py-5 sm:p-10">
      {/* The heading says what was found and is read out, while the focus stays in the field. */}
      <h2
        id="names-ten"
        aria-live="polite"
        className={
          words.isShown ? 'm-0 mb-5 type-h2 text-on-card wrap-anywhere sm:type-title' : 'sr-only'
        }
      >
        {words.heading}
      </h2>
      <NamesBar page={page} search={search} />
      <div aria-live="polite">
        {words.line !== null && <p className="m-0 mt-4 type-body text-on-card">{words.line}</p>}
        {search.hasFailed && <LoadFailedLine />}
      </div>
      {search.found === null ? (
        <RandomNames page={page} />
      ) : (
        <FoundNames
          found={search.found}
          showsOrigin={page.language === null}
          onMore={search.showMore}
        />
      )}
      {children}
    </section>
  );
}
