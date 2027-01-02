/**
 * Adds the writer's texts for "Guess the title" (the "guessGame" namespace) to the translations when
 * the settings row or the page first renders (S1-E11-114), so they stay out of the first page's
 * download.
 * Who calls it: the components of this folder, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishGuessGame from '@/locales/en/guessGame.json';
import romanianGuessGame from '@/locales/ro/guessGame.json';

const guessGameTranslations = createNamespaceTranslations(
  'guessGame',
  romanianGuessGame,
  englishGuessGame,
);

/**
 * Registers the texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerGuessGameTranslations = guessGameTranslations.register;

/**
 * useTranslation('guessGame'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the guessGame namespace
 */
export const useGuessGameTranslation = guessGameTranslations.useNamespaceTranslation;
