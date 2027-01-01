/**
 * Adds the words that lead to the writing prompts and the Writers' hub (the "promptLinks"
 * namespace): the menu, the footer, the account menu, Write, a new story and the hub's pages for a
 * visitor (story S1-E21-01). They stand apart from common.json because only the website has these
 * links: the apps have their own ways in.
 *
 * Who calls it: TopBar, Footer, AccountMenu, and the features/hub and features/writing components
 * that show such a link. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/promptLinks.json';
import romanianText from '@/locales/ro/promptLinks.json';

const promptLinksTranslations = createNamespaceTranslations(
  'promptLinks',
  romanianText,
  englishText,
);

/** The translation hook for these links: registers the words first, then reads them. */
export const usePromptLinksTranslation = promptLinksTranslations.useNamespaceTranslation;
