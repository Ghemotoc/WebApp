/**
 * SearchResults: what a search found, under the search field (story S1-E5-04; user story 1.8,
 * board A08-SearchResults).
 *
 * Tabs, each with its count: Stories, Writers, Together and Spaces, as board A08 draws them: the
 * 36 px chips (ChoiceChips; the open one in Revolver with a tick, NEWLOOK-4c), 16 px under the
 * field. The open tab lives in the address (?in=), so Back and a shared link keep it. Stories: the filters column and the rows (SearchStoriesTab).
 * Writers: avatar, pen name, what they write and Follow. Together: threads and posts with their
 * forum. Spaces: the spaces whose name or description holds the term (search_spaces()). The
 * database leaves out what this reader may not see (ratings, age groups, classes, blocks,
 * moderation), so the page adds no rules; the filter column says ratings above the reader's age
 * never show.
 * A misspelt search (SEARCH-2a): when the words as typed find no story and the database knows a
 * close spelling that does, every tab shows the corrected search, with "Showing results for …"
 * and "Search for … instead" (board A08c); when they find stories, "Did you mean …?" sits above
 * them (board A08b). The address keeps the words as typed.
 * The stories are asked first (S1-E5-41): the writers and the filter's languages are heavy
 * questions for the database too, so they wait until the stories have answered, unless the reader
 * opened the Writers tab.
 * Each finished search is counted once, by size only (SEARCH-2e, useSearchMeasure()).
 * Who uses it: SearchPage. What it calls: useStoryList(), useSearchSuggestion(),
 * useFoundWritersList(), useForumSearch(), useFoundSpaces() and useSearchMeasure().
 */
import type { ReactNode } from 'react';
import { useSearchParams } from 'react-router';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { ChoiceChips } from '@/components/ui/ChoiceChips';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { useStoryList } from '@/features/discovery/hooks/useStoryList';
import { ForumSearchResultRow } from '@/features/forums/components/ForumSearchResultRow';
import { useForumSearch } from '@/features/forums/hooks/useForumSearch';
import { useFoundSpaces } from '@/features/spaces/hooks/useSpaces';
import { trackEvent } from '@/lib/analytics/track';

import { useFoundWritersList } from '../hooks/useSearchGroupList';
import { useSearchSuggestion } from '../hooks/useSearchSuggestion';
import { useSearchMeaning } from '../hooks/useSearchMeaning';
import { useSearchMeasure } from '../hooks/useSearchMeasure';
import { useSearchUnderstanding } from '../hooks/useSearchUnderstanding';
import {
  correctionFor,
  exactParam,
  paramsForSuggestion,
  paramsForTab,
  paramsKeepingTypedTerm,
  searchTabs,
  sortInUse,
  storiesRequest,
  tabFrom,
  type SearchTab,
} from '../lib/searchFilters';
import {
  applyUnderstanding,
  paramsForChange,
  paramsWithoutFilter,
  requestWithUnderstanding,
  termWithCorrectedWords,
  type AppliedSearch,
  type UnderstoodKind,
} from '../lib/searchUnderstanding';
import { useSearchTranslation } from '../registerSearchTranslations';

import type { SearchCorrectionInfo } from './SearchCorrectionLine';
import { SearchStoriesTab } from './SearchStoriesTab';
import { SpaceResultRow } from './SpaceResultRow';
import { WriterResultRow } from './WriterResultRow';

/** What a list of rows with "Show more results" needs. */
interface MoreRowsProps {
  label: string;
  hasMore: boolean;
  isLoadingMore: boolean;
  onMore: () => void;
  children: ReactNode;
  emptyText: string | null;
}

/**
 * Rows under a hairline, then "Show more results", or one line when there are none.
 *
 * @param props - the list's name, its rows and the "more" state
 * @returns the list block
 */
function MoreRows({ label, hasMore, isLoadingMore, onMore, children, emptyText }: MoreRowsProps) {
  const { t } = useSearchTranslation();
  if (emptyText !== null) return <p className="m-0 type-body text-ink-muted">{emptyText}</p>;
  return (
    <div className="flex flex-col gap-4">
      <ul aria-label={label} className="m-0 list-none border-t border-hairline p-0">
        {children}
      </ul>
      {hasMore && (
        <Button
          variant="secondary"
          className="self-center"
          disabled={isLoadingMore}
          onClick={onMore}
        >
          {t('stories.showMore')}
        </Button>
      )}
    </div>
  );
}

/** The Writers tab: one row each with Follow. */
function WritersTab({
  term,
  list,
}: {
  term: string;
  list: ReturnType<typeof useFoundWritersList>;
}) {
  const { t } = useSearchTranslation();
  if (list.loadFailed) return <Notice tone="error">{t('page.loadFailed')}</Notice>;
  if (!list.isLoaded) return null;
  return (
    <MoreRows
      label={t('tabs.writers')}
      hasMore={list.hasMore}
      isLoadingMore={list.isLoadingMore}
      onMore={list.loadMore}
      emptyText={list.items.length === 0 ? t('tabs.noneWriters', { term }) : null}
    >
      {list.items.map((writer) => (
        <WriterResultRow key={writer.handle} writer={writer} />
      ))}
    </MoreRows>
  );
}

/** The Together tab: threads and posts, each with its forum. */
function TogetherTab({ term, list }: { term: string; list: ReturnType<typeof useForumSearch> }) {
  const { t } = useSearchTranslation();
  if (list.loadFailed) return <Notice tone="error">{t('page.loadFailed')}</Notice>;
  if (list.results === null) return null;
  return (
    <MoreRows
      label={t('tabs.together')}
      hasMore={list.hasMore}
      isLoadingMore={list.isLoadingMore}
      onMore={list.showMore}
      emptyText={list.results.length === 0 ? t('tabs.noneTogether', { term }) : null}
    >
      {list.results.map((result) => (
        <ForumSearchResultRow
          key={`${result.threadNumber}-${result.postNumber}`}
          result={result}
          term={term}
        />
      ))}
    </MoreRows>
  );
}

/** The Spaces tab: one row per space found (user story 1.8, board A08). */
function SpacesTab({ term, list }: { term: string; list: ReturnType<typeof useFoundSpaces> }) {
  const { t } = useSearchTranslation();
  if (list.loadFailed) return <Notice tone="error">{t('page.loadFailed')}</Notice>;
  if (list.spaces === null) return null;
  return (
    <MoreRows
      label={t('tabs.spaces')}
      hasMore={list.hasMore}
      isLoadingMore={list.isLoadingMore}
      onMore={list.showMore}
      emptyText={list.spaces.length === 0 ? t('tabs.noneSpaces', { term }) : null}
    >
      {list.spaces.map((space) => (
        <SpaceResultRow key={space.id} space={space} />
      ))}
    </MoreRows>
  );
}

/** How many spaces a page of the Spaces tab holds, as many as the other tabs' rows. */
const spacesPageSize = 20;

/**
 * A tab's count: the total when the database gives one, the rows loaded so far with "+" while
 * more wait (Together pages without a total), or nothing while loading.
 *
 * @param total - the count, or null while loading
 * @param hasMore - whether more wait beyond the count
 * @returns the count as text
 */
function countText(total: number | null, hasMore = false): string {
  if (total === null) return '';
  return hasMore ? `${total}+` : String(total);
}

/**
 * Follows the four lists for one term, so every tab shows its count. The writers come after the
 * stories (S1-E5-41); Together and Spaces are light questions and start at once.
 *
 * @param term - the search term
 * @param shown - the search on screen, with its stories list
 * @param tab - the open tab
 * @returns the four lists, and whether the stories have answered (or failed)
 */
function useSearchTabs(term: string, shown: ShownSearch, tab: SearchTab) {
  const stories = useStoryList(shown.request, shown.isReady);
  // While the page settles, the words may still change, and the writers would be asked twice.
  const haveStoriesAnswered = !shown.isSettling && (stories.isLoaded || stories.loadFailed);
  // A reader who opened the Writers tab waits for the writers, not for the stories.
  const writers = useFoundWritersList(term, haveStoriesAnswered || tab === 'writers');
  const together = useForumSearch({ term, forumSlug: null, authorHandle: null });
  const spaces = useFoundSpaces(term, spacesPageSize);
  return { stories, writers, together, spaces, haveStoriesAnswered };
}

/** What the page searches for and what it says about it. */
interface ShownSearch {
  /** The words every tab searches for: the typed ones, the corrected ones (board A08c), or the
   * ones left once filters are read from them (SEARCH-2c). */
  term: string;
  /** The stories list for those words, with the address's filters and the ones read. */
  request: ListRequest;
  /** The same list with the address's filters only, so a change keeps the read ones as chips. */
  baseRequest: ListRequest;
  correction: SearchCorrectionInfo | null;
  /** The filters read from the words, or null when none applies (SEARCH-2c). */
  applied: AppliedSearch | null;
  /** True while the page still waits on what the words mean or on a suggestion: nothing shows. */
  isSettling: boolean;
  /** False while the stories wait for the words' meaning (SEARCH-2d). */
  isReady: boolean;
}

/**
 * The words to search for and their stories list, once the filters named in plain words are read
 * (SEARCH-2c, board A08b).
 *
 * @param term - the words as typed, from the address
 * @param params - the address's query string
 * @returns the applied search (or null), the words, the list, whether it is known yet and
 *   whether the words' meaning is (SEARCH-2d)
 */
function useUnderstoodSearch(term: string, params: URLSearchParams) {
  const isExact = params.get(exactParam) === '1';
  const { understanding, isKnown } = useSearchUnderstanding(term, !isExact);
  const applied = applyUnderstanding(understanding, params);
  const words = applied === null ? term : applied.words;
  const baseRequest = storiesRequest(words, params);
  const filtered = applied === null ? baseRequest : requestWithUnderstanding(baseRequest, applied);
  // SEARCH-2d: with Best match, the words' meaning finds stories worded differently too.
  const meaning = useSearchMeaning(words, sortInUse(filtered) === 'relevance');
  const request = { ...filtered, queryMeaning: meaning.queryMeaning };
  return { applied, words, baseRequest, request, isKnown, isMeaningKnown: meaning.isKnown };
}

/**
 * Decides which words the tabs search for. First the filters the words name (SEARCH-2c), then the
 * typed search's stories; when they find nothing and a suggestion is known, the corrected words
 * take their place (SEARCH-2a).
 *
 * @param term - the words as typed, from the address
 * @param params - the address's query string
 * @returns the words, their stories list and what to show about them
 */
function useShownSearch(term: string, params: URLSearchParams): ShownSearch {
  // Step 1: the filters read from the words, and the stories for the words left.
  const understood = useUnderstoodSearch(term, params);
  const { applied, words, baseRequest, request: typedRequest } = understood;
  const isReady = understood.isMeaningKnown;
  const typedStories = useStoryList(typedRequest, isReady);
  const { suggestion, isKnown } = useSearchSuggestion(words);
  // Step 2: whether to correct, and how. Until the suggestion is known, an empty result waits,
  // so "No stories match" doesn't flash before the corrected results.
  const isUnderstood = understood.isKnown && isReady;
  const isSettling = !isUnderstood || (typedStories.total === 0 && !isKnown);
  const shown = { term: words, request: typedRequest, baseRequest, applied, isSettling, isReady };
  const kind = correctionFor({ suggestion, typedTotal: typedStories.total, params });
  if (kind === null || suggestion === null) return { ...shown, correction: null };
  // Step 3: the corrected words go back in place of the typed ones, filters' words kept.
  const correctedTerm = applied === null ? suggestion : termWithCorrectedWords(applied, suggestion);
  const correction: SearchCorrectionInfo = {
    kind,
    typed: words,
    suggestion,
    typedAddress: `/search?${paramsKeepingTypedTerm(params).toString()}`,
    suggestionAddress: `/search?${paramsForSuggestion(params, correctedTerm).toString()}`,
  };
  // Step 4: "Did you mean" leaves the typed search on screen; a replacement searches anew.
  if (kind === 'offer') return { ...shown, correction, isSettling: !isUnderstood };
  // The meaning was the typed words'; the corrected words search by words alone.
  const request = { ...typedRequest, key: suggestion, queryMeaning: null };
  return { ...shown, term: suggestion, request, correction, isSettling: false };
}

/**
 * Counts the search on screen once its stories are in (SEARCH-2e): the size of the result and
 * whether a correction, filters read from the words or meaning were used. Never the words.
 *
 * @param shown - the search on screen
 * @param storyCount - how many stories it found, or null while they load
 */
function useMeasureShownSearch(shown: ShownSearch, storyCount: number | null) {
  const usedMeaning = typeof shown.request.queryMeaning === 'string';
  // The meaning arrives after the words, so it stays out of the key: one search, one count.
  const searchKey = JSON.stringify({ ...shown.request, queryMeaning: null });
  useSearchMeasure({
    searchKey,
    storyCount,
    isSettling: shown.isSettling,
    usedCorrection: shown.correction?.kind === 'replace',
    usedFilters: shown.applied !== null,
    usedMeaning,
  });
}

/**
 * Renders the tabs and the open one.
 *
 * @param props.term - the search term from the address
 * @returns the results block
 */
export function SearchResults({ term }: { term: string }) {
  const { t } = useSearchTranslation();
  const [params, setParams] = useSearchParams();
  const tab = tabFrom(params);
  const shown = useShownSearch(term, params);
  // SEARCH-2c: when every word was a filter, the other tabs still search for the words as typed.
  const peopleTerm = shown.term.trim() === '' ? term : shown.term;
  const lists = useSearchTabs(peopleTerm, shown, tab);
  useMeasureShownSearch(shown, lists.stories.total);
  const counts: Record<SearchTab, string> = {
    stories: countText(lists.stories.total),
    writers: countText(lists.writers.total),
    together: countText(lists.together.results?.length ?? null, lists.together.hasMore),
    spaces: countText(lists.spaces.total),
  };
  // A new filter or tab rewrites the address in place: no history entry per click. The address
  // keeps the words as typed, and "Search for … instead" if the reader chose it.
  const isExact = params.get(exactParam) === '1';
  const changeStories = (next: ListRequest) => {
    const change = { next, shown: shown.request, base: shown.baseRequest, applied: shown.applied };
    setParams(paramsForChange({ ...change, term, tab, isExact, params }), { replace: true });
  };
  const removeFilter = (kind: UnderstoodKind) => {
    // SEARCH-2e: which kind of filter was taken off tells staff where the reading goes wrong.
    trackEvent('search_filter_removed', { kind });
    setParams(paramsWithoutFilter(params, kind), { replace: true });
  };
  const chooseTab = (next: SearchTab) => setParams(paramsForTab(params, next), { replace: true });
  return (
    <div className="flex flex-col gap-12">
      {/* Board A08: the tabs are the chips the page showed before the search, with their counts. */}
      <ChoiceChips
        label={t('tabs.label')}
        options={searchTabs.map((value) => ({
          value,
          label: `${t(`tabs.${value}`)} ${counts[value]}`.trim(),
        }))}
        value={tab}
        onChange={(picked) => {
          const chosen = searchTabs.find((each) => each === picked);
          if (chosen !== undefined) chooseTab(chosen);
        }}
      />
      {tab === 'stories' && (
        <SearchStoriesTab
          term={shown.term}
          request={shown.request}
          list={lists.stories}
          haveStoriesAnswered={lists.haveStoriesAnswered}
          correction={shown.correction}
          isSettling={shown.isSettling}
          understood={shown.applied?.filters ?? []}
          onRemoveFilter={removeFilter}
          onChange={changeStories}
        />
      )}
      {tab === 'writers' && <WritersTab term={peopleTerm} list={lists.writers} />}
      {tab === 'together' && <TogetherTab term={peopleTerm} list={lists.together} />}
      {tab === 'spaces' && <SpacesTab term={peopleTerm} list={lists.spaces} />}
    </div>
  );
}
