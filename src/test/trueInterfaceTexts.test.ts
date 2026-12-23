/**
 * trueInterfaceTexts: wrong statements that once stood in the interface texts don't come back
 * (S1-E14-13, S1-E11-88; LEGAL thread, 23 Dec 2026).
 *
 * Why:
 * - the age at which a parent must agree differs by country (GDPR art. 8 and each country's own
 *   law), so a text about a parent's yes never names an age. The rule that adults can't message
 *   anyone under 16 is the same everywhere, so those texts may name it;
 * - members pass an age check only in some countries, so a parent never reads that every member did;
 * - the full check of every classic against its source has not been done yet;
 * - we never ask for a real name, but a pen name can be one, so "no real names are stored" is wrong;
 * - the early members' offer ends on 31 January 2027, and a date without its year misleads.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** The files that speak about a parent's yes. */
const parentFiles = ['parentConsent.json', 'privacy.json', 'appProfile.json', 'email.json'];

/** A fixed age for a parent's yes, in English and Romanian. */
const fixedAge = /under 16|sub 16/i;

/** The texts about messages between adults and under-16s, where the age is right. */
const isAboutMessages = /adults can never message|adulții nu pot scrie niciodată/i;

/** Every text in a locale file, whatever its depth. */
function textsOf(value: unknown): string[] {
  if (typeof value === 'string') return [value];
  if (value === null || typeof value !== 'object') return [];
  return Object.values(value).flatMap(textsOf);
}

/** The texts of one locale file, such as ('en', 'email.json'). */
function fileTexts(language: string, file: string): string[] {
  const path = join(process.cwd(), 'src', 'locales', language, file);
  return textsOf(JSON.parse(readFileSync(path, 'utf8')));
}

/** The texts of every locale file of one language. */
function languageTexts(language: string): string[] {
  const files = readdirSync(join(process.cwd(), 'src', 'locales', language));
  return files
    .filter((name) => name.endsWith('.json'))
    .flatMap((file) => fileTexts(language, file));
}

describe.each(['en', 'ro'])('interface texts that must stay true (%s)', (language) => {
  it("names no fixed age for a parent's yes", () => {
    const texts = parentFiles.flatMap((file) => fileTexts(language, file));
    const offenders = texts.filter((text) => fixedAge.test(text) && !isAboutMessages.test(text));
    expect(offenders).toEqual([]);
  });

  it('never tells a parent that the member passed an age check', () => {
    const wrong = /passed an age check|trecut verificarea vârstei/i;
    expect(fileTexts(language, 'parentConsent.json').filter((text) => wrong.test(text))).toEqual(
      [],
    );
  });

  it("doesn't say that every classic was checked word for word", () => {
    const wrong =
      /(checked|matched) word for word|every word checked|verificat[eă]? cuvânt cu cuvânt|fiecare cuvânt verificat/i;
    expect(languageTexts(language).filter((text) => wrong.test(text))).toEqual([]);
  });

  it("doesn't say that no real names are stored", () => {
    const wrong = /no real names are stored|nu se păstrează nume reale/i;
    expect(languageTexts(language).filter((text) => wrong.test(text))).toEqual([]);
  });

  it('gives the last day of the offer with its year', () => {
    const wrong = /by 31 January(?! 2027)|31 ianuarie(?! 2027)/i;
    expect(languageTexts(language).filter((text) => wrong.test(text))).toEqual([]);
  });
});
