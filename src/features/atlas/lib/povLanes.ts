/**
 * povLanes: the point-of-view lanes' columns (story S1-E17-21): one per character who tells at
 * least one chapter, in the cast's order, then the Narrator when a chapter is told from outside
 * the story (bundle G10 ATLAS, part c2; board AtlasPov).
 *
 * Since the new look (board E30, NEWLOOK-8b) it also works out each voice's share of the book (the
 * bars), the act headings over the lanes and the longest run in one voice.
 * Who calls it: components/PovLanesView.tsx. What it calls: lib/pointOfView.ts.
 */
import type { StorylineChapter } from '../api/storyline';

import { narratorValue, pointOfViewValue } from './pointOfView';

/** One column of the lanes: a character, or the Narrator (id narratorValue, no name of its own). */
export interface LaneTeller {
  /** The character's ID, or narratorValue. */
  id: string;
  /** The character's name; null for the Narrator, whose name is interface text. */
  name: string | null;
}

/**
 * The characters that are a chapter's point of view.
 *
 * @param characters - the story's characters, in the cast's order
 * @param chapters - the chapters
 * @returns the characters with at least one chapter, in the same order
 */
export function povCharacters<Character extends { id: string }>(
  characters: Character[],
  chapters: StorylineChapter[],
): Character[] {
  const tellers = new Set(chapters.map((chapter) => chapter.povCharacterId));
  return characters.filter((character) => tellers.has(character.id));
}

/**
 * The lanes' columns: every character who tells a chapter, then the Narrator if they tell one.
 *
 * @param characters - the story's characters, in the cast's order
 * @param chapters - the chapters
 * @returns the columns, left to right
 */
export function laneTellers(
  characters: { id: string; name: string }[],
  chapters: StorylineChapter[],
): LaneTeller[] {
  const tellers: LaneTeller[] = povCharacters(characters, chapters).map((character) => ({
    id: character.id,
    name: character.name,
  }));
  if (chapters.some((chapter) => chapter.povIsNarrator)) {
    tellers.push({ id: narratorValue, name: null });
  }
  return tellers;
}

/**
 * Whether a column's teller tells a chapter.
 *
 * @param chapter - the chapter
 * @param tellerId - a character's ID, or narratorValue
 * @returns true when the chapter's mark goes in that column
 */
export function isToldBy(chapter: StorylineChapter, tellerId: string): boolean {
  return pointOfViewValue(chapter) === tellerId;
}

/** One voice's share of the telling (board E30's bars). */
export interface TellerShare {
  teller: LaneTeller;
  /** How many chapters it tells. */
  chapterCount: number;
  /** The words of those chapters together. */
  wordCount: number;
  /** Its share of every chapter in the book, from 0 to 100, for the bar's length. */
  percent: number;
}

/**
 * How the telling is shared: each voice's chapters, words and share of the book.
 *
 * @param tellers - the lanes' voices, top to bottom
 * @param chapters - every chapter, in book order
 * @returns one share per voice, in the same order
 */
export function tellerShares(tellers: LaneTeller[], chapters: StorylineChapter[]): TellerShare[] {
  return tellers.map((teller) => {
    const told = chapters.filter((chapter) => isToldBy(chapter, teller.id));
    const wordCount = told.reduce((total, chapter) => total + chapter.wordCount, 0);
    const percent = chapters.length === 0 ? 0 : (told.length / chapters.length) * 100;
    return { teller, chapterCount: told.length, wordCount, percent };
  });
}

/** A run of chapters side by side in one act, for the act headings over the lanes. */
export interface ActRun {
  /** The act, or null for "No act". */
  actId: string | null;
  /** How many chapters in a row sit in it. */
  length: number;
}

/**
 * The act headings over the lanes: each run of chapters in book order that share an act. An act
 * whose chapters are not side by side gets one heading per run, so a heading never spans a
 * chapter of another act.
 *
 * @param chapters - every chapter, in book order
 * @returns the runs, left to right
 */
export function actRuns(chapters: { actId: string | null }[]): ActRun[] {
  const runs: ActRun[] = [];
  for (const chapter of chapters) {
    const last = runs.at(-1);
    if (last !== undefined && last.actId === chapter.actId) last.length += 1;
    else runs.push({ actId: chapter.actId, length: 1 });
  }
  return runs;
}

/** The longest run of chapters in one voice: who, and where it starts and ends in book order. */
export interface VoiceRun {
  tellerId: string;
  /** The index of its first and last chapter in book order. */
  firstIndex: number;
  lastIndex: number;
}

/**
 * The longest run of chapters side by side in one voice, at least two long; of two runs as long,
 * the later one, which is where a reader feels it most (board E30: "Mara Rus, chapters 14 to
 * 16").
 *
 * @param chapters - every chapter, in book order
 * @returns the run, or null when no voice tells two chapters in a row
 */
export function longestVoiceRun(chapters: StorylineChapter[]): VoiceRun | null {
  // Each chapter's voice: a character's ID, narratorValue, or '' for nobody.
  const voices = chapters.map((chapter) => pointOfViewValue(chapter));
  let best: VoiceRun | null = null;
  let start = 0;
  for (let index = 1; index <= voices.length; index += 1) {
    // Step 1: a run ends where the voice changes, nobody tells the chapter, or the book ends.
    const voice = voices[start] ?? '';
    const continues = index < voices.length && voices[index] === voice;
    if (continues) continue;
    // Step 2: keep it when it is at least two long and no shorter than the best so far.
    const length = index - start;
    const bestLength = best === null ? 0 : best.lastIndex - best.firstIndex + 1;
    if (voice !== '' && length >= 2 && length >= bestLength) {
      best = { tellerId: voice, firstIndex: start, lastIndex: index - 1 };
    }
    start = index;
  }
  return best;
}
