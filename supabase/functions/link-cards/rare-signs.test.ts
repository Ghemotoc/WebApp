/**
 * Compares two lists of the same signs (S1-E5-56): the one the drawing knows from its fonts
 * (drawable-signs.ts) and the one the database looks for to find old pictures with an empty box
 * (link_card_has_rare_signs(), in the migration below).
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

import { fontsHold } from './drawable-signs.ts';

const migration = readFileSync(
  'supabase/migrations/20270205101640_s1_e5_56_link_cards_without_boxes.sql',
  'utf8',
);

/** The database's list as one expression: the quoted pieces, put together. */
const body = /as \$\$\n\s+select coalesce\(details([\s\S]*?)\$\$;/.exec(migration)?.[1] ?? '';
const databaseList = new RegExp(
  [...body.matchAll(/'([^']*\\u[^']*)'/g)].map(([, piece = '']) => piece).join(''),
  'u',
);

/** The blocks of signs that books in our letters use. */
const blocks: readonly (readonly [string, number, number])[] = [
  ['rare letters', 0x0250, 0x02ff],
  ['accents', 0x0300, 0x036f],
  ['punctuation, arrows and symbols', 0x2000, 0x2bff],
  ['long dashes', 0x2e00, 0x2e5d],
  ['joined letters', 0xfb00, 0xfb06],
];

/** Spaces of every width look right when they are drawn as a plain space; these are held by the fonts. */
const heldSpaces: readonly number[] = [0x2002, 0x2009, 0x202f];
/** An invisible sign that the drawing library leaves out by itself. */
const drawnAsNothing = 0x200b;

describe('the database looks for the signs that the fonts lack', () => {
  it.each(blocks)('in the block of %s', (_, first, last) => {
    const wrong: string[] = [];
    for (let code = first; code <= last; code += 1) {
      const sign = String.fromCodePoint(code);
      // A free place, and a pictograph, which has no picture of its own anyway.
      if (/\p{Cn}|\p{Extended_Pictographic}|\p{Script=Braille}/u.test(sign) || code === drawnAsNothing)
        continue;
      const isHeld = /\s/u.test(sign) ? heldSpaces.includes(code) : fontsHold(sign);
      if (databaseList.test(sign) === isHeld) wrong.push(code.toString(16));
    }
    expect(wrong).toEqual([]);
  });

  it('and never for the words of our ten languages', () => {
    const words = 'Țară, Ærø, l’été, Straße, ¿Qué?, Ελλάδα, Москва „Da“ – «no» — … “yes” ‘no’ € ™ №';
    expect(databaseList.test(words)).toBe(false);
    expect(databaseList.test('1801.\u2060—I')).toBe(true);
  });
});
