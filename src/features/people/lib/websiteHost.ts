/**
 * websiteHost: the short form of a profile's website the page shows ("inkwolf.ro"), as board
 * C04-Profile draws it (C04).
 *
 * Who calls it: ProfileBand (the band's meta line, NEWLOOK-6). What it calls: the browser's URL parser only.
 */

/**
 * The address's host, without "www.", plus its path when there is one.
 *
 * @param address - the saved address (the database only keeps http and https ones)
 * @returns the words to show, or the address itself when it can't be read
 */
export function websiteHost(address: string): string {
  try {
    // Step 1: read the address; the database has already checked its shape.
    const url = new URL(address);
    const host = url.hostname.replace(/^www\./, '');
    // Step 2: keep a path ("inkwolf.ro/books"), never a trailing slash on its own.
    const path = url.pathname === '/' ? '' : url.pathname.replace(/\/$/, '');
    return `${host}${path}`;
  } catch {
    // An address the browser can't read is shown as it is, never dropped silently.
    return address;
  }
}
