/**
 * Tests for howFoundText (S1-E10-04, ADULT-18b): the statement says honestly who or what decided
 * (DSA art. 17(3)(c)).
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { statementFromJson, type StatementOfReasons } from '../api/statements';
import { registerStatementsTranslations } from '../registerStatementsTranslations';

import { howFoundText, whatWeDidText } from './statementText';

/** The sentence for a statement with these facts. */
function sentenceFor(facts: {
  automated_detection: boolean;
  automated_decision: boolean;
  machine_translated?: boolean;
}) {
  const i18n = createI18n('en');
  registerStatementsTranslations(i18n);
  const statement = statementFromJson({ action: 'hide', ...facts }) as StatementOfReasons;
  return howFoundText(statement, i18n.getFixedT('en', 'statements'));
}

describe('howFoundText', () => {
  it('a step the site took by itself says so', () => {
    expect(sentenceFor({ automated_detection: true, automated_decision: true })).toBe(
      'The site found and decided this automatically. A person reads every appeal.',
    );
  });

  it('a flagged picture still says that a moderator decided', () => {
    expect(sentenceFor({ automated_detection: true, automated_decision: false })).toContain(
      'A moderator looked and decided',
    );
  });

  it('says when a machine translated the text for the moderator (S1-E18-04)', () => {
    const facts = { automated_detection: false, automated_decision: false };
    expect(sentenceFor({ ...facts, machine_translated: true })).toContain(
      'A machine translated the text for the moderator. The original words count.',
    );
    expect(sentenceFor(facts)).not.toContain('machine');
  });
});

describe('whatWeDidText', () => {
  it('a ban never promises that it lasts for good (LEGAL, 23 Dec 2026)', () => {
    const i18n = createI18n('en');
    registerStatementsTranslations(i18n);
    const t = i18n.getFixedT('en', 'statements');
    const wordsOf = (json: { ban_can_end: boolean }) =>
      whatWeDidText(statementFromJson({ action: 'ban', ...json }) as StatementOfReasons, t, 'en');
    expect(wordsOf({ ban_can_end: false })).toContain('while the ban lasts');
    expect(wordsOf({ ban_can_end: true })).toContain('say how long the ban lasts');
  });
});
