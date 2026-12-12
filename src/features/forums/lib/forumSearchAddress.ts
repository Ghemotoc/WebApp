/**
 * The forum search page's address and the choices in its forum filter (bundle FORUMS-1, part f;
 * story S1-E8-10).
 *
 * Who calls it: ForumSearchForm (to open a search), ForumSearchFilters (to list the forums and
 * spaces to filter by) and ForumSearchPage (to read one). The search
 * lives in the address (/forums/search?q=…&forum=…&author=…&sort=…) so the back button and a shared link
 * both work.
 */
import type { SelectOption } from '@/components/ui/Select';

import { forumSearchSorts, type ForumSearchQuery } from '../api/forumSearch';

import type { ForumEntry } from '../api/forumIndex';

import { buildForumTree } from './forumTree';

/** The search page's path. */
export const forumSearchPath = '/forums/search';

/**
 * The address of a search.
 *
 * @param query - the term and filters; empty filters are left out of the address
 * @returns for example "/forums/search?q=dragoni&forum=first-chapters"
 */
export function forumSearchAddress(query: ForumSearchQuery): string {
  const parameters = new URLSearchParams({ q: query.term.trim() });
  if (query.forumSlug !== null) parameters.set('forum', query.forumSlug);
  const author = query.authorHandle?.trim() ?? '';
  if (author !== '') parameters.set('author', author);
  // Best match is the default, so only another order goes in the address.
  if (query.sort !== undefined && query.sort !== 'best') parameters.set('sort', query.sort);
  return `${forumSearchPath}?${parameters.toString()}`;
}

/**
 * Reads a search from the address.
 *
 * @param parameters - the address's search parameters
 * @returns the term ('' when none), the filters (null when not set) and the order (best match
 *   when missing or unknown)
 */
export function forumSearchFromAddress(parameters: URLSearchParams): ForumSearchQuery {
  const forum = parameters.get('forum') ?? '';
  const author = parameters.get('author') ?? '';
  const sort = forumSearchSorts.find((known) => known === parameters.get('sort')) ?? 'best';
  return {
    term: parameters.get('q') ?? '',
    forumSlug: forum === '' ? null : forum,
    authorHandle: author === '' ? null : author,
    sort,
  };
}

/**
 * The forum filter's choices on board F02 (NEWLOOK-9b): "Any forum", then each forum of the
 * index in its order, as radios in the side column. Categories and subforums stay out so the list
 * stays short; one that is searched now (from a forum page or a shared link) is added at the end,
 * so the filter always shows what is searched.
 *
 * @param entries - every entry from the forum index
 * @param chosenSlug - the forum searched now, or null for every forum
 * @param anyLabel - the words for "Any forum"
 * @returns the choices; the value '' means every forum
 */
export function forumRadioChoices(
  entries: ForumEntry[],
  chosenSlug: string | null,
  anyLabel: string,
): SelectOption[] {
  // Step 1: "Any forum", then the forums in the index's order (pinned categories first, Q45).
  const choices: SelectOption[] = [{ value: '', label: anyLabel }];
  for (const group of buildForumTree(entries)) {
    for (const { forum } of group.forums) choices.push({ value: forum.slug, label: forum.name });
  }
  // Step 2: a category or subforum searched now joins the list at the end.
  const isListed = choices.some((choice) => choice.value === chosenSlug);
  const chosen = entries.find((entry) => entry.slug === chosenSlug);
  if (!isListed && chosen !== undefined) choices.push({ value: chosen.slug, label: chosen.name });
  return choices;
}

/** A space as the forum filter lists it. */
export interface SpaceFilterChoice {
  /** The space's hidden forum ("space-…"), which the search filters by. */
  forumSlug: string;
  name: string;
}

/**
 * The spaces' choices for the forum filter (bundle FORUMS-2, part c; S1-E8-10: "filter by
 * forum", and a space is a forum of its own). Each reads "Space: <name>". A space chosen through
 * a shared link that isn't in the list still gets a choice, so the filter shows what is searched.
 *
 * @param spaces - the spaces the reader may see
 * @param labelFor - the words for one space ("Space: Fantasy writers' circle")
 * @param chosenSlug - the forum the search is filtered by now, or null
 * @returns the options, after the forums' own
 */
export function spaceFilterOptions(
  spaces: SpaceFilterChoice[],
  labelFor: (name: string) => string,
  chosenSlug: string | null,
): SelectOption[] {
  const options = spaces.map((space) => ({ value: space.forumSlug, label: labelFor(space.name) }));
  const isListed = options.some((option) => option.value === chosenSlug);
  if (chosenSlug !== null && chosenSlug.startsWith('space-') && !isListed) {
    // The address names a space beyond the first page: its address stands in for its name.
    options.push({ value: chosenSlug, label: labelFor(chosenSlug.slice('space-'.length)) });
  }
  return options;
}
