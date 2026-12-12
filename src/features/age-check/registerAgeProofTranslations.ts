/**
 * Adds the text of the proof-of-age screens (the "ageProof" namespace) to the translations when
 * one of them first renders (DIDIT-1b; the pattern of registerParentConsentTranslations.ts). Only
 * a member whose age didn't match, a parent or guardian with a link, and staff deciding see it, so
 * the text stays out of the first page's download.
 * Who calls it: the proof-of-age components of this folder, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishAgeProof from '@/locales/en/ageProof.json';
import romanianAgeProof from '@/locales/ro/ageProof.json';

const ageProofTranslations = createNamespaceTranslations(
  'ageProof',
  romanianAgeProof,
  englishAgeProof,
);

/**
 * useTranslation('ageProof'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the ageProof namespace
 */
export const useAgeProofTranslation = ageProofTranslations.useNamespaceTranslation;
