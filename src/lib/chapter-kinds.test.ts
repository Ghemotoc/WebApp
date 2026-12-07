/**
 * Tests for the kinds of chapter (src/lib/chapter-kinds.ts; bundle CHAPTER-KINDS, Robert, 30 Nov
 * 2026). It also reads supabase/schema.sql, the live schema, so the editor never offers a kind the
 * database would refuse, nor misses one it accepts.
 */
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import {
  chapterHeading,
  chapterPhrase,
  chapterKindOf,
  chapterKinds,
  chapterUnitOf,
} from './chapter-kinds';

/**
 * The kinds inside public.chapter_kinds() in the live schema.
 *
 * @returns the kinds in the order the schema lists them
 */
function databaseKinds(): string[] {
  const schema = readFileSync(resolve(process.cwd(), 'supabase/schema.sql'), 'utf8');
  const body = schema.slice(
    schema.indexOf('-- chapter-kinds:start'),
    schema.indexOf('-- chapter-kinds:end'),
  );
  return Array.from(body.matchAll(/'([a-z_]+)'/g), (match) => match[1] ?? '');
}

describe('the kinds of chapter', () => {
  it('is the same list the database accepts', () => {
    expect(databaseKinds()).toEqual([...chapterKinds]);
  });

  it('reads an unknown kind as a numbered chapter', () => {
    expect(chapterKindOf('prologue')).toBe('prologue');
    expect(chapterKindOf('dedication')).toBe('chapter');
    expect(chapterKindOf(null)).toBe('chapter');
  });

  it('numbers a chapter and names a prologue', () => {
    const english = createI18n('en');
    const inEnglish = english.t.bind(english);
    expect(chapterHeading(inEnglish, { kind: 'chapter', kindNumber: 3 })).toBe('Chapter 3');
    expect(chapterHeading(inEnglish, { kind: 'prologue', kindNumber: null })).toBe('Prologue');
    expect(chapterHeading(inEnglish, { kind: 'authors_note', kindNumber: null })).toBe(
      'Author’s note',
    );
    const romanian = createI18n('ro');
    const inRomanian = romanian.t.bind(romanian);
    expect(chapterHeading(inRomanian, { kind: 'chapter', kindNumber: 3 })).toBe('Capitolul 3');
    expect(chapterHeading(inRomanian, { kind: 'epilogue', kindNumber: null })).toBe('Epilog');
  });

  it('calls the parts of a Poetry story poems and keeps chapters everywhere else (board B19)', () => {
    expect(chapterUnitOf('poetry')).toBe('poem');
    expect(chapterUnitOf('fiction')).toBe('chapter');
    const english = createI18n('en');
    const inEnglish = english.t.bind(english);
    expect(chapterHeading(inEnglish, { kind: 'chapter', kindNumber: 3 }, 'poem')).toBe('Poem 3');
    // A prologue keeps its name in a book of poems.
    expect(chapterHeading(inEnglish, { kind: 'prologue', kindNumber: null }, 'poem')).toBe(
      'Prologue',
    );
    const romanian = createI18n('ro');
    const inRomanian = romanian.t.bind(romanian);
    expect(chapterHeading(inRomanian, { kind: 'chapter', kindNumber: 3 }, 'poem')).toBe('Poezia 3');
  });

  it('says "Next: chapter 2" for a chapter and "Next: Epilogue" for an epilogue', () => {
    const english = createI18n('en');
    const inEnglish = (key: string, options?: Record<string, unknown>) =>
      english.t(key.includes(':') ? key : `reading:${key}`, options);
    const keys = { numbered: 'reader.readNext', named: 'reader.readNextNamed' };
    expect(chapterPhrase(inEnglish, { kind: 'chapter', kindNumber: 2 }, keys)).toBe(
      'Next: chapter 2',
    );
    expect(chapterPhrase(inEnglish, { kind: 'epilogue', kindNumber: null }, keys)).toBe(
      'Next: Epilogue',
    );
  });
});
