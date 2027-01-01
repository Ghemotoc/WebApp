/**
 * Tests for reading a play's stored characters (LAYOUTS-2, S1-E1-29). Who runs it: `npm test`.
 * The reader's own check must agree with the schema the editor's form uses.
 */
import { describe, expect, it } from 'vitest';

import { castMemberSchema } from '@/schemas/playCast';

import { readStoredCast } from './readStoredCast';

/** Stored entries of every kind: whole, trimmed, without a note, too long and not a character. */
const entries: unknown[] = [
  { name: 'Ana', note: 'sings alto, sixteen' },
  { name: '  Ana  ', note: '  tired ' },
  { name: 'Ana' },
  { name: 'Ana', note: undefined },
  { name: 'Ana', note: null },
  { name: 'Ana', note: '', extra: 1 },
  { name: '   ' },
  { name: 'a'.repeat(40), note: 'b'.repeat(80) },
  { name: ` ${'a'.repeat(40)} ` },
  { name: 'a'.repeat(41) },
  { name: 'Ana', note: 'b'.repeat(81) },
  { name: 7 },
  { note: 'no name' },
  'Ana',
  null,
  ['Ana'],
];

describe('readStoredCast', () => {
  it.each(entries.map((entry) => [JSON.stringify(entry), entry]))(
    'reads %s as the form’s schema does',
    (_words, entry) => {
      const parsed = castMemberSchema.safeParse(entry);
      expect(readStoredCast([entry])).toEqual(parsed.success ? [parsed.data] : []);
    },
  );

  it('keeps the writer’s order and drops only what does not fit', () => {
    const stored = [{ name: 'Ion' }, { name: '' }, { name: 'Ana' }];
    expect(readStoredCast(stored).map((member) => member.name)).toEqual(['Ion', 'Ana']);
  });

  it('reads anything that is not a list as no characters', () => {
    expect(readStoredCast(null)).toEqual([]);
    expect(readStoredCast({ name: 'Ana' })).toEqual([]);
  });
});
