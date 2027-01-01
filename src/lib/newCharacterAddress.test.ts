/** Tests the addresses between the names' pages and the Story Atlas (S1-E21-10). */
import { describe, expect, it } from 'vitest';

import {
  nameFromAddress,
  newCharacterPath,
  newStoryForCharacterPath,
  pathToUseName,
} from './newCharacterAddress';

/** The name an address carries, read the way the page reads it. */
const nameIn = (path: string) =>
  nameFromAddress(new URL(path, 'https://site.example').searchParams.get('name'));

describe('the address of a name somebody picked', () => {
  it.each(['Ylva', 'Anne-Marie', "D'Arcy", 'آرون', 'さくら', 'A & B?'])(
    'brings %s to the page unchanged',
    (name) => {
      expect(nameIn(newCharacterPath(name))).toBe(name);
      expect(nameIn(newStoryForCharacterPath(name))).toBe(name);
    },
  );

  it('sends a visitor to sign up first, and then to the same page', () => {
    const next = new URL(pathToUseName('Ylva', false), 'https://site.example').searchParams;
    expect(next.get('next')).toBe(pathToUseName('Ylva', true));
  });

  it('leaves out a name that a character can’t have', () => {
    expect(nameFromAddress(null)).toBe('');
    expect(nameFromAddress('a'.repeat(121))).toBe('');
    expect(nameFromAddress('Yl\u0000va')).toBe('');
    expect(nameFromAddress('  Ylva ')).toBe('Ylva');
  });
});
