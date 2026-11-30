/**
 * Tests for the list of every language a story may be written in (src/lib/world-languages.ts;
 * story S1-E3-01, Robert, 26 Nov 2026; bundle RTL-2, Robert, 30 Nov 2026: any ISO 639-3
 * language, shown "Venetian (vec)").
 * Who runs it: Vitest, in CI and in `npm test`.
 * It also reads supabase/schema.sql, the live schema, so the picker never offers a language the
 * database would refuse, nor misses one it accepts.
 */
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { describe, expect, it } from 'vitest';

import {
  worldLanguageChoices,
  worldLanguageCodes,
  worldLanguageEnglishName,
} from './world-languages';

/**
 * The codes inside public.world_language_codes() in the live schema.
 *
 * @returns the codes in the order the schema lists them
 */
function databaseCodes(): string[] {
  const schema = readFileSync(resolve(process.cwd(), 'supabase/schema.sql'), 'utf8');
  const start = schema.indexOf('-- world-language-codes:start');
  const end = schema.indexOf('-- world-language-codes:end');
  const body = schema.slice(start, end);
  return Array.from(body.matchAll(/'([a-z]{2,3})'/g), (match) => match[1] ?? '');
}

describe('the languages a story may be written in', () => {
  it('holds every ISO 639-3 language once, in code order', () => {
    expect(worldLanguageCodes).toHaveLength(7863);
    expect(new Set(worldLanguageCodes).size).toBe(worldLanguageCodes.length);
    expect([...worldLanguageCodes].sort()).toEqual(worldLanguageCodes);
  });

  it('keeps two-letter codes where ISO 639-1 has one, and three letters for the rest', () => {
    for (const code of ['ro', 'en', 'he', 'yi', 'fa', 'ar', 'zh', 'sv']) {
      expect(worldLanguageCodes).toContain(code);
    }
    for (const code of ['vec', 'nds', 'rup', 'prs', 'lld']) {
      expect(worldLanguageCodes).toContain(code);
    }
    // A language with a two-letter code never comes back under its three-letter one.
    expect(worldLanguageCodes).not.toContain('heb');
    expect(worldLanguageCodes).not.toContain('ron');
  });

  it('leaves out the codes that name no language', () => {
    for (const code of ['mis', 'mul', 'und', 'zxx', 'bh']) {
      expect(worldLanguageCodes).not.toContain(code);
    }
  });

  it('shows each language as "Name (code)"', () => {
    const english = worldLanguageChoices('en');
    expect(english.find((choice) => choice.code === 'vec')?.label).toBe('Venetian (vec)');
    expect(english.find((choice) => choice.code === 'rup')?.label).toBe('Aromanian (rup)');
    const romanian = worldLanguageChoices('ro');
    expect(romanian.find((choice) => choice.code === 'vec')?.label).toBe('Venetă (vec)');
  });

  it('names a language the browser does not know by its ISO English name, never a bare code', () => {
    expect(worldLanguageEnglishName('lld')).toBe('Ladin');
    for (const interfaceLanguage of ['ro', 'en']) {
      for (const choice of worldLanguageChoices(interfaceLanguage)) {
        expect(choice.label).not.toBe(`${choice.code} (${choice.code})`);
      }
    }
  });

  it('builds the long list once per interface language', () => {
    expect(worldLanguageChoices('en')).toBe(worldLanguageChoices('en'));
  });

  it('is the same list the database accepts', () => {
    expect(databaseCodes()).toEqual(worldLanguageCodes);
  });
});
