/**
 * Tests for lib/actNames.ts (story S1-E17-36).
 */
import { describe, expect, it } from 'vitest';

import { shownActName } from './actNames';

/** "Actul 2", the way the Romanian texts number an act. */
const inRomanian = (_key: string, { number }: { number: number }) => `Actul ${number}`;

describe('shownActName', () => {
  it('an act the writer has not named shows its number in their language', () => {
    expect(shownActName('Act I', 1, inRomanian)).toBe('Actul 1');
    expect(shownActName('Act III', 2, inRomanian)).toBe('Actul 2');
  });

  it('an act the writer named keeps its name', () => {
    expect(shownActName('Fifteen', 1, inRomanian)).toBe('Fifteen');
  });
});
