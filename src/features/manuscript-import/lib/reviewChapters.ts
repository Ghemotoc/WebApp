/**
 * The chapters on the review page and what a writer can do with them before anything is saved:
 * rename, join, leave out and put back (story S1-E3-31, board D25). Splitting is in
 * splitChapter.ts.
 *
 * Plain functions over a list, so every change gives a new list and the page just draws it.
 * Who calls it: hooks/useReview.ts. What it calls: editorDocumentToMarkdown, for the text that is
 * saved and its length.
 */
import { countWords } from '@/features/story-languages/lib/paragraphs';
import { editorDocumentToMarkdown, type EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { MAXIMUM_CHAPTER_CHARACTERS } from '@/schemas/chapter';

/** How many characters of a chapter's first words the list shows. */
const FIRST_WORDS_LENGTH = 90;

/** One chapter on the review page. */
export interface ReviewChapter {
  /** Made here once and sent with the chapter, so a second try of a save never makes a double. */
  id: string;
  /** '' shows as "Chapter 8", the chapter's place in the list. */
  title: string;
  blocks: EditorNode[];
  /** The Markdown that is saved. */
  body: string;
  words: number;
  firstWords: string;
  isLeftOut: boolean;
}

/**
 * The words of a block, without its formatting.
 *
 * @param node - a block or a piece of text
 * @returns its text
 */
export function textOfNode(node: EditorNode): string {
  if (node.type === 'text') return node.text ?? '';
  if (node.type === 'hardBreak') return ' ';
  const isInline = node.type === 'paragraph' || node.type === 'heading';
  return (node.content ?? []).map(textOfNode).join(isInline ? '' : ' ');
}

/**
 * The start of a text, cut after a whole word.
 *
 * @param text - the text
 * @returns at most about 90 characters, with "…" when something was cut
 */
export function firstWordsOf(text: string): string {
  const letters = Array.from(text.replace(/\s+/g, ' ').trim());
  if (letters.length <= FIRST_WORDS_LENGTH) return letters.join('');
  const start = letters.slice(0, FIRST_WORDS_LENGTH).join('');
  // Languages without spaces, such as Japanese, are cut after any letter.
  const lastSpace = start.lastIndexOf(' ');
  const wholeWords = lastSpace > 0 ? start.slice(0, lastSpace) : start;
  // "here.…" looks like a slip, so a full stop or comma at the cut goes.
  return `${wholeWords.replace(/[.,;:…。、]+$/, '')}…`;
}

/**
 * Makes a chapter for the review page and measures it.
 *
 * @param title - its title, or ''
 * @param blocks - its text
 * @returns the chapter, with a new ID
 */
export function makeReviewChapter(title: string, blocks: EditorNode[]): ReviewChapter {
  const text = blocks.map(textOfNode);
  return {
    id: crypto.randomUUID(),
    title,
    blocks,
    body: editorDocumentToMarkdown({ type: 'doc', content: blocks }),
    words: countWords(text.join('\n')),
    firstWords: firstWordsOf(text.find((words) => words.trim() !== '') ?? ''),
    isLeftOut: false,
  };
}

/**
 * Whether a chapter holds more than one chapter may.
 *
 * @param chapter - the chapter
 * @returns true when it has to be split before it can be saved
 */
export function isTooLong(chapter: ReviewChapter): boolean {
  return !chapter.isLeftOut && chapter.body.length > MAXIMUM_CHAPTER_CHARACTERS;
}

/**
 * Gives one chapter another title.
 *
 * @param chapters - the list
 * @param id - the chapter
 * @param title - its new title
 * @returns the new list
 */
export function renameChapter(
  chapters: ReviewChapter[],
  id: string,
  title: string,
): ReviewChapter[] {
  const cleanTitle = title.replace(/\s+/g, ' ').trim();
  return chapters.map((chapter) =>
    chapter.id === id ? { ...chapter, title: cleanTitle } : chapter,
  );
}

/**
 * Leaves one chapter out of the import, or puts it back.
 *
 * @param chapters - the list
 * @param id - the chapter
 * @param isLeftOut - true to leave it out
 * @returns the new list
 */
export function leaveOut(
  chapters: ReviewChapter[],
  id: string,
  isLeftOut: boolean,
): ReviewChapter[] {
  return chapters.map((chapter) => (chapter.id === id ? { ...chapter, isLeftOut } : chapter));
}

/**
 * The chapter that "Join with the chapter above" joins with: the nearest one that isn't left out,
 * so a chapter's text never disappears into one that won't be saved.
 *
 * @param chapters - the list
 * @param id - the lower chapter
 * @returns the upper chapter, or undefined for the first one
 */
export function chapterAbove(chapters: ReviewChapter[], id: string): ReviewChapter | undefined {
  const index = chapters.findIndex((chapter) => chapter.id === id);
  return chapters.slice(0, Math.max(index, 0)).findLast((chapter) => !chapter.isLeftOut);
}

/**
 * Joins a chapter with the one above. Its title stays in the text as a heading, so no word is lost.
 *
 * @param chapters - the list
 * @param id - the lower chapter
 * @returns the new list; the joined chapter keeps the upper one's ID and title
 */
export function joinWithAbove(chapters: ReviewChapter[], id: string): ReviewChapter[] {
  const upper = chapterAbove(chapters, id);
  const lower = chapters.find((chapter) => chapter.id === id);
  if (upper === undefined || lower === undefined) return chapters;
  const heading: EditorNode[] =
    lower.title === ''
      ? []
      : [
          {
            type: 'heading',
            attrs: { level: 2 },
            content: [{ type: 'text', text: lower.title }],
          },
        ];
  const blocks = [...upper.blocks, ...heading, ...lower.blocks];
  const joined = { ...makeReviewChapter(upper.title, blocks), id: upper.id };
  return chapters.flatMap((chapter) => {
    if (chapter.id === lower.id) return [];
    return [chapter.id === upper.id ? joined : chapter];
  });
}

/**
 * Carries the writer's names and left-out chapters over to the same file read another way
 * (S1-E3-41, the switch for a PDF's lines).
 *
 * Splits and joins can't be carried over, because the text is cut anew.
 *
 * @param next - the chapters read the other way
 * @param found - the chapters as they were found, before any change
 * @param changed - the list as the writer has it now
 * @returns the new list, and true when a split or a join was undone
 */
export function withChanges(
  next: ReviewChapter[],
  found: ReviewChapter[],
  changed: ReviewChapter[],
): [ReviewChapter[], boolean] {
  const isSameCut =
    changed.length === found.length &&
    changed.length === next.length &&
    changed.every((chapter, index) => chapter.id === found[index]?.id);
  if (!isSameCut) return [next, true];
  const carried = next.map((chapter, index) => {
    const { title = chapter.title, isLeftOut = false } = changed[index] ?? {};
    return { ...chapter, title, isLeftOut };
  });
  return [carried, false];
}
