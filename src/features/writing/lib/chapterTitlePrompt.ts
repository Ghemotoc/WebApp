/**
 * The grey prompt in an empty chapter title (COOK-4f).
 *
 * A recipe is titled by its dish and a how-to by its project, so search, the cookbook's contents
 * and the printed book read well (cookbooks plan YFJRH3naopEcA5ej2SaAQG, Review finding 2: "the
 * chapter title is the dish or project name and the editor hints at it"). Every other layout keeps
 * "Chapter title" (Robert, 13 Dec 2026).
 * Who calls it: EditorPaper's ChapterTitleField. It returns a key in the editor texts.
 */

import type { ChapterLayout } from '../api/chapters';

/**
 * Picks the editor text key for the title's prompt.
 *
 * @param layout - the chapter's layout
 * @returns 'titlePromptRecipe', 'titlePromptHowTo' or 'titleLabel'
 */
export function titlePromptKey(layout: ChapterLayout): string {
  if (layout === 'recipe') return 'titlePromptRecipe';
  if (layout === 'how_to') return 'titlePromptHowTo';
  return 'titleLabel';
}
