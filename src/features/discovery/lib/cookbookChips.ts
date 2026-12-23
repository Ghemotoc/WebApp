/**
 * cookbookChips: the chips on the genre pages of Cookery, Crafts and making, Home and garden and
 * Food and drink (COOK-4e, board K06b): Recipes, How-to, Vegetarian and Under 30 min.
 *
 * The chips live in the address (?cook=recipes,vegetarian), so a chosen set can be shared and
 * survives a reload or a filter change. With any chip on, the page reads the cookbooks list
 * (list_holds_story('cookbooks') with the chips as its key) with the genre still fixed by the
 * path; with none, it stays the genre's popular list.
 * Who calls it: hooks/useGenrePage.ts writes the chips into the address (listSearchOf);
 * StoryListPage reads them back (withCookbookChips) and reads the list they ask for
 * (cookbookListOf); CookbookChipRow draws them. None of it is in lib/listAddresses.ts, which
 * every page loads, so the first load stays inside its budget (scripts/check-bundle-size.ts).
 */
import { cookbookDoorGenres } from '../api/cookbookDoors';
import type { ListRequest } from '../api/storyLists';

import { listAddress } from './listAddresses';

/** The chips in the board's order; each is a word story_has_cookbook_chapter() knows. */
export const cookbookChips = ['recipes', 'how_to', 'vegetarian', 'quick'] as const;

/** One chip. */
export type CookbookChip = (typeof cookbookChips)[number];

/**
 * Reads the chips from the address; unknown words are dropped and the board's order kept, so
 * "?cook=quick,recipes,cheap" and "?cook=recipes,quick" ask for the same list.
 *
 * @param value - the "cook" part of the address, or null
 * @returns the chips that are on, possibly none
 */
export function cookbookChipsFrom(value: string | null): CookbookChip[] {
  if (value === null) return [];
  const words = new Set(value.split(','));
  return cookbookChips.filter((chip) => words.has(chip));
}

/**
 * Turns one chip on or off, keeping the board's order.
 *
 * @param current - the chips that are on
 * @param chip - the chip pressed
 * @returns the new set
 */
export function toggledCookbookChip(
  current: readonly CookbookChip[],
  chip: CookbookChip,
): CookbookChip[] {
  const next = new Set(current);
  if (next.has(chip)) next.delete(chip);
  else next.add(chip);
  return cookbookChips.filter((known) => next.has(known));
}

/**
 * Says whether a genre's page carries the chips: only the four door genres do (board K06b:
 * "Crafts and making, Home and garden and Food and drink use the same page").
 *
 * @param genreSlug - the genre the path fixes, or null
 * @returns true for cookery, crafts_and_making, home_and_garden and food_writing
 */
export function isCookbookGenre(genreSlug: string | null | undefined): boolean {
  return cookbookDoorGenres.some((genre) => genre === genreSlug);
}

/**
 * Adds the address's chips to a genre page's request, only on the four cookery genre pages, so
 * every other list keeps the same request (and the same cached page) as before.
 *
 * @param request - the list as the address gives it
 * @param search - the query string
 * @returns the request, with cookbookChips when the page carries them and any is on
 */
export function withCookbookChips(request: ListRequest, search: URLSearchParams): ListRequest {
  if (request.kind !== 'popular' || !isCookbookGenre(request.genreSlug)) return request;
  const chips = cookbookChipsFrom(search.get('cook'));
  return chips.length === 0 ? request : { ...request, cookbookChips: chips };
}

/**
 * The list a request reads once its chips are counted: with any chip on, the cookbooks list
 * with the chips as its key ("recipes,quick"), every other filter kept, so a cookery genre page
 * stays fixed to its genre; with none, the request as it is.
 *
 * @param request - the list and its filters
 * @returns the list browse_stories() gets
 */
export function cookbookListOf(request: ListRequest): ListRequest {
  const chips = request.cookbookChips ?? [];
  if (chips.length === 0) return request;
  return { ...request, kind: 'cookbooks', key: chips.join(','), popularIn: null };
}

/**
 * A list's query string with its cookbook chips added (?cook=recipes,quick), for the address a
 * filter change writes on a cookery genre page.
 *
 * @param request - the list and its filters
 * @returns the query string listAddress() writes, plus the chips when any is on
 */
export function listSearchOf(request: ListRequest): URLSearchParams {
  // The part after "?" is the query string (none gives an empty one); no made-up host is needed.
  const address = listAddress(request);
  const queryStart = address.indexOf('?');
  const search = new URLSearchParams(queryStart === -1 ? '' : address.slice(queryStart + 1));
  const chips = request.cookbookChips ?? [];
  if (chips.length > 0) search.set('cook', chips.join(','));
  return search;
}
