/**
 * searchGroups: search results grouped by type, in the order the database sent them (story
 * S1-E17-30: "they are grouped by type").
 *
 * Also the parts of the plan the "Search in" column narrows the results by (NEWLOOK-8b, board
 * E34): every kind of result belongs to one part, and a chapter's scenes go with Chapters.
 *
 * Who calls it: components/AtlasSearchPage.tsx and AtlasSearchParts.tsx. What it calls: nothing.
 */
import type { SearchResult } from '../api/search';
import type { AtlasItemKind } from './itemAddress';

/** One type's results. */
export interface SearchGroup {
  kind: AtlasItemKind;
  results: SearchResult[];
}

/**
 * Groups results by type.
 *
 * @param results - the results, already sorted by type then title (search_story())
 * @returns one group per type that has results, in the order the types first appear
 */
export function groupSearchResults(results: SearchResult[]): SearchGroup[] {
  const groups: SearchGroup[] = [];
  for (const result of results) {
    const group = groups.find((candidate) => candidate.kind === result.kind);
    if (group === undefined) groups.push({ kind: result.kind, results: [result] });
    else group.results.push(result);
  }
  return groups;
}

/** The parts of the plan "Search in" lists, in its order (board E34). */
export const searchParts = [
  'characters',
  'relationships',
  'world',
  'chapters',
  'ideas',
  'timeline',
  'marketing',
] as const;
export type SearchPart = (typeof searchParts)[number];

/** The part each kind of result belongs to. */
const partOfKind: Record<AtlasItemKind, SearchPart> = {
  character: 'characters',
  relationship: 'relationships',
  entry: 'world',
  chapter: 'chapters',
  scene: 'chapters',
  idea: 'ideas',
  event: 'timeline',
  marketing: 'marketing',
};

/**
 * Keeps only the results of the parts that are ticked.
 *
 * @param results - every result of the search
 * @param ticked - the parts ticked in "Search in"
 * @returns the results in those parts, in the same order
 */
export function resultsInParts(
  results: SearchResult[],
  ticked: readonly SearchPart[],
): SearchResult[] {
  return results.filter((result) => ticked.includes(partOfKind[result.kind]));
}
