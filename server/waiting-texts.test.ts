/**
 * Tests for texts that wait for their translation (story S1-E19-04): the filling, the check's view
 * of the list and the plugin. Each test builds its own small locale folder.
 */
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { checkLocales, checkWaitingList } from '../scripts/check-i18n-keys';
import { otherLanguages } from '../scripts/check-other-languages';

import { fillWaitingTexts, readFilledLocale } from './waiting-texts';

let folder = '';

/** Writes one file of the small locale folder. */
function write(path: string, contents: unknown): void {
  mkdirSync(join(folder, path, '..'), { recursive: true });
  writeFileSync(join(folder, path), JSON.stringify(contents));
}

/** Writes the waiting list. */
function list(...keys: string[]): void {
  write('waiting-for-translation.json', { keys });
}

beforeEach(() => {
  folder = mkdtempSync(join(tmpdir(), 'waiting-'));
  write('en/writing.json', { adult: { note: 'Adults only', title: 'Adult' } });
  write('ro/writing.json', { adult: { title: 'Adulți' } });
  list('writing:adult.note');
});

afterEach(() => rmSync(folder, { recursive: true, force: true }));

describe('a text that waits for its translation', () => {
  it('reads in English where a language has no words yet', () => {
    expect(readFilledLocale(folder, 'ro', 'writing')).toEqual({
      adult: { title: 'Adulți', note: 'Adults only' },
    });
  });

  it('keeps the words a language already has', () => {
    write('ro/writing.json', { adult: { title: 'Adulți', note: 'Doar adulți' } });
    expect(readFilledLocale(folder, 'ro', 'writing')).toEqual({
      adult: { title: 'Adulți', note: 'Doar adulți' },
    });
  });

  it('gives a plural every form the language uses', () => {
    const english = { days_one: '{{count}} day', days_other: '{{count}} days' };
    const waitingKeys = ['writing:days_one', 'writing:days_other'];
    const filled = fillWaitingTexts(
      {},
      { language: 'ro', namespace: 'writing', english, waitingKeys },
    );
    expect(filled).toEqual({
      days_one: '{{count}} day',
      days_few: '{{count}} days',
      days_other: '{{count}} days',
    });
  });

  it('writes the plural forms in the same order, whatever order the computer names them in', () => {
    const english = { days_one: '{{count}} day', days_other: '{{count}} days' };
    const waitingKeys = ['writing:days_one', 'writing:days_other'];
    const keysInFrench = () =>
      Object.keys(
        fillWaitingTexts({}, { language: 'fr', namespace: 'writing', english, waitingKeys }),
      );
    // One Node version says "many, one, other" for French, another says "one, many, other".
    const options = new Intl.PluralRules('fr').resolvedOptions();
    const spy = vi.spyOn(Intl.PluralRules.prototype, 'resolvedOptions');
    for (const pluralCategories of [
      ['many', 'one', 'other'],
      ['one', 'many', 'other'],
    ] as Intl.LDMLPluralRule[][]) {
      spy.mockReturnValue({ ...options, pluralCategories });
      expect(keysInFrench()).toEqual(['days_one', 'days_many', 'days_other']);
    }
    spy.mockRestore();
  });

  it('passes the check when it is on the list and fails when it is not', () => {
    expect(checkLocales(folder)).toEqual([]);
    list();
    expect(checkLocales(folder)).toEqual(['writing.json: "adult.note" is missing in ro']);
  });

  it('is named by the check once every language has it', () => {
    for (const language of ['ro', ...otherLanguages]) {
      write(`${language}/writing.json`, { adult: { title: 'x', note: 'x' } });
    }
    expect(checkWaitingList(folder)).toEqual([
      'waiting-for-translation.json: "writing:adult.note" has every language now; take it off the list',
    ]);
  });

  it('is refused when it is not an English text, or the server writes it', () => {
    write('en/email.json', { subject: 'Hello' });
    list('writing:nothing', 'email:subject');
    expect(checkWaitingList(folder)).toHaveLength(2);
  });

  it('is refused in a file that goes out in every language together', () => {
    write('en/reporting.json', { dialog: { title: 'Report' } });
    list('reporting:dialog.title');
    expect(checkWaitingList(folder)).toEqual([
      'waiting-for-translation.json: "reporting:dialog.title" can\'t wait: this text goes out in every language together',
    ]);
  });

  it('is refused by its key in a file that also holds other texts', () => {
    write('en/account.json', { ageCheck: { heading: 'Confirm age' }, setup: { title: 'Name' } });
    list('account:ageCheck.heading', 'account:setup.title');
    expect(checkWaitingList(folder)).toEqual([
      'waiting-for-translation.json: "account:ageCheck.heading" can\'t wait: this text goes out in every language together',
    ]);
  });
});
