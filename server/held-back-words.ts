/**
 * What the word card does not show (story S1-E4-18a; Nora, SAFETY, 2 Jan 2027). Everybody sees
 * the same meanings, so nobody is asked for an age. Insults and sexual words otherwise stay.
 * Who uses it: server/word-meaning.ts. It calls nothing.
 */
import type { WordKind } from '../src/lib/dictionary-block.ts';

/** Words, in small letters, that show "no definition". */
export const heldBackWords: ReadonlySet<string> = new Set(
  [
    // Sex slang of no use to a reader.
    'blowbang camgirl chaturbate creampie cuckolding findom fuckhole instagay paypig pussyfuck',
    'sideboob sissification twimbos',
    // The definition insults a group, or doesn't say that the word is offensive today.
    'bispak gipsy gypsy homo mongolism negress negro retard retarded roma shirtlifter',
    'transvestic whoriental',
    // The definition makes a child or a young person the sexual one.
    'catamite lolita nymphet',
    // A first name that only shows an insult.
    'jerry mick mickey',
  ]
    .join(' ')
    .split(' '),
);

/** Single meanings that stay out, while the word's other meanings show. */
export const heldBackMeanings: readonly (readonly [word: string, kind: WordKind, start: string])[] =
  [
    ['come', 'n', 'the thick white fluid containing spermatozoa'],
    ['cock', 'n', 'obscene terms for penis'],
    ['goose', 'v', 'pinch in the buttocks'],
    ['hoe', 'n', 'A sexually loose woman'],
    ['hump', 'v', 'have sexual intercourse with'],
    ['puss', 'n', 'obscene terms for female genitals'],
    ['scarf', 'v', 'masturbate while strangling oneself'],
    ['screw', 'v', 'have sexual intercourse with'],
    ['slit', 'n', 'obscene terms for female genitals'],
    ['snatch', 'n', 'obscene terms for female genitals'],
    ['taco', 'n', '(ethnic slur) offensive term for a person of Mexican descent'],
    ['transvestite', 'a', 'receiving sexual gratification from wearing clothing'],
    ['romani', 'n', 'a member of a people with dark skin and hair'],
  ];
