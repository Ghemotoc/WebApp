/**
 * useAutomaticPageSearchWords: the automatic title and description of one page in one language,
 * for prefilling its fields on Staff › Website › Search and sharing (bundle SEO-META-1b).
 *
 * Who calls it: PageSearchWordsRow, once a row is open.
 * What it calls: api/staff/automaticPageSearchWords.ts, which reads the page's own first HTML.
 */
import { useQuery } from '@tanstack/react-query';

import { brand } from '@/config/brand';

import { fetchAutomaticPageSearchWords } from '../api/staff/automaticPageSearchWords';

/**
 * Reads a page's automatic words once per visit to the tab.
 *
 * @param path - the page's saved address
 * @param language - "en" or "ro"
 * @returns the query; its data is null when the page has no words in that language
 */
export function useAutomaticPageSearchWords(path: string, language: string) {
  return useQuery({
    queryKey: ['staff-automatic-page-search-words', path, language],
    retry: false,
    // The automatic words change only with a deploy or new stories: one read a visit is enough.
    staleTime: Infinity,
    queryFn: () => fetchAutomaticPageSearchWords(path, language, brand.productName),
  });
}
