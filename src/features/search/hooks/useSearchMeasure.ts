/**
 * useSearchMeasure: counts each finished search once (SEARCH-2e).
 *
 * When the stories for a search have loaded, it adds the search to the database's daily totals
 * (count_search()) and sends the search_performed analytics event (off until analytics is set up,
 * docs/analytics-events.md). A search counts again only when its words or filters change, so
 * "Show more results", a re-render or a tab change don't count it twice.
 * Who calls it: SearchResults. What it calls next: api/searchMeasure.ts and trackEvent().
 */
import { useEffect, useRef } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { trackEvent } from '@/lib/analytics/track';

import { countSearch, resultSizeOf } from '../api/searchMeasure';

/** What the page knows about the search on screen. */
export interface FinishedSearch {
  /** Says which search this is (its words and filters); a new value counts a new search. */
  searchKey: string;
  /** How many stories it found, or null while they load. */
  storyCount: number | null;
  /** True while the page still waits on what the words mean or on a suggestion. */
  isSettling: boolean;
  /** The page shows corrected words instead of the typed ones (board A08c). */
  usedCorrection: boolean;
  /** Filters were read from the words (SEARCH-2c). */
  usedFilters: boolean;
  /** The stories were also found by meaning (SEARCH-2d). */
  usedMeaning: boolean;
}

/**
 * Sends one count and one event for a search, in the background.
 *
 * @param search - the finished search
 */
function measure(search: FinishedSearch & { storyCount: number }) {
  const resultSize = resultSizeOf(search.storyCount);
  // Step 1: the browser event, with the same three facts and the mode (never the words).
  trackEvent('search_performed', {
    result_size: resultSize,
    used_correction: search.usedCorrection ? 'yes' : 'no',
    used_filters: search.usedFilters ? 'yes' : 'no',
    mode: search.usedMeaning ? 'meaning' : 'words',
  });
  // Step 2: the database's daily totals; a failure only makes a total one smaller, so it is
  // logged and the reader isn't troubled with it.
  const counted = { resultSize, usedCorrection: search.usedCorrection };
  void requireClient()
    .then((client) => countSearch(client, { ...counted, usedFilters: search.usedFilters }))
    .catch((error: unknown) => console.warn('The search was not counted.', error));
}

/**
 * Counts the search on screen once it has finished.
 *
 * @param search - what the page knows about the search on screen
 */
export function useSearchMeasure(search: FinishedSearch) {
  const countedKey = useRef<string | null>(null);
  const { searchKey, storyCount, isSettling, usedCorrection, usedFilters, usedMeaning } = search;
  useEffect(() => {
    // Step 1: wait until the stories are in and nothing else will change what shows.
    if (isSettling || storyCount === null) return;
    // Step 2: once per search: the same words and filters never count twice.
    if (countedKey.current === searchKey) return;
    countedKey.current = searchKey;
    measure({ searchKey, storyCount, isSettling, usedCorrection, usedFilters, usedMeaning });
  }, [searchKey, storyCount, isSettling, usedCorrection, usedFilters, usedMeaning]);
}
