/**
 * Adds the Reading settings panel's text (the "readingSettings" namespace: Paper, Night mode,
 * Typeface, Text size, Time left, More options and, on wide windows, the Side panel row and the
 * chapter bar's Side panel button) to the translations when one of those first renders (bundle
 * WIDE-1). The panel and the button load only when they are first shown, so their text stays out
 * of the chapter reader's first download and its script budget (e2e/reader-performance.spec.ts,
 * S1-E4-01b), as the editions namespace does. Aa's own name and the panel's title stay in
 * reading.json, because the bar draws them on every chapter.
 * Who calls it: ReadingSettingsBar, ReadingSettingsBarGroups, ReadingSettingsMoreRow, NightHours,
 * TextSizeSlider and SidePanelControl, through the hook.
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
