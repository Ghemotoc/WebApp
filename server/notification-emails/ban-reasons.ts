/**
 * The reasons for a ban, written into the email about it (S1-E13-14; Laura, LEGAL, 23 Dec 2026;
 * DSA art. 17(1) to (4)).
 *
 * Why the email holds them: a banned person can't sign in, so "Reports and decisions" is out of reach,
 * and the law asks for the reasons together with the decision.
 * What it writes: when we decided and the case number, what we did, about what, why, the rule, how we
 * found it, and how to appeal and until when. The words are the ones StatementCard shows
 * (statements.json), so a decision reads the same in the email and on the site.
 * Who calls it: server/notification-emails.ts. What it calls: nothing outside this file.
 */

import { emailDateLocale } from '../email-texts';

/** The statement of reasons, as ban_reasons_json() answers it (only the parts used). */
export interface BanReasons {
  reference: string;
  case_reference: string | null;
  /** What kind of item the decision is about ("profile", "story", "message"). */
  item_type: string;
  /** What the decision is about; null when naming it would quote private words, or illegal ones. */
  item_summary: string | null;
  /** Staff's words to the person: the facts. */
  facts: string | null;
  /** The earlier words the decision is about, and their day (S1-E10-40); null when not quoted. */
  kept_text_at?: string | null;
  kept_text_words?: string | null;
  ground: 'terms' | 'law';
  ground_key: string;
  automated_detection: boolean;
  automated_decision: boolean;
  /** A machine translated the text for the moderator (S1-E18-04). */
  machine_translated?: boolean;
  /** True once bans end after some years (Terms 1.1, section 15; S1-E13-10). */
  ban_can_end?: boolean;
  issued_at: string;
  appeal_until: string;
}

/** Reads one text by its path and fills its placeholders. */
type ReadText = (path: string, values?: Record<string, string | number>) => string;

/** The start of every path in statements.json. */
const decisions = 'statements:decisions';

/**
 * A database time as a date in words: "23 December 2026".
 *
 * @param isoTime - the database's time
 * @param language - the email's language
 * @returns the date in Romania, where the deadline is counted
 */
function dateOf(isoTime: string, language: string): string {
  return new Intl.DateTimeFormat(emailDateLocale(language), {
    timeZone: 'Europe/Bucharest',
    dateStyle: 'long',
  }).format(new Date(isoTime));
}

/**
 * The rule: our community guidelines, the Terms (age) or the law, with the rule's name.
 *
 * @returns the sentence
 */
function ruleLine(reasons: BanReasons, read: ReadText): string {
  // The age rules are in the Terms, not in the community guidelines (S1-E2-32).
  if (reasons.ground_key === 'age_rules') {
    return read(`${decisions}.ruleAge`, { rule: read(`${decisions}.rules.age_rules`) });
  }
  const known = read(`${decisions}.rules.${reasons.ground_key}`);
  const rule = known === '' ? read(`${decisions}.rules.community_rules`) : known;
  return read(`${decisions}.${reasons.ground === 'law' ? 'ruleLaw' : 'ruleTerms'}`, { rule });
}

/**
 * What the decision is about. A private message is never quoted: the other person's details can be in
 * it, and the case number says which one it is (Vera, PRIVACY, 23 Dec 2026).
 *
 * @returns the words after "About"
 */
function aboutWords(reasons: BanReasons, read: ReadText): string {
  if (reasons.item_type === 'message') return read('notificationEmails.accountClosedItemMessage');
  return reasons.item_summary ?? read('notificationEmails.accountClosedItemOther');
}

/**
 * The person's own earlier words the decision is about, with their day (S1-E10-40; DSA art. 17(3)(b)).
 * The database leaves them out for private words and for words that are illegal to repeat.
 *
 * @returns one paragraph, or none
 */
function earlierText(reasons: BanReasons, read: ReadText, language: string): string[] {
  if (!reasons.kept_text_at || !reasons.kept_text_words) return [];
  return [
    read(`${decisions}.earlierText`, {
      date: dateOf(reasons.kept_text_at, language),
      words: reasons.kept_text_words,
    }),
  ];
}

/**
 * How we found it: the site by itself, the picture check with a person, or a person; and whether a
 * machine translated the text for that person.
 *
 * @returns the sentence
 */
function howFound(reasons: BanReasons, read: ReadText): string {
  if (reasons.automated_decision) return read(`${decisions}.decidedAutomatically`);
  const found = read(
    `${decisions}.${reasons.automated_detection ? 'foundAutomatically' : 'foundByPerson'}`,
  );
  return reasons.machine_translated === true
    ? `${found} ${read(`${decisions}.machineTranslated`)}`
    : found;
}

/**
 * The paragraphs with the reasons and the way to appeal.
 *
 * @param reasons - the statement of reasons
 * @param read - the text reader in the email's language
 * @param language - the email's language, for the dates
 * @returns one string for each paragraph
 */
export function banReasonsParagraphs(
  reasons: BanReasons,
  read: ReadText,
  language: string,
): string[] {
  // Step 1: each reason with its label, as on the decision's card.
  const labelled = (label: string, words: string) => `${read(`${decisions}.${label}`)}: ${words}`;
  return [
    read(`${decisions}.meta`, {
      date: dateOf(reasons.issued_at, language),
      reference: reasons.case_reference ?? reasons.reference,
    }),
    labelled('about', aboutWords(reasons, read)),
    labelled('whatWeDid', read(`${decisions}.did.${reasons.ban_can_end ? 'banCanEnd' : 'ban'}`)),
    labelled('why', reasons.facts ?? read(`${decisions}.noFacts`)),
    ...earlierText(reasons, read, language),
    ruleLine(reasons, read),
    labelled('howFound', howFound(reasons, read)),
    // Step 2: the way to appeal, by email because the person can't sign in.
    read('notificationEmails.accountClosedAppeal', {
      date: dateOf(reasons.appeal_until, language),
    }),
  ];
}
