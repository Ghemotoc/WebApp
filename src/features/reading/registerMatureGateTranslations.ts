/**
 * Adds the mature gate's texts (the "matureGate" namespace: the frosted gate's question, buttons
 * and lines; story MATURE-1, boards B23 and B23b) to the translations the first time the gate
 * renders.
 *
 * Why not in the reading namespace: the Romanian reading texts travel in the chapter reader's
 * first download, which sits at its budget (scripts/check-bundle-size.ts,
 * e2e/reader-performance.spec.ts). The gate shows only on mature works and historical documents,
 * and it is a lazy chunk already, so its words travel with it instead, both languages together
 * (FONTS-SCRIPTS moved them to make room for the story fonts' loader). Same pattern as the
 * historical document texts (registerHistoricalTranslations.ts).
 * Who calls it: MatureGate and HistoricalGateParts, through useMatureGateTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishMatureGate from '@/locales/en/matureGate.json';
import romanianMatureGate from '@/locales/ro/matureGate.json';

const matureGateTranslations = createNamespaceTranslations(
  'matureGate',
  romanianMatureGate,
  englishMatureGate,
);

/**
 * useTranslation('matureGate'), after making sure the texts are registered.
 *
 * @returns what useTranslation('matureGate') returns: t and the i18n instance
 */
export const useMatureGateTranslation = matureGateTranslations.useNamespaceTranslation;
