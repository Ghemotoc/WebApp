/**
 * oneOfAKind: keeps a mixed row from filling up with the same kind of work (S1-E11-85; the drawing
 * Robert approved on 23 Dec 2026: Bibles stop filling Completed stories). The library holds the
 * Bible in many translations and the anthem of nearly every country, so a random row can draw
 * several. The first of each kind stays; every other story is left alone.
 * Who calls it: DiscoverShelf (its isVaried rows). What it calls: nothing.
 */
import type { ListedStory } from '../api/storyLists';

/** Titles of Bibles and their parts, in the languages the library holds them in. */
const bibleTitle =
  /(^|[^\p{L}])(bibl(e|ia|iei|ija)|bibel(n)?|bíblia|bijbel|biblen|testament\p{L}*)(?!\p{L})/iu;

/**
 * The kind a story belongs to, when it is one of the kinds the library repeats.
 *
 * @param story - the listed story
 * @returns the kind, or null for a work of its own
 */
function repeatedKindOf(story: ListedStory): 'bible' | 'anthem' | null {
  if (typeof story.anthemFlag === 'string') return 'anthem';
  return bibleTitle.test(story.title) ? 'bible' : null;
}

/**
 * The row with at most one work of each repeated kind.
 *
 * @param stories - the row in the order it shows
 * @returns the same stories in the same order, without the repeats
 */
export function oneOfAKind(stories: readonly ListedStory[]): ListedStory[] {
  const seen = new Set<string>();
  return stories.filter((story) => {
    const kind = repeatedKindOf(story);
    if (kind === null) return true;
    if (seen.has(kind)) return false;
    seen.add(kind);
    return true;
  });
}
