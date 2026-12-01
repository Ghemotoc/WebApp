/**
 * useStaffSearch: what Find anything shows for the words typed: the matching records, or the
 * recent records while the box is empty (story S1-E11-43; Recent from S1-E11-42).
 *
 * Who calls it: components/StaffSearchDialog.tsx.
 * What it calls: api/staffSearch.ts. The search waits until typing pauses for 250 ms, so one
 * word sends one request, and never runs under 2 characters (the database finds nothing then).
 */
import { useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchStaffRecentRecords,
  searchStaffRecords,
  type StaffRecentRecord,
  type StaffSearchRecord,
} from '../api/staffSearch';

import { requireStaffClient } from './requireStaffClient';

/** How long typing must pause before the search runs, in milliseconds. */
const TYPING_PAUSE_MS = 250;

/** The fewest characters worth searching (criterion 2). */
export const FEWEST_SEARCH_CHARACTERS = 2;

/** What the dialog needs to draw. */
export interface StaffSearchState {
  /** The words the results belong to (the typed words, once typing paused). */
  searchedFor: string;
  records: StaffSearchRecord[];
  recent: StaffRecentRecord[];
  isSearching: boolean;
  hasFailed: boolean;
}

/**
 * The typed words once typing has paused.
 *
 * @param query - the words as typed
 * @returns the same words, TYPING_PAUSE_MS after the last key
 */
function usePausedQuery(query: string): string {
  const [paused, setPaused] = useState(query);
  useEffect(() => {
    const timer = window.setTimeout(() => setPaused(query), TYPING_PAUSE_MS);
    return () => window.clearTimeout(timer);
  }, [query]);
  return paused;
}

/**
 * Searches as the person types.
 *
 * @param query - the words in the box
 * @param isOpen - whether the dialog is open (nothing is read while it is closed)
 * @returns the records, the recent list and the state of the request
 */
export function useStaffSearch(query: string, isOpen: boolean): StaffSearchState {
  const { userId } = useSession();
  const searchedFor = usePausedQuery(query.trim());
  const isLongEnough = searchedFor.length >= FEWEST_SEARCH_CHARACTERS;
  // Step 1: the matches, once there is enough to search.
  const search = useQuery({
    queryKey: ['staff-search', userId, searchedFor],
    enabled: isOpen && userId !== null && isLongEnough,
    queryFn: async () => searchStaffRecords(await requireStaffClient(), searchedFor),
  });
  // Step 2: the recent records, read again each time the dialog opens empty.
  const recent = useQuery({
    queryKey: ['staff-recent-records', userId],
    enabled: isOpen && userId !== null && query.trim() === '',
    staleTime: 0,
    queryFn: async () => fetchStaffRecentRecords(await requireStaffClient()),
  });
  return {
    searchedFor,
    records: isLongEnough ? (search.data ?? []) : [],
    recent: recent.data ?? [],
    isSearching: isLongEnough && search.isFetching,
    hasFailed: isLongEnough ? search.isError : recent.isError,
  };
}
