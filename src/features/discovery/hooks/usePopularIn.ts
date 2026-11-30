/**
 * usePopularIn: the "Popular in" countries and where the drop-down starts (bundle MARKETS-2, part
 * d; Robert, 8 Nov 2026, 09:51 UTC).
 *
 * The drop-down lists "Everywhere" plus the countries in the popular_in_countries setting (the
 * eleven launch countries) where at least one member lives (Robert, 30 Nov 2026: "Popular in
 * should show only in the countries we have users"). It starts on the reader's own country: a
 * member's profile country, or the connection's country when signed out (useVisitorCountry). A
 * country that isn't on the list, or an unknown one, starts on "Everywhere".
 * Who calls it: PopularShelf (Discover) and StoryListPage (the Popular See all page).
 * What it calls next: usePublicSettings, popular_in_countries_with_members() through
 * api/popularInCountries.ts, and useVisitorCountry.
 */
import { useQuery } from '@tanstack/react-query';

import { usePublicSettings } from '@/features/flags/hooks/usePublicSettings';
import { useVisitorCountry } from '@/features/safety/hooks/useVisitorCountry';

import { fetchPopularInCountriesWithMembers } from '../api/popularInCountries';
import { everywhereRanking, type ListRequest } from '../api/storyLists';

/** How long the list of countries with members stays fresh: new members arrive slowly. */
const countriesFreshMilliseconds = 10 * 60 * 1000;

/** The launch countries (Robert, 8 Nov 2026), used until the setting arrives or if it can't be read. */
const launchCountries = ['GB', 'IE', 'US', 'CA', 'AU', 'NZ', 'SE', 'DK', 'NO', 'RO', 'MD'] as const;

/** The countries on the drop-down, and whether the list is final yet. */
interface PopularInCountries {
  /** The country codes, in the setting's order. */
  countries: readonly string[];
  /** False while the countries with members are still loading. */
  isSettled: boolean;
}

/**
 * The countries on the drop-down: those on the setting that have at least one member.
 * If the countries with members can't be read, the whole setting list shows, as before.
 *
 * @returns the countries and whether the list is final
 */
function usePopularInCountryList(): PopularInCountries {
  const { wordsOf } = usePublicSettings();
  const withMembers = useQuery({
    queryKey: ['popular-in-countries-with-members'],
    queryFn: fetchPopularInCountriesWithMembers,
    staleTime: countriesFreshMilliseconds,
  });
  // Step 1: the setting's list, keeping only two-letter codes.
  const listed = wordsOf('popular_in_countries', launchCountries).filter((code) =>
    /^[A-Z]{2}$/.test(code),
  );
  // Step 2: while loading, nothing is final; if the read failed, keep the whole list.
  if (withMembers.isPending) return { countries: [], isSettled: false };
  if (withMembers.isError) return { countries: listed, isSettled: true };
  // Step 3: only the listed countries we have members in.
  const memberCountries = new Set(withMembers.data);
  return { countries: listed.filter((code) => memberCountries.has(code)), isSettled: true };
}

/**
 * The countries on the drop-down (Robert, 30 Nov 2026: only countries we have members in).
 *
 * @returns the country codes, in the setting's order (none while loading)
 */
export function usePopularInCountries(): readonly string[] {
  return usePopularInCountryList().countries;
}

/**
 * Where the drop-down starts for this reader.
 *
 * @returns the country code or everywhereRanking, or null until the reader's country is known
 */
export function useStartingPopularIn(): string | null {
  const { countries, isSettled } = usePopularInCountryList();
  const { countryCode, isKnown } = useVisitorCountry();
  // Step 1: wait for the country and the countries list, so the list loads once.
  if (!isKnown || !isSettled) return null;
  // Step 2: the reader's own country when it is on the list, otherwise the overall ranking.
  if (countryCode !== null && countries.includes(countryCode)) return countryCode;
  return everywhereRanking;
}

/**
 * The request with "Popular in" filled in: the page's own choice, or where the drop-down starts.
 *
 * @param request - the list as the page or address asks for it
 * @returns the request (unchanged for any list but popular), or null while the start is unknown
 */
export function useWithPopularIn(request: ListRequest): ListRequest | null {
  const starting = useStartingPopularIn();
  if (request.kind !== 'popular' || request.popularIn != null) return request;
  if (starting === null) return null;
  return { ...request, popularIn: starting };
}
