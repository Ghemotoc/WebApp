/**
 * Adds the text of a classic's Download (the "classicDownload" namespace) when its button first
 * renders (story S1-E5-31): the button, the dialog and the words printed in the file.
 *
 * Who calls it: every component and hook in this folder, through useClassicDownloadTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/classicDownload.json';
import romanianText from '@/locales/ro/classicDownload.json';

const classicDownloadTranslations = createNamespaceTranslations(
  'classicDownload',
  romanianText,
  englishText,
);

/** Registers the texts once; calling it again does nothing. */
export const registerClassicDownloadTranslations = classicDownloadTranslations.register;

/** The translation hook for this folder: registers the texts first, then reads them. */
export const useClassicDownloadTranslation = classicDownloadTranslations.useNamespaceTranslation;
