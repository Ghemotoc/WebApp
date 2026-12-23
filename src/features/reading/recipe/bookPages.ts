/**
 * bookPages: how many pages a printed cookbook takes (COOK-4d, board K07b: "24 recipes ·
 * 26 pages"): the title page, the contents, then one page a recipe or how-to.
 * Who uses it: BookPrintSheet (the title page and the contents' page numbers) and
 * PrintBookButton ("Preparing 26 pages"). What it calls: nothing.
 */

/** The title page and the contents come before the first recipe. */
export const PAGES_BEFORE_RECIPES = 2;

/**
 * How many pages the book prints.
 *
 * @param chapterCount - the recipes and how-tos that print
 * @returns the page count
 */
export function bookPageCount(chapterCount: number): number {
  return chapterCount + PAGES_BEFORE_RECIPES;
}
