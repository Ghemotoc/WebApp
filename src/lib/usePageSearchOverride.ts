/**
 * usePageSearchOverride: the search title staff wrote for the page the visitor is on, so the app's
 * own <title> says the same as the first HTML once the app starts (bundle SEO-META-1; Robert,
 * 15 Dec 2026: an editable Meta Title for every page).
 *
 * Why it exists: server/page-search-override.ts writes staff's title into the first HTML, but the
 * app sets its own <title> as soon as it starts, and crawlers that run JavaScript (Google's) read
 * that one. Without this the app would put the automatic title back.
 * Who calls it: useSearchTitle, so every public screen's <SearchTitle> gets it.
 * What it calls: public_page_search_overrides() once a page load (a few dozen rows at most, so one
 * read covers every page; kept in this module, so it needs no query provider and works in every
 * screen and test), pageSearchAddressOf and the router's current address.
 * A failed read gives no title, so the screen keeps its automatic one.
 */
import { useEffect, useState } from 'react';
import { useInRouterContext, useLocation } from 'react-router';

import { pageSearchAddressOf, takesPageSearchWords } from './pageSearchAddress';
import { getSupabaseClient } from './supabase';

/** One saved title, as public_page_search_overrides() answers it. */
interface SavedTitle {
  path: string;
  language: string;
  title: string;
}

/** The one read of the list for this page load, shared by every screen (a change shows on reload). */
let savedTitlesRead: Promise<SavedTitle[]> | null = null;

/**
 * Reads every saved title.
 *
 * @returns the titles; an empty list when the app has no database or the read fails
 */
async function fetchSavedTitles(): Promise<SavedTitle[]> {
  try {
    return await readSavedTitles();
  } catch {
    return [];
  }
}

/**
 * The read itself, for fetchSavedTitles.
 *
 * @returns the well-formed titles
 * @throws when the database can't be reached
 */
async function readSavedTitles(): Promise<SavedTitle[]> {
  // Step 1: the public read, as anyone (the function never returns who wrote the words).
  const client = await getSupabaseClient();
  if (client === null) return [];
  const { data, error } = await client.rpc('public_page_search_overrides');
  // A failed read gives no titles; it isn't worth an error on a public page, which keeps its own.
  if (error !== null || !Array.isArray(data)) return [];
  // Step 2: only well-formed rows.
  return data.flatMap((row) => {
    if (typeof row !== 'object' || row === null) return [];
    const value = row as Record<string, unknown>;
    const isWellFormed =
      typeof value.path === 'string' &&
      typeof value.language === 'string' &&
      typeof value.title === 'string';
    return isWellFormed ? [value as unknown as SavedTitle] : [];
  });
}

/**
 * The title staff wrote for the current page in a language, if any.
 *
 * @param language - the language the visitor reads the interface in ("ro", "en")
 * @returns the saved title (with "{{productName}}" still in it), or null to keep the automatic one
 */
export function usePageSearchOverride(language: string): string | null {
  const address = pageSearchAddressOf(useCurrentPath());
  // Only pages that take staff's words read the list, so the reader and the rest never do.
  const isOpen = takesPageSearchWords(address);
  const [titles, setTitles] = useState<SavedTitle[] | null>(null);
  useEffect(() => {
    if (!isOpen) return;
    // One read for the whole page load; later screens reuse it.
    savedTitlesRead ??= fetchSavedTitles();
    let isCurrent = true;
    void savedTitlesRead.then((rows) => {
      if (isCurrent) setTitles(rows);
    });
    return () => {
      isCurrent = false;
    };
  }, [isOpen]);
  if (!isOpen || titles === null) return null;
  const wanted = language.toLowerCase().split('-')[0];
  return titles.find((row) => row.path === address && row.language === wanted)?.title ?? null;
}

/**
 * The current page's path: the router's inside the app, the browser's outside it (a screen shown
 * on its own in a test).
 *
 * @returns the path, for example "/discover"
 */
function useCurrentPath(): string {
  // The answer never changes for one screen, so the hook below is always called or never.
  const isInRouter = useInRouterContext();
  return isInRouter ? useLocation().pathname : window.location.pathname;
}
