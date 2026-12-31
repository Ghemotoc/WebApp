/**
 * SearchStoriesTab: the Stories tab of the search results (user story 1.8, board
 * A08-SearchResults).
 *
 * From 1024 px: "Filter and sort" in a column on the left with the one advert box under it
 * (Robert, 20 Nov 2026, 17:42), and the stories on the right: "48 stories for “salt”" with
 * "Sorted by best match", one row per story, then "Show more results". Below 1024 px:
 * "Filter and sort · 1" opens the same fields in a sheet, with the number of filters on.
 * No banner sits between results (Robert, 20 Nov 2026, 17:43). With nothing found: "No stories
 * match “salt”" ("… with these filters" when any is on, S1-E5-16), three suggestions and Clear
 * filters. A misspelt search (SEARCH-2a) adds
 * "Did you mean …?" or the "Showing results for …" box above the heading (SearchCorrectionLine).
 * A search in plain words (SEARCH-2c, board A08b) puts the filters it named above them, as chips
 * the reader can take off (SearchUnderstoodChips), and the heading drops the words: "3 stories".
 * Who uses it: SearchResults. What it calls: useStoryList() (the 'search' list, so ratings,
 * blocks and moderation stay in the database) and SearchFilterFields.
 */
import { useId, useState } from 'react';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { Sheet } from '@/components/ui/Sheet';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import type { useStoryList } from '@/features/discovery/hooks/useStoryList';

import { filtersOn, searchSorts, sortInUse, withoutFilters } from '../lib/searchFilters';
import type { UnderstoodFilter, UnderstoodKind } from '../lib/searchUnderstanding';
import { useSearchTranslation } from '../registerSearchTranslations';

import { SearchCorrectionLine, type SearchCorrectionInfo } from './SearchCorrectionLine';
import { SearchFilterFields } from './SearchFilterFields';
import { SearchUnderstoodChips } from './SearchUnderstoodChips';
import { StoryResultRow } from './StoryResultRow';

/** What the tab needs. */
export interface SearchStoriesTabProps {
  term: string;
  request: ListRequest;
  list: ReturnType<typeof useStoryList>;
  /** True once the stories are in or have failed: the smaller questions come after (S1-E5-41). */
  haveStoriesAnswered: boolean;
  /** What to say about a misspelt search, or null (SEARCH-2a). */
  correction: SearchCorrectionInfo | null;
  /** True while an empty result waits for the suggestion: nothing shows yet. */
  isSettling: boolean;
  /** The filters read from the words (SEARCH-2c); empty when none. */
  understood: readonly UnderstoodFilter[];
  /** Takes one read filter off. */
  onRemoveFilter: (kind: UnderstoodKind) => void;
  onChange: (next: ListRequest) => void;
}

/**
 * "Filter and sort · 1" and its sheet, below 1024 px.
 *
 * @param props - the list and how to change it
 * @returns the button and the sheet
 */
function FilterSheet({
  request,
  onChange,
  haveStoriesAnswered,
}: Pick<SearchStoriesTabProps, 'request' | 'onChange' | 'haveStoriesAnswered'>) {
  const { t } = useSearchTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const count = filtersOn(request);
  return (
    <div className="min-[1024px]:hidden">
      <Button variant="secondary" aria-haspopup="dialog" onClick={() => setIsOpen(true)}>
        {count > 0 ? t('filters.titleWithCount', { count }) : t('filters.title')}
      </Button>
      <Sheet isOpen={isOpen} onClose={() => setIsOpen(false)} title={t('filters.title')}>
        <SearchFilterFields
          request={request}
          onChange={onChange}
          haveStoriesAnswered={haveStoriesAnswered}
        />
        <ButtonRow>
          <Button variant="primary" onClick={() => setIsOpen(false)}>
            {t('filters.done')}
          </Button>
        </ButtonRow>
      </Sheet>
    </div>
  );
}

/**
 * "No stories match …", three suggestions and Clear filters when any is on; "Did you mean …?" above
 * them when the reader kept a misspelt search as typed.
 *
 * @param props - the term, the list and how to change it
 * @returns the empty state
 */
function NoStories({
  term,
  request,
  correction,
  understood,
  onRemoveFilter,
  onChange,
}: Omit<SearchStoriesTabProps, 'list' | 'isSettling' | 'haveStoriesAnswered'>) {
  const { t } = useSearchTranslation();
  // S1-E5-16: with a filter on, stories for the words may well exist, so the line says that the
  // filters are part of the reason. Filters read from the words have their own line (SEARCH-2c).
  const hasFilters = filtersOn(request) > 0;
  const emptyLine = hasFilters
    ? t('stories.noneWithFilters', { term })
    : t('stories.none', { term });
  return (
    <div className="flex flex-col gap-4 border-t border-hairline pt-6">
      <SearchUnderstoodChips filters={understood} onRemove={onRemoveFilter} />
      {/* After "Search for … instead", the suggestion still stands above (SEARCH-2a). */}
      <SearchCorrectionLine correction={correction} />
      <h3 className="m-0 type-subheading text-ink-heading">
        {understood.length > 0 ? t('stories.noneFiltered') : emptyLine}
      </h3>
      <ul className="m-0 flex list-disc flex-col gap-2 pl-6 type-body text-ink-muted">
        <li>{t('stories.tipSpelling')}</li>
        <li>{t('stories.tipFewer')}</li>
        <li>{t('stories.tipTag')}</li>
      </ul>
      {hasFilters && (
        <Button
          variant="secondary"
          className="self-start"
          onClick={() => onChange(withoutFilters(request))}
        >
          {t('filters.clear')}
        </Button>
      )}
    </div>
  );
}

/**
 * The sort as a drop-down at the right of the results' heading (board A08: "Best match"), the
 * same setting as the Sort by radios in the filter column, so changing one moves the other.
 *
 * @param props.request - the search's list
 * @param props.onChange - applies the new sort
 * @returns the drop-down
 */
function SortSelect({ request, onChange }: Pick<SearchStoriesTabProps, 'request' | 'onChange'>) {
  const { t } = useSearchTranslation();
  const id = useId();
  return (
    <Select
      id={id}
      label={t('filters.sortBy')}
      options={searchSorts.map((sort) => ({ value: sort, label: t(`filters.sort.${sort}`) }))}
      value={sortInUse(request)}
      onChange={(sort) => {
        const sortOrder = searchSorts.find((choice) => choice === sort) ?? null;
        onChange({ ...request, sortOrder });
      }}
    />
  );
}

/**
 * The heading, the rows and "Show more results".
 *
 * @param props - the term, the list and how to change it
 * @returns the results column
 */
function StoryRows(props: SearchStoriesTabProps) {
  const { term, request, list, correction, understood, onChange } = props;
  const { t } = useSearchTranslation();
  const headingId = useId();
  if (list.loadFailed) return <Notice tone="error">{t('page.loadFailed')}</Notice>;
  if (!list.isLoaded || list.total === null || props.isSettling) return null;
  if (list.total === 0) return <NoStories {...props} />;
  const covers = designsForRow(list.stories);
  // SEARCH-2c: once filters are read from the words, the heading counts without the words.
  const heading =
    understood.length > 0
      ? t('stories.headingFiltered', { count: list.total })
      : t('stories.heading', { count: list.total, term });
  return (
    <div className="flex flex-col gap-4">
      <SearchUnderstoodChips filters={understood} onRemove={props.onRemoveFilter} />
      <SearchCorrectionLine correction={correction} />
      <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2 pb-4">
        <h2 id={headingId} aria-live="polite" className="m-0 type-h2 text-ink-heading">
          {heading}
        </h2>
        <SortSelect request={request} onChange={onChange} />
      </div>
      <ul aria-labelledby={headingId} className="m-0 list-none border-t border-border p-0">
        {list.stories.map((story, index) => (
          <StoryResultRow
            key={story.slug}
            term={term}
            story={story}
            cover={covers[index] ?? resolveCoverChoice(story)}
          />
        ))}
      </ul>
      {list.hasMore && (
        <Button
          variant="secondary"
          className="mt-4 self-center"
          disabled={list.isLoadingMore}
          onClick={list.loadMore}
        >
          {t('stories.showMore')}
        </Button>
      )}
    </div>
  );
}

/**
 * Renders the tab.
 *
 * @param props - the term, the list with its filters, its stories and how to change it
 * @returns the filters column and the results
 */
export function SearchStoriesTab(props: SearchStoriesTabProps) {
  const { t } = useSearchTranslation();
  return (
    <div className="grid gap-8 min-[1024px]:grid-cols-[280px_minmax(0,1fr)] min-[1024px]:items-start min-[1024px]:gap-12">
      <aside
        aria-labelledby="search-filters-heading"
        className="flex flex-col gap-8 max-[1023px]:hidden"
      >
        <h2 id="search-filters-heading" className="m-0 type-subheading text-ink-heading">
          {t('filters.title')}
        </h2>
        <SearchFilterFields
          request={props.request}
          onChange={props.onChange}
          haveStoriesAnswered={props.haveStoriesAnswered}
        />
        {/* The one advert box, under the filters (Robert, 20 Nov 2026, 17:42). */}
        <PageAdSlot pageKey="search" position={2} isSpaceReserved={false} />
      </aside>
      <div className="flex min-w-0 flex-col gap-6">
        <FilterSheet
          request={props.request}
          onChange={props.onChange}
          haveStoriesAnswered={props.haveStoriesAnswered}
        />
        <StoryRows {...props} />
      </div>
    </div>
  );
}
