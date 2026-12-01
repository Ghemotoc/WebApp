/**
 * The Members list's choices in the page address, so a filtered list can be bookmarked, shared
 * with another admin and come back with Back (S1-E11-02 follow-up; Robert, 26 Nov 2026, 20:17
 * UTC: a status filter and "how many do you want to see per page").
 *
 * ?status=banned&perPage=10&page=2 next to the search's own ?q=, and since S1-E11-47 the Filter
 * and sort panel's ?country=RO&age=18_plus&joined=30&seen=90&sort=oldest. A missing or unknown
 * value falls back to the default (any status but deleted, every country and age group, any
 * time, newest first, 5 a page, page 1), so a hand-typed or old address never breaks the page.
 * Who calls it: hooks/useAccountList.ts and components/users/AccountListFilters.tsx (the count of
 * filters on). It calls nothing; tests in accountListParams.test.ts.
 */
import { Constants, type Enums } from '@/lib/database.types';

import {
  accountListDayRanges,
  accountListPageSizes,
  accountListSorts,
  accountStatusFilters,
  defaultAccountListPageSize,
  type AccountListRequest,
} from '../api/accountList';

/** The address names of the choices; the search keeps its own "q". */
const statusKey = 'status';
const perPageKey = 'perPage';
const pageKey = 'page';
const countryKey = 'country';
const ageKey = 'age';
const joinedKey = 'joined';
const seenKey = 'seen';
const sortKey = 'sort';

/** The list's choices, as read from the address: exactly what the list asks the database for. */
export type AccountListChoices = AccountListRequest;

/**
 * Reads the Filter and sort panel's choices (S1-E11-47) from the address.
 *
 * @param params - the page's search params
 * @returns the country, age group, ranges and sort; null (or newest) for anything missing or unknown
 */
function panelChoicesFrom(params: URLSearchParams) {
  // A country is two letters, written in capitals the way the database keeps it.
  const askedCountry = params.get(countryKey) ?? '';
  const country = /^[A-Za-z]{2}$/.test(askedCountry) ? askedCountry.toUpperCase() : null;
  const ageBand: Enums<'age_band'> | null =
    Constants.public.Enums.age_band.find((band) => band === params.get(ageKey)) ?? null;
  const dayRangeOf = (key: string) =>
    accountListDayRanges.find((days) => String(days) === params.get(key)) ?? null;
  const sort = accountListSorts.find((offered) => offered === params.get(sortKey)) ?? 'newest';
  return {
    country,
    ageBand,
    joinedWithinDays: dayRangeOf(joinedKey),
    seenWithinDays: dayRangeOf(seenKey),
    sort,
  };
}

/**
 * Reads the choices from the address.
 *
 * @param params - the page's search params
 * @returns the status (null for any but deleted), the page size, the page number and the Filter
 *   and sort panel's choices
 */
export function accountListChoicesFrom(params: URLSearchParams): AccountListChoices {
  // Step 1: a status only when it is one the filter offers.
  const status = accountStatusFilters.find((offered) => offered === params.get(statusKey)) ?? null;
  // Step 2: a page size only when it is one on offer.
  const askedSize = Number(params.get(perPageKey));
  const pageSize =
    accountListPageSizes.find((offered) => offered === askedSize) ?? defaultAccountListPageSize;
  // Step 3: a whole page number from 1; anything else is page 1.
  const askedPage = Number(params.get(pageKey));
  const pageNumber = Number.isInteger(askedPage) && askedPage >= 1 ? askedPage : 1;
  // Step 4: the Filter and sort panel's choices.
  return { status, pageSize, pageNumber, ...panelChoicesFrom(params) };
}

/**
 * Writes the choices into the address, keeping everything else there (the search's "q").
 * Defaults are left out, so the plain list has a plain address.
 *
 * @param params - the page's search params now
 * @param choices - the choices to show
 * @returns new search params
 */
export function accountListParamsWith(
  params: URLSearchParams,
  choices: AccountListChoices,
): URLSearchParams {
  // Step 1: start from what is there, so the search above keeps its text.
  const next = new URLSearchParams(params);
  // Step 2: set or clear each choice.
  setOrClear(next, statusKey, choices.status);
  setOrClear(
    next,
    perPageKey,
    choices.pageSize === defaultAccountListPageSize ? null : String(choices.pageSize),
  );
  setOrClear(next, pageKey, choices.pageNumber === 1 ? null : String(choices.pageNumber));
  setOrClear(next, countryKey, choices.country);
  setOrClear(next, ageKey, choices.ageBand);
  setOrClear(
    next,
    joinedKey,
    choices.joinedWithinDays === null ? null : String(choices.joinedWithinDays),
  );
  setOrClear(
    next,
    seenKey,
    choices.seenWithinDays === null ? null : String(choices.seenWithinDays),
  );
  setOrClear(next, sortKey, choices.sort === 'newest' ? null : choices.sort);
  return next;
}

/**
 * Sets one address value, or removes it when there is none.
 *
 * @param params - the params to change
 * @param key - the name
 * @param value - the value, or null to remove it
 */
function setOrClear(params: URLSearchParams, key: string, value: string | null) {
  if (value === null) params.delete(key);
  else params.set(key, value);
}

/**
 * Counts the filters that narrow the list now; the sort only orders it, so it isn't counted.
 *
 * @param choices - the list's choices
 * @returns how many filters are on
 */
export function activeAccountFilterCount(choices: AccountListChoices): number {
  const filters = [
    choices.status,
    choices.country,
    choices.ageBand,
    choices.joinedWithinDays,
    choices.seenWithinDays,
  ];
  return filters.filter((filter) => filter !== null).length;
}
