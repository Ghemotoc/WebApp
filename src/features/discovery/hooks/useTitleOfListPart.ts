/**
 * useTitleOfListPart: the tab title of a later part of a list, "Poetry · Page 3" (S1-E5-35), the
 * words the server writes into the first HTML (server/list-part-title.ts).
 *
 * Who calls it: StoryListPage. What it calls: the "pageNumbers" texts.
 */
import { usePageNumbersTranslation } from '../registerPageNumbersTranslations';

/**
 * A list's title with the number of its part.
 *
 * @param title - the list's title
 * @param page - the page the address names, 1 for the first, or null for a list without page numbers
 * @returns the title alone on the first page, else with "Page <number>" behind it
 */
export function useTitleOfListPart(title: string, page: number | null): string {
  const { t } = usePageNumbersTranslation();
  // While the list's name is still on its way there is nothing to number.
  if (title === '' || page === null || page === 1) return title;
  return `${title} · ${t('page', { number: page })}`;
}
