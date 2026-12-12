/**
 * inboxButton: finds the top bar's Inbox button and reads its count (NEWLOOK-9a, board A01).
 * The button carries one count for chats with new messages and unread notes together, and its
 * name says the same in words ("Inbox", "Inbox, 3 new", "Inbox, 9+ new").
 * Who uses it: the messages, notifications and epic specs that follow a count in the top bar.
 * What it calls: Playwright only.
 */
import type { Locator, Page } from '@playwright/test';

/**
 * The Inbox button, whatever its count.
 *
 * @param page - a signed-in page
 * @returns the link
 */
export function inboxButton(page: Page): Locator {
  return page.getByRole('link', { name: /^Inbox(, (\d|9\+) new)?$/ });
}

/**
 * The Inbox button while it shows a count.
 *
 * @param page - a signed-in page
 * @returns the link
 */
export function inboxButtonWithCount(page: Page): Locator {
  return page.getByRole('link', { name: /^Inbox, (\d|9\+) new$/ });
}

/**
 * How many new things the Inbox button says there are: 0 for plain "Inbox", 10 for "9+".
 *
 * @param page - a signed-in page
 * @returns the count in the button's name
 */
export async function inboxCount(page: Page): Promise<number> {
  const name = (await inboxButton(page).getAttribute('aria-label')) ?? '';
  // Step 1: no number means nothing is new.
  const match = /, (\d)(\+)? new$/.exec(name);
  if (match === null) return 0;
  // Step 2: "9+" counts as 10, more than any single figure.
  return match[2] === '+' ? 10 : Number(match[1]);
}
