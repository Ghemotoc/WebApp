/**
 * Adds the text of the library of writing prompts (the "prompts" namespace) when one of its pages
 * first renders (S1-E11-129), so it stays out of every other page's first download.
 *
 * Who calls it: every component in src/features/prompts/components, through the two hooks. What it
 * calls: createNamespaceTranslations. The languages besides English and Romanian arrive with the rest
 * of the language's text.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import type { PromptsSay } from '@/lib/promptLibrary';
import englishPrompts from '@/locales/en/prompts.json';
import romanianPrompts from '@/locales/ro/prompts.json';

const promptsTranslations = createNamespaceTranslations('prompts', romanianPrompts, englishPrompts);

/**
 * useTranslation('prompts'), after making sure the texts are registered.
 *
 * @returns what useTranslation('prompts') returns: t and the i18n instance
 */
export const usePromptsTranslation = promptsTranslations.useNamespaceTranslation;

/**
 * The same texts for src/lib/promptLibrary.ts, which the server uses too and which puts a key
 * together from a kind and a topic ("topics.poem.nature.heading").
 *
 * @returns a function that reads a text by its key and fills its gaps
 */
export function usePromptsSay(): PromptsSay {
  const { t } = usePromptsTranslation();
  // The typed t knows each whole key; here the key is put together while the page runs.
  const readText = t as unknown as (key: string, values?: Record<string, string | number>) => string;
  return (key, values) => readText(key, values);
}
