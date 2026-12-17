/**
 * useAnthemFlagCredit: where an anthem's flag file comes from and under which licence (story
 * ANTHEM-FLAGS-1; Robert's thread, 16 Dec 2026: "with its source and licence").
 *
 * The flags are our own copies in public/flags; public/flags/credits.json names each one's
 * Wikimedia Commons page and licence. The story page reads that list only for an official
 * national anthem, once per visit, so no other page loads it.
 * Who calls it: AnthemLine (the line under a national anthem's author on its story page).
 * What it calls: fetch() on /flags/credits.json.
 */
import { useQuery } from '@tanstack/react-query';

/** One flag's credit, as public/flags/credits.json holds it. */
export interface AnthemFlagCredit {
  /** The file's name on Wikimedia Commons. */
  file: string;
  /** The file's Commons page. */
  source: string;
  /** The licence's name, such as "Public domain". */
  licence: string;
  /** The licence's address, when it has one. */
  licenceUrl: string | null;
}

/**
 * Reads the whole credits list.
 *
 * @returns every flag's credit by country code
 * Errors: throws when the file can't be read; the page then shows the flag without its credit.
 */
async function fetchFlagCredits(): Promise<Record<string, AnthemFlagCredit>> {
  const response = await fetch('/flags/credits.json');
  if (!response.ok) throw new Error(`Could not read the flag credits (${response.status}).`);
  return (await response.json()) as Record<string, AnthemFlagCredit>;
}

/**
 * The credit of one country's flag.
 *
 * @param countryCode - the ISO 3166 code, or null for a story with no flag (nothing is read)
 * @returns the credit, or null while it loads, when it fails or for no code
 */
export function useAnthemFlagCredit(countryCode: string | null): AnthemFlagCredit | null {
  const credits = useQuery({
    queryKey: ['anthem-flag-credits'],
    queryFn: fetchFlagCredits,
    enabled: countryCode !== null,
    // The list changes only with a release, so one read a visit is enough.
    staleTime: Infinity,
  });
  if (countryCode === null || credits.data === undefined) return null;
  return credits.data[countryCode.toUpperCase()] ?? null;
}
