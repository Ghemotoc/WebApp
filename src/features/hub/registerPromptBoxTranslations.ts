/**
 * Adds the words of the box with this week's prompt (the "promptBox" namespace) when the page
 * /prompts first renders (story S1-E11-121). They stand apart from hub.json, because the box is
 * the website's own: the apps draw the prompt another way.
 *
 * Who calls it: WeekPromptSection and its parts, and PromptSection, through the hook. What it
 * calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/promptBox.json';
import romanianText from '@/locales/ro/promptBox.json';

const promptBoxTranslations = createNamespaceTranslations('promptBox', romanianText, englishText);

/** The translation hook for the box: registers the texts first, then reads them. */
export const usePromptBoxTranslation = promptBoxTranslations.useNamespaceTranslation;
