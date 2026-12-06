/**
 * useChapterHistory: the chapter editor's History (NEWLOOK-7b, board D20): whether it is open,
 * the versions it lists, the one being compared with Now, and "Show this version only".
 *
 * Opening History lists the versions (newest first) and compares the newest with Now; picking
 * another row compares that one, and "Now" shows the text of now alone. Closing it forgets the
 * choice, so History opens on the newest version again.
 * Who calls it: ChapterEditorPage. What it calls: api/chapterHistory.ts (my_chapter_versions and
 * the version's own row). Restoring lives in useHistoryRestore, beside the editor's text.
 */
import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchChapterVersions,
  fetchChapterVersionText,
  type ChapterVersionSummary,
  type ChapterVersionText,
} from '../api/chapterHistory';

/** What the list has picked: a version's ID, "now" for the text of now, or null for the newest. */
type Choice = string | 'now' | null;

/** The query key of the list, so a restore can refresh it. */
export const chapterVersionsKey = (userId: string | null, chapterCode: string) => [
  'chapter-versions',
  userId,
  chapterCode,
];

/**
 * Works out which version is compared: the one picked, or the newest when nothing was picked.
 *
 * @returns the version, or null when Now is picked or there are no versions
 */
function chosenVersionOf(
  choice: Choice,
  versions: ChapterVersionSummary[],
): ChapterVersionSummary | null {
  if (choice === 'now') return null;
  if (choice === null) return versions[0] ?? null;
  return versions.find((version) => version.id === choice) ?? null;
}

/**
 * The chosen version's words and whether they are still on their way or failed.
 *
 * @returns chosenText (null until read), isTextLoading and hasTextFailed
 */
function textState(
  chosen: ChapterVersionSummary | null,
  query: { data: ChapterVersionText | null | undefined; isPending: boolean; isError: boolean },
) {
  return {
    chosenText: query.data ?? null,
    isTextLoading: chosen !== null && query.isPending,
    hasTextFailed: query.isError || query.data === null,
  };
}

/**
 * History's state.
 *
 * @param chapterCode - the chapter's code from the address
 * @returns isOpen, open, close; versions (with isLoading and hasFailed); chosen (the version
 *   compared with Now, or null for Now); choose; chosenText (its title and words once read);
 *   isShowingOnly and setShowingOnly
 */
export function useChapterHistory(chapterCode: string) {
  const { userId } = useSession();
  const [isOpen, setOpen] = useState(false);
  const [choice, setChoice] = useState<Choice>(null);
  const [isShowingOnly, setShowingOnly] = useState(false);
  // Step 1: the list, read fresh every time History opens.
  const versions = useQuery({
    queryKey: chapterVersionsKey(userId, chapterCode),
    enabled: isOpen && userId !== null,
    queryFn: async () => fetchChapterVersions(await requireClient(), chapterCode),
    staleTime: 0,
  });
  const listed = versions.data ?? [];
  const chosen = chosenVersionOf(choice, listed);
  // Step 2: the chosen version's words; a version never changes, so it is read once.
  const chosenText = useQuery({
    queryKey: ['chapter-version', userId, chosen?.id ?? null],
    enabled: isOpen && chosen !== null,
    queryFn: async () => fetchChapterVersionText(await requireClient(), chosen?.id ?? ''),
    staleTime: Infinity,
  });
  return {
    ...textState(chosen, chosenText),
    isOpen,
    open: () => setOpen(true),
    close: () => {
      setOpen(false);
      setChoice(null);
      setShowingOnly(false);
    },
    versions: listed,
    isLoading: versions.isPending && isOpen,
    hasFailed: versions.isError || versions.data === null,
    chosen,
    /** Picks a version by its ID, or "now" for the text of now. */
    choose: (next: string) => setChoice(next),
    isShowingOnly,
    setShowingOnly,
  };
}

/** Everything History's parts read. */
export type ChapterHistoryState = ReturnType<typeof useChapterHistory>;
