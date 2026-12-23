/**
 * layoutPictureMarkdown: the pictures of a recipe or how-to inside the chapter's Markdown text
 * (S1-E3-14, COOK-4g).
 *
 * Why the text needs them: the text is what the database reads to decide who gets a picture's file
 * (get_chapter()'s pictures and the storage rules, S1-E3-09), so a picture in the fields shows to
 * readers only because it is in the text too. It also keeps the pictures in Download my data, the
 * Word export and a switch back to Prose.
 * Who calls it: recipeMarkdown.ts and howToMarkdown.ts. What it calls: chapterPictureMarkdown().
 */
import type { LayoutPicture } from '@/schemas/layoutFields';

import { chapterPictureMarkdown } from './chapterMarkdown';

/** One step ready to write: its words on one line ("" when there are none yet) and its picture. */
export interface WrittenStep {
  words: string;
  picture: LayoutPicture | undefined;
}

/**
 * A picture as a block of the text.
 *
 * @param picture - the picture, or undefined
 * @returns the block in a list, or an empty list when there is no picture
 */
export function pictureBlock(picture: LayoutPicture | undefined): string[] {
  if (picture === undefined) return [];
  const line = chapterPictureMarkdown(picture.id, picture.alt);
  return line === null ? [] : [line];
}

/**
 * The numbered steps, each picture on its own line after its step. A picture ends the list, and
 * the next list carries on with its own number ("3. …"), so the numbers stay right.
 *
 * @param steps - the steps in order
 * @returns the blocks: lists and pictures; empty when there are no steps
 */
export function numberedStepBlocks(steps: WrittenStep[]): string[] {
  const blocks: string[] = [];
  let list: string[] = [];
  /** Closes the list so far, if it has lines. */
  function closeList() {
    if (list.length > 0) blocks.push(list.join('\n'));
    list = [];
  }
  steps.forEach((step, index) => {
    // A step with a picture and no words yet writes the picture alone.
    if (step.words !== '') list.push(`${index + 1}. ${step.words}`);
    const picture = pictureBlock(step.picture);
    if (picture.length === 0) return;
    closeList();
    blocks.push(...picture);
  });
  closeList();
  return blocks;
}
