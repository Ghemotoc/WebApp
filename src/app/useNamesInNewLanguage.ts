/**
 * useNamesInNewLanguage: reads the lists and story pages again when the reader switches language
 * (story S1-E18-29).
 *
 * Why: a classic without a known author has a description there ("Hindu scripture"), and it is
 * translated as the database's answer comes in (src/lib/classicAuthorName.ts). Answers already on
 * the page keep the old language's words, so they are asked for again.
 * Who calls it: AppProviders. What it calls: i18next's languageChanged event and the query cache.
 */
import type { QueryClient } from '@tanstack/react-query';
import type { i18n as I18nInstance } from 'i18next';
import { useEffect } from 'react';

/**
 * The first word of every query key whose answer shows a classic's author. Queries with the
 * language in their key, such as the landing passage, ask again on their own.
 */
const keysWithAuthors = new Set<unknown>([
  'story-list',
  'story-page',
  'story-preview',
  'reader-chapter',
  'discover-cards',
  'library',
  'suggestions',
  'about-cover-wall',
]);

/**
 * Marks those answers as old at every change of language; the ones on screen are read again.
 *
 * @param queryClient - the app's data cache
 * @param i18n - the app's translation instance
 */
export function useNamesInNewLanguage(queryClient: QueryClient, i18n: I18nInstance): void {
  useEffect(() => {
    /** Asks again for what shows an author, and for nothing else. */
    const readAgain = () => {
      void queryClient.invalidateQueries({
        predicate: (query) => keysWithAuthors.has(query.queryKey[0]),
      });
    };
    i18n.on('languageChanged', readAgain);
    return () => i18n.off('languageChanged', readAgain);
  }, [queryClient, i18n]);
}
