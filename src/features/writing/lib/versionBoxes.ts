/**
 * versionBoxes: whether a version in History can come back in a recipe or a how-to guide
 * (S1-E3-18). Those chapters are written in boxes, and their words are written from the boxes at
 * every save, so a version needs the boxes of the chapter's layout to be restored.
 * Who calls it: ChapterHistoryView, before "Restore this version" is offered. The database checks
 * the same again (boxes_of_layout() in …_s1_e3_18_history_keeps_boxes.sql) and changes nothing
 * when it says no.
 */
import type { ChapterLayout } from '../api/chapters';

import { isFieldLayout } from './fieldLayoutSwitching';

/** The box every saved recipe has, and the one every saved guide has (clean_layout_fields()). */
const telltaleBox = { recipe: 'ingredients', how_to: 'materials' } as const;

/**
 * Says whether a version misses the boxes it would need.
 *
 * @param layoutFields - the version's boxes (chapter_revisions.layout_fields), null when it has none
 * @param layout - the chapter's layout now
 * @returns true in a recipe or a guide whose version has no boxes for that layout (kept before
 *   the boxes were, or written in another layout); always false in a written chapter
 */
export function lacksBoxes(layoutFields: unknown, layout: ChapterLayout): boolean {
  if (!isFieldLayout(layout)) return false;
  if (typeof layoutFields !== 'object' || layoutFields === null) return true;
  return !(telltaleBox[layout] in layoutFields);
}
