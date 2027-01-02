/**
 * The language mark for a text that still waits for its translation (story S1-E19-04).
 *
 * A screen reader reads a page in the page's language. A whole passage that is still in English
 * needs lang="en", or it is read with the wrong voice (WCAG 2.2, 3.1.2 Language of parts).
 * Who calls it: a component that shows a sentence or more of a text on the waiting list.
 * What it reads: src/locales/waiting-for-translation.json (server/waiting-texts.ts explains it).
 */
import waiting from '@/locales/waiting-for-translation.json';

/**
 * The lang attribute for one passage.
 *
 * @param entry - the text, as on the list: "writing:adult.note"
 * @param language - the language the page is read in
 * @returns "en" while the words shown are English; undefined otherwise, so no attribute is written
 */
export function waitingTextLanguage(entry: string, language: string): 'en' | undefined {
  const keys: string[] = waiting.keys;
  return language !== 'en' && keys.includes(entry) ? 'en' : undefined;
}
