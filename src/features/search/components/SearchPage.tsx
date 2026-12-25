/**
 * SearchPage: search stories, writers and Together, screen 3.2 (story S1-E5-04; user stories 1.7
 * and 1.8, boards A07-Search and A08-SearchResults).
 *
 * Who shows it: the router, at /search?q=…; the search button in the top bar leads here.
 * What it shows: the title "Search" and the search field (56 px, the row at most 880 px wide).
 * Before a search (board A07 of the website new look, NEWLOOK-4c): two columns from 1200 px. The
 * main one holds the scope chips under the field (Stories, Writers, Together, Spaces; none chosen
 * until picked), a wide advert, Recent searches and Trending tags (the searches kept on this
 * device only); the 400 px side column holds Writers to try (WriterSideBox, rising_writers()) and
 * the side advert. With a term (board A08): the results tabs across the page (SearchResults),
 * with their own advert under the filters. A term under 2 letters says so instead of searching.
 * The term lives in the address, so a search can be shared; it changes when the member presses
 * Search or Enter, never while they type (SearchForm, S1-E5-28).
 * On phones the title is for screen readers only and the field sits at the top (bundle CALM-7c).
 * What it calls: SearchForm, SearchScopeChips, RecentSearches, TrendingTags, SearchResults,
 * WriterSideBox and useRisingWriters.
 */
import { useSearchParams } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { searchPageHeadWords } from '@/lib/pageHeadWords';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { WriterSideBox } from '@/features/discovery/components/WriterSideBox';
import { useRisingWriters } from '@/features/discovery/hooks/useRisingWriters';

import { isSearchable } from '../lib/searchAddresses';
import { paramsForTab, tabFrom } from '../lib/searchFilters';
import { useSearchTranslation } from '../registerSearchTranslations';

import { RecentSearches } from './RecentSearches';
import { SearchForm } from './SearchForm';
import { SearchResults } from './SearchResults';
import { SearchScopeChips } from './SearchScopeChips';
import { TrendingTags } from './TrendingTags';

/**
 * What goes under the field once there is a term: "type at least 2 letters", or the results.
 *
 * @param props.term - the term from the address
 * @returns the block
 */
function SearchBody({ term }: { term: string }) {
  const { t } = useSearchTranslation();
  if (!isSearchable(term))
    return <p className="m-0 type-body text-ink-muted">{t('page.tooShort')}</p>;
  return <SearchResults term={term} />;
}

/**
 * The top of the page: the title, the field and, before a search, the scope chips (board A07:
 * the title 24 px above the field, the chips 16 px under it).
 *
 * @param props.term - the term from the address
 * @returns the header block
 */
function SearchTop({ term }: { term: string }) {
  const { t } = useSearchTranslation();
  const [search, setSearch] = useSearchParams();
  // The tab the search opens on (Stories unless chosen), and the chip chosen, if any (NEWLOOK-4c).
  const scope = tabFrom(search);
  const chosenChip = search.has('in') ? scope : null;
  return (
    <div className="flex flex-col gap-6 max-md:gap-3">
      <h1 className="m-0 min-w-0 break-words type-title lg:type-display max-md:sr-only">
        {t('page.heading')}
      </h1>
      <div className="flex flex-col gap-4">
        <SearchForm initialTerm={term} scope={scope} />
        {term === '' && (
          // Board A07: the chips sit under the field until there is a term; the results tabs take
          // over after it. Choosing one only prepares the search, so no new history entry.
          <SearchScopeChips
            scope={chosenChip}
            onChange={(tab) => setSearch(paramsForTab(search, tab), { replace: true })}
          />
        )}
      </div>
    </div>
  );
}

/**
 * The page before a search (board A07, the kit's `hm`): the main column (the top, a wide advert,
 * Recent searches and Trending tags, 40 px apart) and, from 1200 px, a 400 px side column with
 * Writers to try and the side advert, 48 px away.
 *
 * @returns the two columns
 */
function SearchStart() {
  const { t } = useSearchTranslation();
  const writers = useRisingWriters().writers;
  return (
    <div className="grid grid-cols-1 gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px] min-[1200px]:items-start">
      <div className="flex min-w-0 flex-col gap-10 max-md:gap-6">
        <SearchTop term="" />
        <PageAdSlot pageKey="search" position={1} isSpaceReserved={false} />
        <RecentSearches />
        <TrendingTags />
      </div>
      <aside aria-label={t('page.sideLabel')} className="flex min-w-0 flex-col gap-5">
        <WriterSideBox title={t('page.writersToTry')} writers={writers} />
        <PageAdSlot pageKey="search" position={2} isSpaceReserved={false} />
      </aside>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the search screen
 */
export function SearchPage() {
  const { i18n } = useSearchTranslation();
  const [search] = useSearchParams();
  const term = (search.get('q') ?? '').trim();
  // FOOTER-SEO-1: the same title the server writes into the first HTML (server/search-page-head.ts).
  const headWords = searchPageHeadWords(i18n.language, brand.productName);
  return (
    <PageContainer className="tmc-rise flex flex-col gap-10 pt-10 pb-16 max-md:gap-4 max-md:pt-4">
      <title>{headWords.title}</title>
      {term === '' ? (
        <SearchStart />
      ) : (
        // The results take the page's width, their tabs 16 px under the field and their advert
        // under the filters (board A08).
        <div className="flex flex-col gap-4">
          <SearchTop term={term} />
          <SearchBody term={term} />
        </div>
      )}
    </PageContainer>
  );
}
