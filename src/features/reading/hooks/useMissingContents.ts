/**
 * useMissingContents: the state of a classic's contents with its missing parts (boards B21 and
 * B22): whether "Show missing parts" is on (on by default), which folded runs the reader opened,
 * and how many parts are loaded (60 at a time).
 *
 * Who uses it: ClassicContentsList (story page) and ChapterContentsPlace (reader's Contents).
 * What it calls: lib/missingParts.ts for the rows.
 */
import { useMemo, useState } from 'react';

import type { MissingPart } from '../api/missingParts';
import {
  chaptersOnly,
  contentsEntries,
  firstParts,
  partsPerLoad,
  type ContentsEntry,
} from '../lib/missingParts';

/** What the hook gives the list. */
export interface MissingContents<Chapter> {
  /** The rows to draw, opened runs listed one by one. */
  rows: ContentsEntry<Chapter>[];
  /** How many parts the drawn rows cover, and how many the work has. */
  partsShown: number;
  partCount: number;
  /** How many parts are in the library. */
  chapterCount: number;
  isShowingMissing: boolean;
  toggleMissing: () => void;
  openRun: (key: string) => void;
  /** True while more parts wait behind "Show the next 60". */
  hasMore: boolean;
  showNext: () => void;
}

/**
 * Lists the parts of an opened run one by one; leaves every other row as it is.
 *
 * @param entries - the rows
 * @param openKeys - the runs the reader opened
 * @returns the rows with those runs opened
 */
function openRuns<Chapter>(
  entries: ContentsEntry<Chapter>[],
  openKeys: ReadonlySet<string>,
): ContentsEntry<Chapter>[] {
  return entries.flatMap((entry): ContentsEntry<Chapter>[] => {
    if (entry.type !== 'missingRun' || !openKeys.has(entry.key)) return [entry];
    return entry.titles.map((title, index) => ({
      type: 'missing',
      key: `part-${entry.firstPartNumber + index}`,
      title,
      partNumber: entry.firstPartNumber + index,
    }));
  });
}

/**
 * Holds the list's state and works out its rows.
 *
 * @param chapters - the readable chapters, in order
 * @param positionOf - a chapter's position in the story
 * @param missing - the missing parts, in the work's order
 * @returns the rows and the controls
 */
export function useMissingContents<Chapter>(
  chapters: Chapter[],
  positionOf: (chapter: Chapter) => number,
  missing: MissingPart[],
): MissingContents<Chapter> {
  const [isShowingMissing, setShowingMissing] = useState(true);
  const [openKeys, setOpenKeys] = useState<ReadonlySet<string>>(new Set());
  const [partLimit, setPartLimit] = useState(partsPerLoad);
  // Step 1: every row in the work's order (the chapters only, with the switch off).
  const all = useMemo(
    () => contentsEntries({ chapters, positionOf, missing }),
    [chapters, positionOf, missing],
  );
  const listed = isShowingMissing ? openRuns(all, openKeys) : chaptersOnly(all);
  // Step 2: the first pages; parts are counted the same way with the switch on or off.
  const { shown, partsShown } = firstParts(listed, partLimit);
  const partCount = isShowingMissing ? chapters.length + missing.length : chapters.length;
  return {
    rows: shown,
    partsShown,
    partCount,
    chapterCount: chapters.length,
    isShowingMissing,
    toggleMissing: () => setShowingMissing((isOn) => !isOn),
    openRun: (key) => setOpenKeys((keys) => new Set([...keys, key])),
    hasMore: partsShown < partCount,
    showNext: () => setPartLimit((limit) => limit + partsPerLoad),
  };
}
