/**
 * Which notices were closed on this device (story S1-E11-10 criterion 6).
 *
 * A notice that somebody closed never comes back on that device (Robert, 1 Jan 2027; before, it
 * came back in every new tab). A later notice has another key or another start date, so it shows.
 * Who calls it: NoticeStrip. Storage: localStorage, with the notices' keys only and nothing about
 * the person, like the offer banner's × (hiddenOfferBanner.ts). It may be missing or refuse, so
 * every access is wrapped and a refusal just means that the notice shows again after a reload.
 * The Privacy notice lists this storage and how long it stays. Its next version brings the new line
 * (Robert, 2 Jan 2027: legal releases rest until 31 January).
 */

/** The storage key for the list of closed notices. */
const storageKey = 'closed-notices';

/** How many closed notices are kept. Only a few are ever live at once, so old ones may go. */
const keptCount = 50;

/**
 * Reads the closed notices.
 *
 * @returns their keys, oldest first; empty when storage can't be read
 */
function closedKeys(): string[] {
  try {
    const saved = localStorage.getItem(storageKey);
    const parsed: unknown = saved === null ? [] : JSON.parse(saved);
    return Array.isArray(parsed)
      ? parsed.filter((item): item is string => typeof item === 'string')
      : [];
  } catch {
    return [];
  }
}

/**
 * Says whether a notice was closed on this device.
 *
 * @param noticeKey - the notice's market, key and start date
 * @returns true when it was
 */
export function isNoticeClosed(noticeKey: string): boolean {
  return closedKeys().includes(noticeKey);
}

/**
 * Remembers on this device that a notice was closed.
 *
 * @param noticeKey - the notice's market, key and start date
 */
export function rememberNoticeClosed(noticeKey: string): void {
  // The newest keys stay, each once.
  const kept = [...closedKeys().filter((key) => key !== noticeKey), noticeKey].slice(-keptCount);
  try {
    localStorage.setItem(storageKey, JSON.stringify(kept));
  } catch {
    // Storage is off: the notice is closed on this page and shows again after a reload.
  }
}
