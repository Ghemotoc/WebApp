/**
 * joinPromptRules: when the join prompt for visitors may open (board A19's notes; Robert, 10 Dec
 * 2026, 10:14 UTC, copy pass canvas Version 40). Plain functions, so the rules are tested without
 * a browser.
 *
 * The rules, from the board:
 * - only on pages a visitor reads: a story, the reader, Discover, Classics, Search, a writer's
 *   profile, a series and the forums (never the landing page, joining, logging in, legal, help,
 *   contact or a form to write something);
 * - at most once a visit, after 60 seconds or on the second page, whichever comes first;
 * - in the reader only once the chapter's end is in sight, never mid-chapter;
 * - never while the visitor is typing in a field;
 * - "Not now" keeps it closed for 3 days; after the third "Not now" it opens only when the
 *   visitor tries something that needs an account (askToJoin).
 * Who calls it: hooks/useJoinPromptTiming.ts. What it calls: nothing (storage is passed in).
 */

/** Where the visit's memory lives (sessionStorage: gone when the tab closes). */
export const visitStorageKey = 'joinPrompt.visit';
/** Where the "Not now" memory lives (localStorage: kept between visits on this device). */
export const notNowStorageKey = 'joinPrompt.notNow';

/** Board A19: the prompt opens after 60 seconds on the site... */
export const secondsBeforeOpening = 60;
/** ...or on the second page, whichever comes first. */
export const pagesBeforeOpening = 2;
/** Board A19: "Not now" keeps it closed for 3 days. */
export const daysClosedAfterNotNow = 3;
/** Board A19: after the third "Not now" it opens only on an action that needs an account. */
export const notNowsBeforeQuiet = 3;

const millisecondsPerDay = 24 * 60 * 60 * 1000;

/** What this visit remembers. */
export interface VisitMemory {
  /** When the visit's first eligible page opened (milliseconds since 1970). */
  startedAt: number;
  /** How many eligible pages the visitor has opened this visit. */
  pagesSeen: number;
  /** True once the prompt showed this visit. */
  hasShown: boolean;
  /** The last page counted, so a page drawn twice (or reloaded) counts once. */
  lastPath?: string;
}

/** What this device remembers about "Not now". */
export interface NotNowMemory {
  /** How many times the visitor pressed "Not now". */
  count: number;
  /** Until when (milliseconds since 1970) the prompt stays closed; 0 when it isn't. */
  closedUntil: number;
}

/** The pages a visitor reads, where the prompt may open (router.tsx paths). */
const readingPagePatterns: RegExp[] = [
  /^\/s\/[^/]+(\/[^/]+){0,2}\/?$/, // story page and reader (/s/:story, /:chapter, /:spot)
  /^\/discover\/?$/,
  /^\/classics\/?$/,
  /^\/search(\/.*)?$/,
  /^\/u\/[^/]+(\/(stories|bookshelves))?\/?$/,
  /^\/series\/[^/]+\/?$/,
  /^\/forums(\/search)?\/?$/,
  /^\/forums\/[^/]+(\/\d+)?\/?$/,
];

/**
 * Whether a page is one where the prompt may open.
 *
 * @param pathname - the page's path, such as /s/the-lighthouse
 * @returns true on a reading page, false elsewhere (and on New thread, which is a form)
 */
export function isJoinPromptPage(pathname: string): boolean {
  // New thread is a form to write something, even though its path looks like a forum's.
  if (/^\/forums\/([^/]+\/)?new\/?$/.test(pathname)) return false;
  return readingPagePatterns.some((pattern) => pattern.test(pathname));
}

/**
 * Whether a page is the reader, where the prompt waits for the chapter's end.
 *
 * @param pathname - the page's path
 * @returns true for /s/:story/:chapter and /s/:story/:chapter/:spot
 */
export function isReaderPage(pathname: string): boolean {
  return /^\/s\/[^/]+\/[^/]+(\/[^/]+)?\/?$/.test(pathname);
}

/**
 * Reads JSON from storage, or null when it is missing, broken or storage is unavailable.
 *
 * @param storage - sessionStorage or localStorage
 * @param key - the key
 * @returns the parsed value, or null
 */
function readJson(storage: Storage, key: string): unknown {
  try {
    const text = storage.getItem(key);
    return text === null ? null : (JSON.parse(text) as unknown);
  } catch {
    // Private browsing can refuse storage; the prompt then behaves as on a first visit.
    return null;
  }
}

/**
 * Writes JSON to storage, quietly doing nothing when storage is unavailable.
 *
 * @param storage - sessionStorage or localStorage
 * @param key - the key
 * @param value - what to keep
 */
function writeJson(storage: Storage, key: string, value: unknown): void {
  try {
    storage.setItem(key, JSON.stringify(value));
  } catch {
    // Storage refused (private browsing, full): the prompt may show again, which is harmless.
  }
}

/**
 * The visit's memory, or a new visit starting now.
 *
 * @param storage - sessionStorage
 * @param now - the time now (milliseconds since 1970)
 * @returns the memory
 */
export function readVisit(storage: Storage, now: number): VisitMemory {
  const stored = readJson(storage, visitStorageKey) as Partial<VisitMemory> | null;
  if (stored === null || typeof stored.startedAt !== 'number') {
    return { startedAt: now, pagesSeen: 0, hasShown: false };
  }
  return {
    startedAt: stored.startedAt,
    pagesSeen: typeof stored.pagesSeen === 'number' ? stored.pagesSeen : 0,
    hasShown: stored.hasShown === true,
    lastPath: typeof stored.lastPath === 'string' ? stored.lastPath : undefined,
  };
}

/**
 * Keeps the visit's memory.
 *
 * @param storage - sessionStorage
 * @param visit - the memory to keep
 */
export function writeVisit(storage: Storage, visit: VisitMemory): void {
  writeJson(storage, visitStorageKey, visit);
}

/**
 * The "Not now" memory, or none.
 *
 * @param storage - localStorage
 * @returns the memory
 */
export function readNotNow(storage: Storage): NotNowMemory {
  const stored = readJson(storage, notNowStorageKey) as Partial<NotNowMemory> | null;
  return {
    count: typeof stored?.count === 'number' ? stored.count : 0,
    closedUntil: typeof stored?.closedUntil === 'number' ? stored.closedUntil : 0,
  };
}

/**
 * Keeps the "Not now" memory.
 *
 * @param storage - localStorage
 * @param memory - the memory to keep
 */
export function writeNotNow(storage: Storage, memory: NotNowMemory): void {
  writeJson(storage, notNowStorageKey, memory);
}

/**
 * The memory after one more "Not now": closed for 3 days.
 *
 * @param memory - the memory before
 * @param now - the time now
 * @returns the memory after
 */
export function afterNotNow(memory: NotNowMemory, now: number): NotNowMemory {
  return {
    count: memory.count + 1,
    closedUntil: now + daysClosedAfterNotNow * millisecondsPerDay,
  };
}

/**
 * Whether the prompt may open on its own (not on an action that needs an account).
 *
 * @param visit - this visit's memory
 * @param notNow - the device's "Not now" memory
 * @param now - the time now
 * @returns true when it hasn't shown this visit, isn't closed by "Not now" and isn't quiet
 */
export function mayOpenOnItsOwn(visit: VisitMemory, notNow: NotNowMemory, now: number): boolean {
  if (visit.hasShown) return false;
  if (notNow.count >= notNowsBeforeQuiet) return false;
  return now >= notNow.closedUntil;
}

/**
 * How long until the visit is ripe: 0 once the second page opened or 60 seconds passed.
 *
 * @param visit - this visit's memory
 * @param now - the time now
 * @returns milliseconds to wait, 0 when ripe now
 */
export function millisecondsUntilRipe(visit: VisitMemory, now: number): number {
  if (visit.pagesSeen >= pagesBeforeOpening) return 0;
  const ripeAt = visit.startedAt + secondsBeforeOpening * 1000;
  return Math.max(0, ripeAt - now);
}

/**
 * Whether the visitor is typing: the focus is in a text field, a text area or editable text.
 *
 * @param element - document.activeElement
 * @returns true while typing, so the prompt waits
 */
export function isTypingIn(element: Element | null): boolean {
  if (element === null) return false;
  if (element instanceof HTMLTextAreaElement) return true;
  if (element instanceof HTMLElement && element.isContentEditable) return true;
  if (!(element instanceof HTMLInputElement)) return false;
  const nonTextTypes = ['button', 'checkbox', 'radio', 'submit', 'reset', 'range', 'color', 'file'];
  return !nonTextTypes.includes(element.type);
}

/**
 * The visit's memory after a page opens: one more page, unless it is the page counted last (a
 * reload, or React drawing the page twice).
 *
 * @param visit - the memory before
 * @param pathname - the page's path
 * @returns the memory after
 */
export function afterPage(visit: VisitMemory, pathname: string): VisitMemory {
  if (visit.lastPath === pathname) return visit;
  return { ...visit, pagesSeen: visit.pagesSeen + 1, lastPath: pathname };
}
