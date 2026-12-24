/**
 * Tests for the check on the languages after English and Romanian (story S1-E18-01; the first two
 * began in bundle MARKETS-2, part a).
 * What they call: compareLanguage() and keysNeededIn() from ./check-other-languages.
 */
import { describe, expect, it } from 'vitest';

import { flattenTranslations } from './check-i18n-keys';
import { compareLanguage, keysNeededIn, otherLanguages } from './check-other-languages';

/** One locale file as the check reads it: its name and its texts. */
function files(namespace: string, texts: Parameters<typeof flattenTranslations>[0]) {
  return new Map([[namespace, flattenTranslations(texts)]]);
}

describe('the check on the other languages', () => {
  it('covers the eight languages after English and Romanian', () => {
    expect(otherLanguages).toEqual(['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']);
  });

  it('a file that is only part done gives a warning until its language is complete', () => {
    const findings = compareLanguage(
      'sv',
      files('common', { save: 'Spara' }),
      files('common', { save: 'Save', cancel: 'Cancel' }),
      false,
    );

    expect(findings.problems).toEqual([]);
    expect(findings.warnings).toEqual([
      'sv/common.json: 1 of 2 texts not translated yet (they read in English), first "cancel"',
    ]);
  });

  it('a missing text fails the check once the language is marked complete', () => {
    const english = files('common', { save: 'Save', cancel: 'Cancel' });

    const findings = compareLanguage('sv', files('common', { save: 'Spara' }), english, true);

    expect(findings.problems).toHaveLength(1);
    expect(findings.problems[0]).toContain('first "cancel"');
  });

  it('a Swedish key that English doesn’t have fails the check', () => {
    const swedish = files('common', { save: 'Spara', sav: 'Spara' });

    expect(compareLanguage('sv', swedish, files('common', { save: 'Save' })).problems).toEqual([
      'sv/common.json has "sav", which en doesn\'t',
    ]);
  });

  it('a misspelt placeholder fails the check, a left-out one is a warning', () => {
    const english = files('common', { by: 'by {{name}}', kind: '{{article}} {{kind}}' });
    const swedish = files('common', { by: 'av {{namn}}', kind: '{{kind}}' });

    const findings = compareLanguage('sv', swedish, english);

    expect(findings.problems).toEqual(['sv/common.json: "by" has {{namn}}, which en doesn\'t']);
    expect(findings.warnings).toEqual([
      'sv/common.json: "by" leaves out {{name}}',
      'sv/common.json: "kind" leaves out {{article}}',
    ]);
  });

  it('asks each language for its own plural forms, not the English ones', () => {
    const english = flattenTranslations({
      words_one: '{{count}} word',
      words_other: '{{count}} words',
    });

    expect([...keysNeededIn('sv', 'common', english)]).toEqual(['words_one', 'words_other']);
    expect([...keysNeededIn('fr', 'common', english)].sort()).toEqual([
      'words_many',
      'words_one',
      'words_other',
    ]);
  });

  it('never asks for the staff texts, in their own files or inside a member file', () => {
    const texts = flattenTranslations({ staff: { action: 'Edit' }, title: 'Settings' });

    expect(keysNeededIn('sv', 'settings', texts).size).toBe(0);
    expect(keysNeededIn('sv', 'forums', texts)).toContain('title');
    expect(
      compareLanguage('sv', files('staff', { a: 'b' }), files('staff', { a: 'b' })).problems,
    ).toEqual(['sv/staff.json is for staff or developers, who read English or Romanian']);
  });
});
