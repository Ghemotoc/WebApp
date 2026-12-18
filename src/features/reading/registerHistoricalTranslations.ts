/**
 * Adds a historical document's texts (the "historicalDocument" namespace: the gate's words, the
 * context note and the side note; story HISTDOC-1, board B25) to the translations the first time
 * one of its pieces renders.
 *
 * Why not in the reading namespace: the Romanian reading texts travel in the chapter reader's
 * first download, which sits at its budget (scripts/check-bundle-size.ts,
 * e2e/reader-performance.spec.ts). These words show only on the few historical documents, so they
 * travel with the lazy gate and notes instead, both languages together. Same pattern as the
 * sketch texts (src/features/website/registerSketchTranslations.ts).
 * Who calls it: MatureGate, HistoricalGateParts, HistoricalContextNote and HistoricalSideNote,
 * through useHistoricalTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishHistorical from '@/locales/en/historicalDocument.json';
import romanianHistorical from '@/locales/ro/historicalDocument.json';

const historicalTranslations = createNamespaceTranslations(
  'historicalDocument',
  romanianHistorical,
  englishHistorical,
);

/**
 * useTranslation('historicalDocument'), after making sure the texts are registered.
 *
 * @returns what useTranslation('historicalDocument') returns: t and the i18n instance
 */
export const useHistoricalTranslation = historicalTranslations.useNamespaceTranslation;
