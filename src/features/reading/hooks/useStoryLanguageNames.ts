/**
 * useStoryLanguageNames: a classic in a language the browser can't name still shows that
 * language's name, not its code (story S1-E5-29).
 *
 * Who calls it: StoryPage and ChapterReaderPage. What it calls: useRareLanguageNames(), which
 * draws the page again once the names are here.
 */
import { useTranslation } from 'react-i18next';

import { useRareLanguageNames } from '@/lib/useRareLanguageNames';

import type { EditionFacts } from '../api/editions';

/**
 * Gets the names of a story's own language and of the one it was translated from.
 *
 * @param languageCode - the story's language; undefined while the page loads
 * @param edition - the story's facts as a translation, or null
 */
export function useStoryLanguageNames(
  languageCode: string | undefined,
  edition: Pick<EditionFacts, 'originalLanguage'> | null | undefined,
): void {
  const { i18n } = useTranslation();
  useRareLanguageNames([languageCode, edition?.originalLanguage], i18n.language);
}
