/**
 * The meaning of a search (SEARCH-2d): asks /api/search (functions/api/search.ts, Workers AI's
 * bge-m3) for the vector of the words, so browse_stories() can also find stories that mean the
 * same thing in other words or another language.
 *
 * Who calls it: hooks/useSearchMeaning.ts. What it calls next: GET /api/search?q=….
 * The words go only to that address, which keeps no copy (CLAUDE.md rule 12).
 */

/** How long the page waits for the meaning before searching by words alone. */
export const meaningWaitMs = 800;

/**
 * Reads the meaning vector of a search's words.
 *
 * @param words - the words left once filters are read (SEARCH-2c)
 * @param fetcher - fetch, replaced in tests
 * @returns the vector as browse_stories() takes it (a JSON array as text), or null when meaning
 *   search can't answer in time: the search then runs by words alone
 * Errors: none thrown; a slow, failed or empty answer is null.
 */
export async function fetchSearchMeaning(
  words: string,
  fetcher: typeof fetch = fetch,
): Promise<string | null> {
  try {
    // Step 1: the vector, given up on after meaningWaitMs.
    const response = await fetcher(`/api/search?q=${encodeURIComponent(words)}`, {
      signal: AbortSignal.timeout(meaningWaitMs),
    });
    // Step 2: 204 means meaning search isn't set up or the model was slow.
    if (response.status !== 200) return null;
    const body = (await response.json()) as { meaning?: unknown };
    const isVector =
      Array.isArray(body.meaning) && body.meaning.every((value) => typeof value === 'number');
    return isVector ? JSON.stringify(body.meaning) : null;
  } catch {
    // A timeout or a network failure: search by words, as before SEARCH-2d.
    return null;
  }
}
