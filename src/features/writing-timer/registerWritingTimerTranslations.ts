/**
 * Adds the timer's words (the "writingTimer" namespace) when one of its parts first renders
 * (story S1-E3-30), so they load with the chapter editor and never with a first page.
 *
 * Who calls it: this folder's components, through the hook. What it calls:
 * src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/writingTimer.json';
import romanianText from '@/locales/ro/writingTimer.json';

const timerTranslations = createNamespaceTranslations('writingTimer', romanianText, englishText);

/** The translation hook for the timer: registers the texts first, then reads them. */
export const useTimerTranslation = timerTranslations.useNamespaceTranslation;
