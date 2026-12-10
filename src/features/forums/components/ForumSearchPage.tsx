/**
 * ForumSearchPage: the forum search's results, at /forums/search?q=…&forum=…&author=…&sort=…
 * (bundle FORUMS-1, part f; story S1-E8-10; board F02 of the website new look, NEWLOOK-9b).
 *
 * Who shows it: the router; the search field on Together, a forum or a space leads here. Anyone
 * can search, signed out included.
 * What it shows, as board F02 draws it (kit .hm, .fores, .thmore):
 * - the breadcrumb, "Search the forums" in 48/52, then the field with the words searched and
 *   Search as the page's one main button;
 * - "48 results for “prologue”" with the order's line under it, then the threads and posts found,
 *   each with its meta line first, its title and the start of its words, the words searched
 *   marked in yellow; "Show more results" with "6 of 48 results" beside it; the banner after
 *   the results, never between them;
 * - from 1200 px "Narrow it down" in a 400 px side column (ForumSearchFilters): Forum, Author and
 *   Sort, which apply at once. Under 1200 px the box follows the field, before the results.
 * The database leaves out removed posts, class spaces and spaces the reader can't read, and people
 * the reader blocks or who block them (criterion 2), and matches without diacritics and with
 * Romanian stemming.
 * What it calls: useForumSearch → search_forum_posts(); ForumSearchForm, ForumSearchFilters,
 * ForumSearchResultRow and PageAdSlot.
 */
import { useSearchParams } from 'react-router';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import type { ForumSearchSort } from '../api/forumSearch';
import { useForumSearch } from '../hooks/useForumSearch';
import { forumSearchFromAddress } from '../lib/forumSearchAddress';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumBreadcrumb } from './ForumBreadcrumb';
import { ForumSearchFilters } from './ForumSearchFilters';
import { ForumSearchForm } from './ForumSearchForm';
import { ForumSearchResultRow } from './ForumSearchResultRow';

/** useForumSearch()'s answer. */
type SearchAnswer = ReturnType<typeof useForumSearch>;

/**
 * "Show more results" and "6 of 48 results" beside it (kit .thmore).
 *
 * @returns the row, or nothing when every result shows
 */
function ShowMoreRow({ search }: { search: SearchAnswer }) {
  const { t } = useForumsTranslation();
  const shown = search.results?.length ?? 0;
  if (!search.hasMore) return null;
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
      <Button variant="secondary" onClick={search.showMore} disabled={search.isLoadingMore}>
        {t('search.showMore')}
      </Button>
      {search.total !== null && (
        <p className="m-0 type-meta">{t('search.shownOf', { count: search.total, shown })}</p>
      )}
    </div>
  );
}

/**
 * The results, or what to say instead.
 *
 * @param props.search - useForumSearch()'s answer
 * @param props.term - the term searched, for "Nothing matches" and "48 results for …"
 * @param props.sort - the order, which the line under the heading names
 * @returns the list, a note or nothing while loading
 */
function SearchResults({
  search,
  term,
  sort,
}: {
  search: SearchAnswer;
  term: string;
  sort: ForumSearchSort;
}) {
  const { t } = useForumsTranslation();
  if (!search.isSearching)
    return <p className="m-0 type-body text-ink-muted">{t('search.tooShort')}</p>;
  if (search.loadFailed) return <Notice tone="error">{t('search.loadFailed')}</Notice>;
  if (search.results === null) return null;
  if (search.results.length === 0)
    return (
      <p className="m-0 type-body text-ink-muted">{t('search.none', { term: term.trim() })}</p>
    );
  return (
    <section aria-labelledby="forum-results-heading" className="flex flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="forum-results-heading" className="m-0 type-heading">
          {t('search.resultsFor', {
            count: search.total ?? search.results.length,
            term: term.trim(),
          })}
        </h2>
        <p className="m-0 type-meta">{t(`search.orderNote.${sort}`)}</p>
      </div>
      <ol className="m-0 list-none border-b border-hairline p-0">
        {search.results.map((result) => (
          <ForumSearchResultRow
            key={`${result.threadNumber}-${result.postNumber}`}
            result={result}
            term={term}
          />
        ))}
      </ol>
      <ShowMoreRow search={search} />
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the form, the filters and the results
 */
export function ForumSearchPage() {
  const { t } = useForumsTranslation();
  const [parameters] = useSearchParams();
  const query = forumSearchFromAddress(parameters);
  const search = useForumSearch(query);
  return (
    <PageContainer className="pt-10 pb-12">
      {/* One grid, three parts. From 1200 px the choices take the 400 px column beside both
          rows; the second row is flexible, so a tall box never pushes the results down. Under
          1200 px they stack in the board's phone order: field, choices, results. */}
      <div className="grid items-start gap-x-12 gap-y-10 min-[1200px]:grid-cols-[minmax(0,1fr)_400px] min-[1200px]:grid-rows-[auto_1fr]">
        <div className="flex min-w-0 flex-col gap-10 min-[1200px]:col-start-1 min-[1200px]:row-start-1">
          <header className="flex flex-col items-start gap-3">
            <ForumBreadcrumb path={[]} current={t('search.title')} />
            <h1 className="m-0 type-display">{t('search.title')}</h1>
          </header>
          {/* A new address (a new search) starts the form afresh from it. */}
          <div className="max-w-[720px]">
            <ForumSearchForm key={parameters.toString()} initial={query} isMainButton />
          </div>
        </div>
        <aside className="min-w-0 min-[1200px]:col-start-2 min-[1200px]:row-span-2 min-[1200px]:row-start-1">
          <ForumSearchFilters query={query} />
        </aside>
        <div className="flex min-w-0 flex-col gap-10 min-[1200px]:col-start-1 min-[1200px]:row-start-2">
          <SearchResults search={search} term={query.term} sort={query.sort ?? 'best'} />
          {/* Board F02: a banner after the results (slot forum_search_wide; staff turn it off or
              book it in Sponsors › Placements). */}
          <PageAdSlot pageKey="forum_search" position={1} className="flex justify-center" />
        </div>
      </div>
    </PageContainer>
  );
}
