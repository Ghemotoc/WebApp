/**
 * The address of a classic writer's page (story S1-E5-17).
 *
 * Who calls it: AuthorPage and every place that names a classic's writer (the story page, the
 * chapter, the search results). What it calls: nothing. The links inside the site use the plain
 * address, as Discover's do; the page keeps the language the reader is reading in.
 */

/**
 * Builds the address.
 *
 * @param slug - the writer's address name ("ion-creanga")
 * @returns "/authors/ion-creanga"
 */
export function authorPagePath(slug: string): string {
  return `/authors/${encodeURIComponent(slug)}`;
}
