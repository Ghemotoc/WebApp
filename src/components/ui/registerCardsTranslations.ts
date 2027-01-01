/**
 * Adds the words of a card that loads or didn't load (the "cards" namespace) when the first such
 * card renders (story S1-E20-08a). They stay out of the first page's download that way.
 * Who calls it: CardLoading and CardFailed, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/cards.json';
import romanianText from '@/locales/ro/cards.json';

const cardsTranslations = createNamespaceTranslations('cards', romanianText, englishText);

/**
 * useTranslation('cards'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the cards namespace
 */
export const useCardsTranslation = cardsTranslations.useNamespaceTranslation;
