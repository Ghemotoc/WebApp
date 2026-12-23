/**
 * The outcome of an appeal, for a person who can't sign in to read it (S1-E10-30; DSA art. 20(5); Terms,
 * section 9).
 *
 * What it writes: whether the decision stands or changed, that another moderator looked at it, staff's
 * reasons, and then either that the account is open again or where else the person can complain.
 * Who calls it: server/notification-emails.ts. What it calls: nothing outside this file.
 */

/** The outcome in a claimed email, as appeal_outcome_email_items() answers it. */
export interface AppealOutcome {
  /** The appeal's number, "A-000123". */
  reference: string;
  outcome: 'upheld' | 'overturned';
  /** Staff's words to the person: the reasons. */
  message: string;
  /** False when nobody else could decide it, so the first moderator did (QA-7). */
  by_another_moderator: boolean;
  /** True when the account can be used again. */
  is_open: boolean;
  /** The day the content was deleted, yyyy-mm-dd; null while it is there. */
  content_deleted_on: string | null;
}

/** Reads one email text by its path and fills its placeholders. */
type ReadText = (path: string, values?: Record<string, string | number>) => string;

/**
 * What the person can do next: use the account again, or complain elsewhere.
 *
 * @returns the paragraphs
 */
function whatNext(appeal: AppealOutcome, read: ReadText, deletedOn: string): string[] {
  const text = (key: string) => read(`notificationEmails.${key}`);
  if (appeal.outcome === 'upheld') return [text('appealOutcomeElsewhere')];
  if (!appeal.is_open) return [];
  // The deletion letter said that a won appeal can't bring the content back; this says it happened.
  const deleted = read('notificationEmails.appealOutcomeDeleted', { date: deletedOn });
  return [
    text('appealOutcomeAccountOpen'),
    ...(appeal.content_deleted_on === null ? [] : [deleted]),
  ];
}

/**
 * The email's paragraphs.
 *
 * @param appeal - the outcome
 * @param read - the text reader in the email's language
 * @param deletedOn - the day the content was deleted, in words; empty when it is there
 * @returns one string for each paragraph
 */
export function appealOutcomeParagraphs(
  appeal: AppealOutcome,
  read: ReadText,
  deletedOn: string,
): string[] {
  const { reference, message } = appeal;
  const result = appeal.outcome === 'upheld' ? 'appealOutcomeUpheld' : 'appealOutcomeOverturned';
  return [
    // Step 1: the answer, and who looked at it.
    read(`notificationEmails.${result}`, { reference }),
    ...(appeal.by_another_moderator ? [read('notificationEmails.appealOutcomeOther')] : []),
    // Step 2: why, in staff's words.
    read('notificationEmails.appealOutcomeWhy', { message }),
    // Step 3: what the person can do now.
    ...whatNext(appeal, read, deletedOn),
  ];
}
