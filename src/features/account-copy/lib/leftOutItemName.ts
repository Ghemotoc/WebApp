/**
 * Names one left-out item: "Chapter 3 of “The Harbor”" (S1-E13-10).
 *
 * Who calls it: LeftOutItems (the person's page) and the staff panel AccountDataCopy, each with its own
 * texts. What it calls: the translator it is given.
 */
import type { LeftOutItem } from '../api/leftOutItems';

/** The kinds that have a name of their own; anything else is "One item". */
const namedKinds = ['story', 'chapter', 'comment', 'picture'];

/**
 * The item's name.
 *
 * @param item - the item
 * @param translate - reads one of story, chapter, comment, picture and other
 * @returns the name; "other" for another kind, or when the story's title is gone
 */
export function leftOutItemName(
  item: LeftOutItem,
  translate: (kind: string, values: { story: string; position: number | string }) => string,
): string {
  const needsStory = item.itemType !== 'picture';
  const isNamed = namedKinds.includes(item.itemType) && (!needsStory || item.storyTitle !== null);
  return translate(isNamed ? item.itemType : 'other', {
    story: item.storyTitle ?? '',
    position: item.chapterPosition ?? '',
  });
}
