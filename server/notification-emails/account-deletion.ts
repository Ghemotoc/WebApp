/**
 * The letter about the deletion of a banned account, sent before anything is deleted (S1-E13-11, S1-E13-12;
 * Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026; GDPR art. 12, 17 and 21, Privacy notice "Accounts
 * closed by a ban").
 *
 * What it writes: what is deleted and when, that it can't come back, what waits for an open appeal,
 * case or order, what is kept, for how long and why, and how to stop it, hurry it, object or complain.
 * The person's own letter also holds the link to the copy of the data. A parent's letter never does,
 * names the account by its username and gives no number of years, because five years would tell
 * that there is a child image case.
 * Who calls it: server/notification-emails.ts. What it calls: the paragraphs about the copy.
 */
import { accountCopyParagraphs, type AccountCopyLink } from './account-copy';

/** The deletion in a claimed email, as banned_deletion_json() answers it. */
export interface AccountDeletion {
  /** The day the deletion runs, yyyy-mm-dd in Romanian time. */
  delete_on: string;
  /** The data request's reference; null when the person closed the account before the ban. */
  reference: string | null;
  /**
   * How many years the ban, its case and the scrambled email address are kept. Null in a parent's
   * letter: the number would tell that there is a child image case (Nora, SAFETY, 23 Dec 2026).
   */
  keep_years: number | null;
  /** True while an appeal, a case or an authority's order is open: what it is about waits. */
  waits: boolean;
  /** True when evidence of a child image case is kept; never true in a parent's letter. */
  keeps_evidence: boolean;
  /** The account's username, only in a parent's letter. */
  username: string | null;
  /** How long content is kept after a ban; only when that time is over and nobody asked (S1-E13-12). */
  kept_months?: number;
}

/** Reads one email text by its path and fills its placeholders. */
type ReadText = (path: string, values?: Record<string, string | number>) => string;

/**
 * The first paragraph: whose account it is, why we write and what is deleted on which day.
 *
 * @returns the paragraph
 */
function whatIsDeleted(deletion: AccountDeletion, read: ReadText, date: string): string {
  const what = read('notificationEmails.accountDeletionWhat', { date });
  if (deletion.username !== null) {
    const username = deletion.username;
    return `${read('notificationEmails.accountDeletionParent', { username })} ${what}`;
  }
  // Nobody asked: the months after the ban are over (S1-E13-12).
  if (deletion.kept_months !== undefined) {
    const months = deletion.kept_months;
    return `${read('notificationEmails.accountDeletionTerm', { months, date })} ${what}`;
  }
  if (deletion.reference === null) return what;
  const reference = deletion.reference;
  return `${read('notificationEmails.accountDeletionRequest', { reference })} ${what}`;
}

/**
 * Which text says what a reply can do: a parent's letter holds no copy, and a deletion that nobody asked
 * for can be objected to but not taken back (S1-E13-12).
 *
 * @returns the text's key
 */
function replyKeyOf(deletion: AccountDeletion, copy: AccountCopyLink | undefined): string {
  if (copy === undefined) return 'accountDeletionReplyParent';
  return deletion.kept_months === undefined ? 'accountDeletionReply' : 'accountDeletionReplyTerm';
}

/**
 * The letter's paragraphs.
 *
 * @param deletion - the planned deletion
 * @param copy - the link to the copy of the data; undefined in a parent's letter
 * @param read - the text reader in the letter's language
 * @param date - the day of the deletion, in words
 * @returns one string for each paragraph
 */
export function accountDeletionParagraphs(
  deletion: AccountDeletion,
  copy: AccountCopyLink | undefined,
  read: ReadText,
  date: string,
): string[] {
  const text = (key: string) => read(`notificationEmails.${key}`);
  return [
    // Step 1: what goes, when, and that it is final.
    whatIsDeleted(deletion, read, date),
    text('accountDeletionFinal'),
    ...(deletion.waits ? [text('accountDeletionWaits')] : []),
    // Step 2: the copy, because it has to be downloaded before that day.
    ...(copy === undefined ? [] : accountCopyParagraphs(copy, read)),
    // Step 3: what is kept, for how long and why (GDPR art. 12(4) and 13(2)(a)).
    // A parent's letter gives no number and points to the Privacy notice, whatever the ban was for.
    deletion.keep_years === null || deletion.username !== null
      ? text('accountDeletionKeptParent')
      : read('notificationEmails.accountDeletionKept', { years: deletion.keep_years }),
    // The text about evidence names the Privacy notice itself, so the general line isn't needed with it.
    text(deletion.keeps_evidence ? 'accountDeletionEvidence' : 'accountDeletionOther'),
    // Step 4: how to stop it, hurry it, object (art. 21) or complain (art. 77).
    text(replyKeyOf(deletion, copy)),
    text('accountDeletionComplain'),
  ];
}
