/**
 * The part of an email about a closed account that holds the link to a copy of the data (S1-E13-10;
 * Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026; GDPR art. 15 and 20).
 *
 * What it writes: what the copy
 * holds and how long the link works, how to ask for a new one, and each item that was left out because
 * it is illegal to share, with the reason. An item is named by its place, never by its words.
 * The copy is never attached, and the token sits after "#", so it never reaches a server log.
 * Who calls it: server/notification-emails.ts. What it calls: nothing outside this file.
 */

/** One item that was left out, as banned_copy_left_out_json() answers it. */
export interface LeftOutItem {
  item_type: string;
  reason: string;
  reference: string;
  story_title: string | null;
  chapter_position: number | null;
}

/** The link in a claimed email, as issue_banned_copy_link() answers it. */
export interface AccountCopyLink {
  token: string;
  days: number;
  hours: number;
  left_out: LeftOutItem[];
}

/** Reads one email text by its path and fills its placeholders. */
type ReadText = (path: string, values?: Record<string, string | number>) => string;

/** The text that names each kind of item; anything else is "One item". */
const itemKeys: Record<string, string> = {
  story: 'accountCopyItemStory',
  chapter: 'accountCopyItemChapter',
  comment: 'accountCopyItemComment',
  picture: 'accountCopyItemPicture',
};

/** The text of each reason. */
const reasonKeys: Record<string, string> = {
  terrorism: 'accountCopyReasonTerrorism',
  child_sexual_content: 'accountCopyReasonChild',
  authority_order: 'accountCopyReasonAuthority',
};

/**
 * One left-out item as a line: "Chapter 3 of “The Harbor”: terrorist content (case C-000123)".
 *
 * @returns the line
 */
function leftOutLine(item: LeftOutItem, read: ReadText): string {
  // An item whose story is gone has no title to show, so it is "One item".
  const needsStory = item.item_type !== 'picture';
  const isNamed = !needsStory || item.story_title !== null;
  const itemKey = (isNamed ? itemKeys[item.item_type] : undefined) ?? 'accountClosedItemOther';
  const name = read(`notificationEmails.${itemKey}`, {
    story: item.story_title ?? '',
    position: item.chapter_position ?? '',
  });
  const reasonKey = reasonKeys[item.reason] ?? 'accountCopyReasonAuthority';
  return read('notificationEmails.accountCopyLeftOutLine', {
    item: name,
    reason: read(`notificationEmails.${reasonKey}`),
    reference: item.reference,
  });
}

/**
 * The paragraphs about the copy.
 *
 * @param copy - the link and what was left out
 * @param read - the text reader in the person's language
 * @returns one string for each paragraph
 */
export function accountCopyParagraphs(copy: AccountCopyLink, read: ReadText): string[] {
  const paragraphs = [
    read('notificationEmails.accountCopyReady', { days: copy.days, minutes: copy.hours * 60 }),
    read('notificationEmails.accountCopyNewLink'),
  ];
  if (copy.left_out.length > 0) {
    const items = copy.left_out.map((item) => leftOutLine(item, read));
    paragraphs.push([read('notificationEmails.accountCopyLeftOut'), ...items].join('\n'));
  }
  return paragraphs;
}

/**
 * The address of the page that builds the copy.
 *
 * @returns the address, with the token after "#"
 */
export function accountCopyAddress(copy: AccountCopyLink, siteUrl: string): string {
  return `${siteUrl}/account-copy#${copy.token}`;
}
