/**
 * Adds the Canva texts (the "canva" namespace: the cover link in Story settings, the trip pages
 * at /canva/start and /canva/return, their stop rows, the Settings section and the "new cover is
 * here" note) to the translations when one of those screens first renders (bundle PREMIUM-2c).
 *
 * Why not in writing.json: writing.json travels with every first page, the chapter reader
 * included, and the reader's cold download has a script budget (e2e/reader-performance.spec.ts,
 * S1-E4-01b). Only a writer making a cover in Canva reads these texts, so they travel with those
 * screens instead, as the Manage chapters and Reading settings texts do.
 * Who calls it: the components in src/features/canva/components and ArrivedCoverNote, through
 * useCanvaTranslation(). What it calls: src/lib/namespace-translations.ts.
 */
import { useTranslation } from 'react-i18next';

import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishCanva from '@/locales/en/canva.json';
import romanianCanva from '@/locales/ro/canva.json';

const canvaTranslations = createNamespaceTranslations('canva', romanianCanva, englishCanva);

/**
 * Registers the Canva texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation(), or a test's)
 */
export const registerCanvaTranslations = canvaTranslations.register;

/**
 * useTranslation(['writing', 'canva']), after making sure the Canva texts are registered: a
 * "canva:" key reads canva.json (including the failure keys from lib/canvaMessages.ts), a plain
 * key reads writing.json.
 *
 * @returns what useTranslation returns: t and the i18n instance
 */
export function useCanvaTranslation() {
  // Step 1: add the Canva texts the first time any of these screens renders.
  canvaTranslations.useNamespaceTranslation();
  // Step 2: hand back helpers that read writing.json first and canva.json by prefix.
  return useTranslation(['writing', 'canva']);
}
