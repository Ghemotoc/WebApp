/**
 * Adds the wide reader's text (the "readerWide" namespace: the chapter bar's Side panel button and
 * the Side panel row in Reading settings) to the translations when one of those first renders
 * (bundle WIDE-1; board B18-ReaderWide). Both show only on a window wide enough for a side
 * column, so the text stays out of the chapter reader's first download and its script budget
 * (e2e/reader-performance.spec.ts, S1-E4-01b), as the editions namespace does.
 * Who calls it: SidePanelControl and SidePanelChoice (ReadingSettingsChoices), through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishReaderWide from '@/locales/en/readerWide.json';
import romanianReaderWide from '@/locales/ro/readerWide.json';

const readerWideTranslations = createNamespaceTranslations(
  'readerWide',
  romanianReaderWide,
  englishReaderWide,
);

/**
 * useTranslation('readerWide'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the readerWide namespace
 */
export const useReaderWideTranslation = readerWideTranslations.useNamespaceTranslation;
