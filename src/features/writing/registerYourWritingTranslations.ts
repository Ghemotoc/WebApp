/**
 * Adds the texts of the Writing page (the "yourWriting" namespace: its heading and lead, Story by
 * story, the numbers and comments, and what a writer without a story sees) to the translations when
 * that page first renders (S1-E11-105).
 *
 * Why not in writing.json: writing.json travels with every first page, the chapter reader
 * included, and the reader's cold download has a script budget (e2e/reader-performance.spec.ts,
 * S1-E4-01b). Only a writer on /write reads these texts, so they travel with that page instead, as
 * the Manage chapters texts do.
 * Who calls it: the components of the Writing page and the Comments page beside it in
 * src/features/writing/components (YourWritingPage, StoryByStory, DashboardTotals, WriteEmptyState
 * and the rest), through useYourWritingTranslation().
 * What it calls: src/lib/namespace-translations.ts.
 */
import { useTranslation } from 'react-i18next';

import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishYourWriting from '@/locales/en/yourWriting.json';
import romanianYourWriting from '@/locales/ro/yourWriting.json';

const yourWritingTranslations = createNamespaceTranslations(
  'yourWriting',
  romanianYourWriting,
  englishYourWriting,
);

/**
 * useTranslation(['writing', 'yourWriting']), after making sure the Writing page's texts are
 * registered: a plain key reads writing.json, a "yourWriting:" key reads yourWriting.json.
 *
 * @returns what useTranslation returns: t and the i18n instance
 */
export function useYourWritingTranslation() {
  // Step 1: add the page's texts the first time one of its parts renders.
  yourWritingTranslations.useNamespaceTranslation();
  // Step 2: hand back helpers that read writing.json first and yourWriting.json by prefix.
  return useTranslation(['writing', 'yourWriting']);
}
