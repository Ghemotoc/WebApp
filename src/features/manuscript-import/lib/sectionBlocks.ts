/**
 * What every kind of manuscript shares once it is cut into pieces (story S1-E3-31).
 *
 * Who calls it: textSections.ts in the background worker and manuscriptSections.ts on the page, so
 * nothing here may need a page. What it calls: nothing.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';

/** A piece of the manuscript: the words of its Heading 1 (null before the first) and its text. */
export interface ManuscriptSection {
  heading: string | null;
  blocks: EditorNode[];
}

/** A paragraph with only these signs is a scene break: ***, * * *, ---, #, ~. */
const SCENE_BREAK = /^(?:[*⁂#~•]{1,7}|[-–—_]{2,7})$/;

/**
 * A heading's words on one line, without the marks of footnotes.
 *
 * @param text - the heading
 * @returns its words
 */
export function headingWords(text: string): string {
  return text
    .replace(/\uE000\d+\uE001/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/** The words of a paragraph that holds only text, or null. */
function wordsOfParagraph(block: EditorNode): string | null {
  if (block.type !== 'paragraph') return null;
  const isText = (block.content ?? []).every((node) => node.type === 'text');
  return isText ? (block.content ?? []).map((node) => node.text ?? '').join('') : null;
}

/**
 * Takes out what an import never brings, and turns typed scene breaks into real ones.
 *
 * @param blocks - the blocks of one piece
 * @returns the blocks that stay
 */
export function tidyBlocks(blocks: EditorNode[]): EditorNode[] {
  return blocks.flatMap((block) => {
    // A picture or a card can only come from a Markdown file that copied our own addresses.
    if (block.type === 'chapterPicture' || block.type === 'chapterEmbed') return [];
    const words = wordsOfParagraph(block);
    if (words === null) return [block];
    if (words.trim() === '') return [];
    const isSceneBreak = SCENE_BREAK.test(words.replace(/\s/g, ''));
    return [isSceneBreak ? { type: 'horizontalRule' } : block];
  });
}
