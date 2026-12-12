/**
 * usePoemSettings: a poem's Line numbers switch and its own Rating in the editor's "This poem" box
 * (board D15-EditorPoem, NEWLOOK-7b).
 *
 * Like the Alignment (usePoemAlignment), each change shows at once and is saved in the background;
 * if the save fails it goes back and says so, so the writer never believes readers see line
 * numbers, or that a poem is hidden from younger readers, when it isn't.
 * The rating is kept as the poem's own rating, or null for "Same as the book": the database stores
 * a rating equal to the book's as null, so the poem follows the book if the book is raised later.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: setChapterLineNumbers() →
 * set_chapter_line_numbers() and setChapterRating() → set_chapter_rating().
 */
import { useMutation } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { StoryRating } from '@/schemas/story';

import { setChapterLineNumbers, setChapterRating, type MyChapter } from '../api/chapters';

/** What the panel needs. */
export interface PoemSettingsState {
  /** True when readers see the line numbers. */
  showLineNumbers: boolean;
  changeLineNumbers: (isOn: boolean) => void;
  /** The poem's own rating, or null for the book's. */
  ownRating: StoryRating | null;
  /**
   * A new rating. Pass the book's own rating for "Same as the book".
   *
   * @param rating - the rating picked
   * @param bookRating - the book's rating, so "the same" is kept as null
   */
  changeRating: (rating: StoryRating, bookRating: StoryRating) => void;
  isSaving: boolean;
  /** Which save last failed, so the box can say so; null when none did. */
  failed: 'lineNumbers' | 'rating' | null;
}

/**
 * The Line numbers switch: shown at once, saved after, put back if the save fails.
 *
 * @param chapter - the chapter being edited
 * @returns the switch's value, its change and the save
 */
function useLineNumbers(chapter: MyChapter) {
  const [showLineNumbers, setShowLineNumbers] = useState(chapter.showLineNumbers);
  const saving = useMutation({
    mutationFn: async (isOn: boolean) => {
      const outcome = await setChapterLineNumbers(await requireClient(), chapter.code, isOn);
      if (outcome !== 'ok') throw new Error('The chapter could not be found.');
    },
  });
  /** A change: shown at once, saved after; put back if the save fails. */
  function change(isOn: boolean) {
    // A second change while the first saves would race it.
    if (saving.isPending || isOn === showLineNumbers) return;
    const before = showLineNumbers;
    setShowLineNumbers(isOn);
    saving.mutate(isOn, { onError: () => setShowLineNumbers(before) });
  }
  return { showLineNumbers, change, saving };
}

/**
 * The Rating drop-down: shown at once, saved after, put back if the save fails.
 *
 * @param chapter - the chapter being edited
 * @returns the poem's own rating, its change and the save
 */
function useOwnRating(chapter: MyChapter) {
  const [ownRating, setOwnRating] = useState(chapter.ownRating);
  const saving = useMutation({
    mutationFn: async (rating: StoryRating) => {
      const outcome = await setChapterRating(await requireClient(), chapter.code, rating);
      if (outcome !== 'ok') throw new Error(`The rating was refused: ${outcome}.`);
    },
  });
  /** A change: the book's own rating is kept as null ("Same as the book"), as the database does. */
  function change(rating: StoryRating, bookRating: StoryRating) {
    const next = rating === bookRating ? null : rating;
    if (saving.isPending || next === ownRating) return;
    const before = ownRating;
    setOwnRating(next);
    saving.mutate(rating, { onError: () => setOwnRating(before) });
  }
  return { ownRating, change, saving };
}

/**
 * Starts both settings from the chapter as loaded.
 *
 * @param chapter - the chapter being edited
 * @returns the two settings, their changes, isSaving and which save failed
 */
export function usePoemSettings(chapter: MyChapter): PoemSettingsState {
  const lineNumbers = useLineNumbers(chapter);
  const rating = useOwnRating(chapter);
  // Which save failed, the switch first; a later save of the same setting clears it.
  let failed: PoemSettingsState['failed'] = null;
  if (rating.saving.isError) failed = 'rating';
  if (lineNumbers.saving.isError) failed = 'lineNumbers';
  return {
    showLineNumbers: lineNumbers.showLineNumbers,
    changeLineNumbers: lineNumbers.change,
    ownRating: rating.ownRating,
    changeRating: rating.change,
    isSaving: lineNumbers.saving.isPending || rating.saving.isPending,
    failed,
  };
}
