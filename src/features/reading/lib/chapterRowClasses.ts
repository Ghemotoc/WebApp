/**
 * chapterRowClasses: the classes every chapter list of the new look shares (NEWLOOK-5a; kit
 * `.chl` on boards B01, B21 and B22), so the story page's chapters, a classic's parts and the
 * reader's Contents draw their rows alike.
 * Who uses it: StoryChapterRow, ClassicContentsList, MissingPartRows and ChapterContentsPlace. It calls nothing.
 */

/** A row: 12 px above and below, the line under it, 16 px between the parts (kit `.chl li`). */
export const chapterRowClass = 'flex items-center gap-4 border-b border-border py-3 text-ink';

/** The chapter to read next (kit `.chl li.cur`): the hero fill, 12 px round, semibold. */
export const currentChapterRowClass =
  'mt-2 -mx-3 flex items-center gap-4 rounded-field bg-hero p-3 font-semibold text-ink';

/**
 * The chapter being read, in the reader's Contents: the same row with a fill that also shows at
 * night, where the hero fill is as dark as the panel (S1-E21-11).
 */
export const currentContentsRowClass =
  'mt-2 -mx-3 flex items-center gap-4 rounded-field bg-row-current p-3 font-semibold text-ink';

/** A part that isn't in the library, or a fold of them (kit `.off`, `.miss`, `.chfold`). */
export const greyedChapterRowClass =
  'flex items-center gap-4 border-b border-border py-3 text-ink-muted';

/** The number column: 24 px, in the meta type (kit `.chl li .n`). */
export const chapterNumberClass = 'w-6 flex-none type-meta';

/** The right-hand part: meta type, never wrapping (kit `.chl li .r`). */
export const chapterRightClass =
  'inline-flex items-center gap-2 type-meta whitespace-nowrap text-ink-muted';
