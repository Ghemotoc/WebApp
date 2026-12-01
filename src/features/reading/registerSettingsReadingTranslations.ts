/**
 * Adds the text of Settings › Reading (the "settingsReading" namespace: How chapters look, Reader
 * layout, Reading days and Offline reading; bundle READSET-1, board J34-SettingsReading) to the
 * translations when the group first renders, so Settings' other groups don't carry it. The choices
 * themselves (Paper, Typeface, Text size, Time left) reuse the reader's readingSettings namespace,
 * and the reading days' form reuses the Library's "habit" texts, so the words match everywhere.
 * Who calls it: the components in components/settings-page/, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishSettingsReading from '@/locales/en/settingsReading.json';
import romanianSettingsReading from '@/locales/ro/settingsReading.json';

const settingsReadingTranslations = createNamespaceTranslations(
  'settingsReading',
  romanianSettingsReading,
  englishSettingsReading,
);

/**
 * useTranslation('settingsReading'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the settingsReading namespace
 */
export const useSettingsReadingTranslation = settingsReadingTranslations.useNamespaceTranslation;
