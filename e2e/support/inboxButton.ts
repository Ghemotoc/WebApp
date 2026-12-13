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

/**
 * The Inbox count once it has stopped changing: the chats' count and the notes' count arrive
 * separately, so a count read the moment the button first shows a number can still grow (the
 * messages spec read 1 and then saw 4). Reads the count until two reads half a second apart
 * agree, for at most 10 seconds.
 *
 * @param page - a signed-in page
 * @returns the settled count in the button's name
 * Errors: throws when the count is still changing after 10 seconds.
 */
export async function settledInboxCount(page: Page): Promise<number> {
  let previous = await inboxCount(page);
  for (let attempt = 0; attempt < 20; attempt += 1) {
    // Step 1: wait half a second and read again.
    await page.waitForTimeout(500);
    const current = await inboxCount(page);
    // Step 2: two equal reads in a row means both counts have arrived.
    if (current === previous) return current;
    previous = current;
  }
  throw new Error('The Inbox count was still changing after 10 seconds.');
}
