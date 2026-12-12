/**
 * Adds the Reading settings bar's text (the "readingSettings" namespace: Paper, Night mode,
 * Typeface, Text size, Time left and More options; board B04) to the translations when one of
 * those first renders (bundle WIDE-1). The bar loads only when it is first shown, so its text stays out
 * of the chapter reader's first download and its script budget (e2e/reader-performance.spec.ts,
 * S1-E4-01b), as the editions namespace does. Aa's own name and the panel's title stay in
 * reading.json, because the bar draws them on every chapter.
 * Who calls it: ReadingSettingsBar, ReadingSettingsBarGroups, ReadingSettingsMoreRow, NightHours,
 * and TextSizeSlider, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishReadingSettings from '@/locales/en/readingSettings.json';
import romanianReadingSettings from '@/locales/ro/readingSettings.json';

const readingSettingsTranslations = createNamespaceTranslations(
  'readingSettings',
  romanianReadingSettings,
  englishReadingSettings,
);

/**
 * useTranslation('readingSettings'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the readingSettings namespace
 */
export const useReadingSettingsTranslation = readingSettingsTranslations.useNamespaceTranslation;
