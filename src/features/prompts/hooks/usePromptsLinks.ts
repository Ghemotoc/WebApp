/**
 * usePromptsLinks: addresses in the language of the page ("/sv/prompts" on the Swedish page), so
 * nobody changes language by following a link (S1-E11-129).
 *
 * Who calls it: the components with a link to another page of the prompts. What it calls: pathAtPlace.
 */
import { useTranslation } from 'react-i18next';

import { pathAtPlace } from '@/lib/websitePlace';

/**
 * Gives the function that puts the language in front of an address.
 *
 * @returns a function from "/prompts/poems" to "/sv/prompts/poems"; in English it stays as it is
 */
export function usePromptsLinks(): (path: string) => string {
  const { i18n } = useTranslation();
  return (path) => pathAtPlace({ country: '', language: i18n.language }, path);
}
