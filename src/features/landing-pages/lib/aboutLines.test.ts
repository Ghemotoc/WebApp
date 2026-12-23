/**
 * Tests for the About us page's line formats (ABOUT-3, board v5.8): each list field is one item a
 * line, its parts split by "|", and a line that doesn't fit its format is left out, as
 * landing_about_problems() refuses it before publishing.
 */
import { describe, expect, it } from 'vitest';

import {
  boldParts,
  countableValue,
  paragraphsOf,
  parseGoals,
  parseIconFacts,
  parseIconTiles,
  parseMeanings,
  parseNumbers,
  parseSources,
  parseStops,
  parseValues,
} from './aboutLines';
import { aboutTintOf } from './aboutTints';

describe('the About us line formats', () => {
  it('reads three values with their photo and credit, and drops a line with an unknown photo', () => {
    const values = parseValues(
      'Creatively free | Write what you mean | notebook | Photo by A\nPrivacy | words | beach | B',
    );
    expect(values).toEqual([
      {
        title: 'Creatively free',
        words: 'Write what you mean',
        photo: 'notebook',
        credit: 'Photo by A',
      },
    ]);
  });

  it('reads the name meanings with a known picture only', () => {
    expect(parseMeanings('Ghem | a small ball of yarn | yarn\nPuf | ball of fluff | dog')).toEqual([
      { name: 'Ghem', meaning: 'a small ball of yarn', picture: 'yarn' },
    ]);
  });

  it('reads facts and tiles with a known icon only', () => {
    expect(parseIconFacts('globe | Romanian in Sweden\nrocket | no such icon')).toEqual([
      { icon: 'globe', title: '', words: 'Romanian in Sweden' },
    ]);
    expect(
      parseIconTiles('no_ai | No AI training | Stories stay yours\nkey |  | no title'),
    ).toEqual([{ icon: 'no_ai', title: 'No AI training', words: 'Stories stay yours' }]);
  });

  it('reads numbers, and sources only with an https address', () => {
    expect(parseNumbers('754 m | adults who can’t read\n | empty value')).toEqual([
      { value: '754 m', words: 'adults who can’t read' },
    ]);
    expect(parseSources('UN | https://www.un.org/x\nOld | http://example.test')).toEqual([
      { label: 'UN', address: 'https://www.un.org/x' },
    ]);
  });

  it('reads the UN goals with one of the five goal numbers only', () => {
    expect(
      parseGoals('4 | Quality education | **4.6** literacy\n7 | Clean energy | not ours'),
    ).toEqual([{ number: '4', name: 'Quality education', words: '**4.6** literacy' }]);
  });

  it('marks today’s stop only when its last part is exactly "now"', () => {
    const stops = parseStops(
      'pen | Age 14 | A forum | words\npin | Stage 1 | The platform | words | now\nnews | Stage 2 | Newsroom | words | Now',
    );
    expect(stops.map((stop) => stop.isNow)).toEqual([false, true, false]);
    expect(stops[1]).toMatchObject({ icon: 'pin', when: 'Stage 1', title: 'The platform' });
  });

  it('draws the map pin for a stop saved with the old sparkle icon', () => {
    expect(parseStops('spark | Stage 1 | The platform | words | now')[0]?.icon).toBe('pin');
  });

  it('splits bold parts, and leaves an unclosed ** as written', () => {
    expect(boldParts('A **queer** founder')).toEqual([
      { text: 'A ', isBold: false },
      { text: 'queer', isBold: true },
      { text: ' founder', isBold: false },
    ]);
    expect(boldParts('A **queer founder')).toEqual([{ text: 'A **queer founder', isBold: false }]);
  });

  it('counts up plain numbers with a short suffix only', () => {
    expect(countableValue('754 m')).toEqual({ end: 754, suffix: ' m' });
    expect(countableValue('28')).toEqual({ end: 28, suffix: '' });
    expect(countableValue('1 in 3')).toBeNull();
  });

  it('keeps one paragraph a line and gives the tints in turn', () => {
    expect(paragraphsOf('First.\n\n Second. ')).toEqual(['First.', 'Second.']);
    expect([0, 1, 2, 3, 4].map(aboutTintOf)).toEqual([
      'bg-card-sky',
      'bg-card-pink',
      'bg-card-yellow',
      'bg-card-lilac',
      'bg-card-sky',
    ]);
  });
});
