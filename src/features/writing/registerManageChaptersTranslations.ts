/**
 * Adds the Manage chapters texts (the "manageChapters" namespace: the chapter list, its row
 * actions, the move, rename and delete dialogs, Recently deleted and the chapter stats) to the
 * translations when one of those screens first renders (bundle PREMIUM-2a).
 *
 * Why not in writing.json: writing.json travels with every first page, the chapter reader
 * included, and the reader's cold download has a script budget (e2e/reader-performance.spec.ts,
 * S1-E4-01b). Only a writer managing a story's chapters reads these texts, so they travel with
 * those screens instead, as the editor's and the Reading settings panel's texts do.
 * Who calls it: the Manage chapters components in src/features/writing/components (ChapterList,
 * ChapterRowActions, ChapterStats and the rest), through useManageChaptersTranslation().
 * What it calls: src/lib/namespace-translations.ts.
 */
import { useTranslation } from 'react-i18next';

import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishManageChapters from '@/locales/en/manageChapters.json';
import romanianManageChapters from '@/locales/ro/manageChapters.json';

const manageChaptersTranslations = createNamespaceTranslations(
  'manageChapters',
  romanianManageChapters,
  englishManageChapters,
);

/**
 * Registers the Manage chapters texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation(), or a test's)
 */
export const registerManageChaptersTranslations = manageChaptersTranslations.register;

/**
 * useTranslation(['writing', 'manageChapters']), after making sure the Manage chapters texts are
 * registered: a plain key reads writing.json, a "manageChapters:" key reads manageChapters.json,
 * so a screen that shows both needs one hook.
 *
 * @returns what useTranslation returns: t and the i18n instance
 */
export function useManageChaptersTranslation() {
  // Step 1: add the Manage chapters texts the first time any of these screens renders.
  manageChaptersTranslations.useNamespaceTranslation();
  // Step 2: hand back helpers that read writing.json first and manageChapters.json by prefix.
  return useTranslation(['writing', 'manageChapters']);
}
