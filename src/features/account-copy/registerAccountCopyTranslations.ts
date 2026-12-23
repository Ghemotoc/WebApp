/**
 * Adds the text of a banned person's data copy page (the "accountCopy" namespace) to the translations
 * when the page first renders (S1-E13-10). It travels with this folder, because nobody else needs it.
 * Who calls it: this folder's components, through useAccountCopyTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishAccountCopy from '@/locales/en/accountCopy.json';
import romanianAccountCopy from '@/locales/ro/accountCopy.json';

const accountCopyTranslations = createNamespaceTranslations(
  'accountCopy',
  romanianAccountCopy,
  englishAccountCopy,
);

/**
 * The translation hook for this folder: registers the texts first, then reads them.
 *
 * @returns useTranslation('accountCopy')
 */
export const useAccountCopyTranslation = accountCopyTranslations.useNamespaceTranslation;
