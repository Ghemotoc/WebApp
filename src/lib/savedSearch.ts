/**
 * Saved-search pages (SAVED-1; Robert, 17 Dec 2026, proposal 4 of the genres and tags doc:
 * "Discover's filters give every filtered result a clean, fixed address, such as
 * /discover/poetry/sad, and that filtered search is the page").
 *
 * A saved search fixes up to three of Discover's filters, always in one order: the form
 * (category), the genre, the mood. One label alone keeps its own page ("/discover/g/romance",
 * "/discover/m/sad"); two or three make one combined address:
 *   "/discover/poetry/sad", "/discover/fiction/romance", "/discover/romance/sad",
 *   "/discover/fiction/romance/sad".
 * Because the order is fixed and at most three filters combine, each combination has exactly one
 * address, so search engines never meet endless variations of the same list.
 *
 * Who calls it: the Discover list page (src/features/discovery: the address of a filtered popular
 * list and the route that reads one back), server/list-page-head.ts (the first HTML) and the
 * tests. The database reads the same addresses in saved_search_head() and lists them in the
 * sitemap (migration …_saved1_saved_search_pages.sql). What it calls: nothing.
 */

/** The filters a saved search may fix; null for "any". */
export interface SavedSearchParts {
  /** The form (categories.slug): fiction, poetry, nonfiction_essays or plays. */
  categorySlug: string | null;
  /** One genre open to every age (genres.slug). */
  genreSlug: string | null;
  /** One mood (moods.slug). */
  moodSlug: string | null;
}

/**
 * The categories (forms) an address may start with: the categories table's four slugs. They are
 * fixed (Robert, 1 Dec 2026: Fiction, Non-fiction, Poetry, Plays).
 */
export const savedSearchCategorySlugs: readonly string[] = [
  'fiction',
  'poetry',
  'nonfiction_essays',
  'plays',
];

/**
 * First parts of a Discover address that already mean something else ("/discover/all/popular",
 * "/discover/c/poetry"…), so no saved search may start with one.
 */
const takenFirstParts: readonly string[] = ['all', 'c', 'g', 'm', 't'];

/** A slug as the categories, genres and moods tables keep them: lower-case a-z, digits and "_". */
const slugPattern = /^[a-z0-9_]{2,60}$/;

/**
 * How many filters a saved search fixes.
 *
 * @param parts - the filters
 * @returns 0 to 3
 */
export function savedSearchSize(parts: SavedSearchParts): number {
  return [parts.categorySlug, parts.genreSlug, parts.moodSlug].filter((part) => part !== null)
    .length;
}

/**
 * Whether a saved search holds the same works as a shorter one, so a list of links shows only the
 * shorter one (S1-E5-44). "Plays" is a form and a genre: "plays/plays/sad" is "plays/sad" again,
 * under the same name. Search engines get the shorter address too, but there the database first
 * checks that the works are the same (saved_search_repeats_shorter(), S1-E5-45).
 *
 * @param parts - the filters
 * @returns true when the genre repeats the form and a mood is there to make the shorter page
 */
export function repeatsShorterSearch(parts: SavedSearchParts): boolean {
  return (
    parts.genreSlug !== null && parts.genreSlug === parts.categorySlug && parts.moodSlug !== null
  );
}

/**
 * The one address of a saved search: a genre's or a mood's own page for one label, the combined
 * address for two or three.
 *
 * @param parts - the filters
 * @returns the path ("/discover/poetry/sad"), or null when it has no page of its own: no filter,
 *   only a form (the form's list keeps its query string), or a genre whose slug is also a form's
 *   ("plays") without a form in front, which would read as the form
 */
export function savedSearchPath(parts: SavedSearchParts): string | null {
  const { categorySlug, genreSlug, moodSlug } = parts;
  const size = savedSearchSize(parts);
  // Step 1: one label keeps its own page; a form alone has none here.
  if (size === 0) return null;
  if (size === 1) {
    if (genreSlug !== null) return `/discover/g/${encodeURIComponent(genreSlug)}`;
    if (moodSlug !== null) return `/discover/m/${encodeURIComponent(moodSlug)}`;
    return null;
  }
  // Step 2: "plays" is a form and a genre; as the first part it always reads as the form.
  if (categorySlug === null && genreSlug !== null && savedSearchCategorySlugs.includes(genreSlug))
    return null;
  // Step 3: the parts in their one order.
  const inOrder = [categorySlug, genreSlug, moodSlug].filter((part) => part !== null);
  return `/discover/${inOrder.map((part) => encodeURIComponent(part)).join('/')}`;
}

/**
 * Reads an address that starts with a form: "poetry/sad", "fiction/romance", "fiction/romance/sad".
 *
 * @param form - the first part, a form's slug
 * @param second - the second part
 * @param third - the third part, if any
 * @param isMood - true for a mood's slug
 * @returns the filters, or null when the parts can't be a saved search
 */
function partsAfterForm(
  form: string,
  second: string,
  third: string | undefined,
  isMood: (slug: string) => boolean,
): SavedSearchParts | null {
  // Three parts: the genre, then the mood.
  if (third !== undefined) {
    if (!isMood(third) || isMood(second)) return null;
    return { categorySlug: form, genreSlug: second, moodSlug: third };
  }
  // Two parts: a mood or a genre after the form.
  if (isMood(second)) return { categorySlug: form, genreSlug: null, moodSlug: second };
  return { categorySlug: form, genreSlug: second, moodSlug: null };
}

/**
 * Whether an address's parts have a saved search's shape: two or three slugs, the first not one
 * of the words that already name a page ("all", "c", "g", "m", "t").
 *
 * @param segments - the parts after "/discover/"
 * @returns true for the right shape
 */
function isSavedSearchShape(segments: readonly string[]): boolean {
  if (segments.length < 2 || segments.length > 3) return false;
  if (!segments.every((segment) => slugPattern.test(segment))) return false;
  return !takenFirstParts.includes(segments[0] ?? '');
}

/**
 * Reads the filters back from the parts of a combined address ("/discover/poetry/sad" →
 * ["poetry", "sad"]). Which part is the genre and which the mood is decided by the moods list,
 * because a mood and a genre never share a slug.
 *
 * @param segments - the parts after "/discover/", two or three
 * @param isMood - true for a mood's slug
 * @returns the filters, or null when the parts can't be a saved search
 */
export function parseSavedSearchSegments(
  segments: readonly string[],
  isMood: (slug: string) => boolean,
): SavedSearchParts | null {
  // Step 1: two or three well-formed parts, the first not an address of its own.
  if (!isSavedSearchShape(segments)) return null;
  const [first = '', second = '', third] = segments;
  // Step 2: a form in front, then a genre and a mood, a genre or a mood.
  if (savedSearchCategorySlugs.includes(first)) return partsAfterForm(first, second, third, isMood);
  // Step 3: no form: a genre, then a mood.
  if (third !== undefined || isMood(first) || !isMood(second)) return null;
  return { categorySlug: null, genreSlug: first, moodSlug: second };
}
