/**
 * The link cards' own words in every language of the site (S1-E18-36; Robert, 24 Dec 2026: "The link
 * previews also need to be localised and translated"; the cards knew Romanian and English before).
 *
 * The words are the site's locale files, src/locales/<language>/linkCards.json, so a change of copy
 * reaches the cards with the next deploy. A new language of the site needs one more import and
 * one more line here: the type check fails until it has them.
 * Who calls it: index.ts, for the worker, and the drawing tests. What it calls: nothing.
 */
import danishWords from '../../../src/locales/da/linkCards.json' with { type: 'json' };
import germanWords from '../../../src/locales/de/linkCards.json' with { type: 'json' };
import englishWords from '../../../src/locales/en/linkCards.json' with { type: 'json' };
import spanishWords from '../../../src/locales/es/linkCards.json' with { type: 'json' };
import frenchWords from '../../../src/locales/fr/linkCards.json' with { type: 'json' };
import italianWords from '../../../src/locales/it/linkCards.json' with { type: 'json' };
import norwegianWords from '../../../src/locales/nb/linkCards.json' with { type: 'json' };
import portugueseWords from '../../../src/locales/pt/linkCards.json' with { type: 'json' };
import romanianWords from '../../../src/locales/ro/linkCards.json' with { type: 'json' };
import swedishWords from '../../../src/locales/sv/linkCards.json' with { type: 'json' };

import type { CardWords, CardWordsByLanguage } from './cards.ts';

/** The card words of each language. */
export const cardWordsByLanguage: CardWordsByLanguage = {
  en: englishWords,
  ro: romanianWords,
  sv: swedishWords,
  nb: norwegianWords,
  da: danishWords,
  de: germanWords,
  fr: frenchWords,
  es: spanishWords,
  it: italianWords,
  pt: portugueseWords,
} satisfies Record<string, CardWords>;
