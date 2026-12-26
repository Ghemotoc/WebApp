/**
 * The words of a statement of reasons that depend on its contents: what we did (with the end
 * date of a timed restriction), the rule and how it was found (story S1-E10-04; DSA art. 17(3)).
 *
 * Who calls it: StatementCard, here and on the staff case page (the stored statement). Kept out
 * of the component so it can be tested on its own and stays short.
 */
import type { TFunction } from 'i18next';

import type { StatementOfReasons } from '../api/statements';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * A date as people read it, on the reader's own calendar (Robert, 20 Nov 2026, 18:36 UTC).
 *
 * @param isoTime - the database's time
 * @param language - the page's language
 * @returns for example "14 April 2027"
 */
export function readableDate(isoTime: string, language: string): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    dateStyle: 'long',
  }).format(new Date(isoTime));
}

/**
 * "What we did": the action in plain words; a suspension or a reporting pause names its end.
 *
 * @param statement - the statement
 * @param t - the statements translator
 * @param language - the page's language
 * @returns the sentence
 */
export function whatWeDidText(
  statement: StatementOfReasons,
  t: TFunction<'statements'>,
  language: string,
): string {
  if (statement.banCanEnd) return t('decisions.did.banCanEnd');
  const isTimed = statement.action === 'suspend' || statement.action === 'reporting_pause';
  if (!isTimed) return t(`decisions.did.${statement.action}`);
  if (statement.restrictionEndsAt === null) return t(`decisions.did.${statement.action}NoDate`);
  return t(`decisions.did.${statement.action}`, {
    date: readableDate(statement.restrictionEndsAt, language),
  });
}

/**
 * The earlier words the decision is about, with their day (S1-E10-40; Laura, LEGAL, 26 Dec 2026; DSA art.
 * 17(3)(b)): "This decision is about your text as it was on 26 December 2026: ...".
 *
 * @param statement - the statement
 * @param t - the statements translator
 * @param language - the page's language
 * @returns the sentence, or null for a decision about the text of now
 */
export function earlierTextSentence(
  statement: StatementOfReasons,
  t: TFunction<'statements'>,
  language: string,
): string | null {
  if (statement.earlierText === null) return null;
  return t('decisions.earlierText', {
    date: readableDate(statement.earlierText.keptAt, language),
    words: statement.earlierText.words,
  });
}

/**
 * "The rule": our community guidelines, the Terms (age) or the law, with the rule's name.
 *
 * @param statement - the statement
 * @param t - the statements translator
 * @returns the sentence
 */
export function ruleText(statement: StatementOfReasons, t: TFunction<'statements'>): string {
  const rule = t(`decisions.rules.${statement.groundKey}`, {
    defaultValue: t('decisions.rules.community_rules'),
  });
  // The age rules are in the Terms, not in the community guidelines (S1-E2-32).
  if (statement.groundKey === 'age_rules') return t('decisions.ruleAge', { rule });
  return t(statement.ground === 'law' ? 'decisions.ruleLaw' : 'decisions.ruleTerms', { rule });
}

/**
 * "How we found it": a person or the automatic picture check found it and a person decided, or the
 * site did both by itself (18+ work of a writer under 18, ADULT-18b; DSA art. 17(3)(c)). It also says
 * when a machine translated the text for that person (S1-E18-04).
 *
 * @param statement - the statement
 * @param t - the statements translator
 * @returns the sentence
 */
export function howFoundText(statement: StatementOfReasons, t: TFunction<'statements'>): string {
  if (statement.automatedDecision) return t('decisions.decidedAutomatically');
  const found = t(
    statement.automatedDetection ? 'decisions.foundAutomatically' : 'decisions.foundByPerson',
  );
  return statement.machineTranslated ? `${found} ${t('decisions.machineTranslated')}` : found;
}
