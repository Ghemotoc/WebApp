/**
 * The email about a reversed decision, for a member whose account someone else used (S1-E10-34).
 *
 * The old password has ended, so the member can't read the team's message in the app before they
 * choose a new one. The email holds the same subject and message as the app (reversal_email_items()).
 * Who calls it: server/notification-emails.ts. What it calls: nothing outside this file.
 */

/** The message in a claimed email, as reversal_email_items() answers it. */
export interface DecisionReversed {
  /** The subject of the message in the app, in the member's language. */
  subject: string;
  /** The team's words: the decision was reversed and how to choose a new password. */
  message: string;
  /** False while the account stays closed for something else. */
  is_open: boolean;
}

/**
 * The message, when the email holds one.
 *
 * @param items - the email's notifications
 * @returns the message, or null for every other email
 */
export function decisionReversedOf(
  items: readonly { decision_reversed?: DecisionReversed }[],
): DecisionReversed | null {
  return items.find((item) => item.decision_reversed !== undefined)?.decision_reversed ?? null;
}

/**
 * The email's button: the log-in page, where "Forgot the password?" is, or the Terms while the
 * account stays closed, because nobody can log in to it then.
 *
 * @param reversed - the message
 * @param siteUrl - the site's address
 * @returns the text of the line in email.json and its address
 */
export function decisionReversedLine(reversed: DecisionReversed, siteUrl: string) {
  if (reversed.is_open) {
    return { path: 'notificationEmails.appealOutcomeSignIn', link: `${siteUrl}/sign-in` };
  }
  return { path: 'notificationEmails.accountClosedTerms', link: `${siteUrl}/legal/terms` };
}
