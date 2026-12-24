/**
 * Reads the answers the server sent along with the page (SPEED-2; Robert, 22 Dec 2026: "The site is
 * very slow"), so the first screen doesn't ask the database for them again.
 *
 * How: every request of the shared Supabase client passes through fetchWithPageLanguage()
 * (src/lib/supabase.ts), which asks startAnswerFor() first. When the page brought the answer to
 * exactly that request, it is used at once; otherwise the request goes to the database as before.
 * The screens and their hooks know nothing of it.
 * When an answer is used:
 * - only in the first ten seconds, so a refresh or a later visit to the page reads again;
 * - only in the language it was read in;
 * - never after the Back button brought an old copy of the page;
 * - an answer for visitors only while nobody is signed in and the visitor hasn't answered an age or
 *   content question (those requests carry headers of their own, and the database answers them
 *   differently).
 * The rules about who may read what stay in the database: the server asks as a visitor, with the
 * public key and the visitor's own signed country, never with more rights than the browser has.
 * Who calls it: src/lib/supabase.ts, src/features/auth/api/signupContext.ts and src/main.tsx (the open
 * languages).
 * What it calls: startDataFormat.ts.
 */
import {
  START_DATA_ELEMENT_ID,
  startRequestKey,
  type StartCountry,
  type StartData,
} from './startDataFormat';

/** How long after the page's first request the answers count as fresh. */
const FRESH_MILLISECONDS = 10_000;

/** The headers a visitor's own answers add (visitorAdult, visitorMature, visitorHistorical). */
const visitorAnswerHeaders = ['X-Visitor-Adult', 'X-Visitor-Mature', 'X-Visitor-Historical'];

/** What the page brought: undefined until first asked for, null when it brought nothing. */
let startData: StartData | null | undefined;

/** Until when the answers are fresh (milliseconds, performance.now()). */
let freshUntil = 0;

/**
 * Reads the element the server wrote, once.
 *
 * @returns the answers, or null when there are none, they can't be read or they are too old
 */
function readStartData(): StartData | null {
  // Unit tests and scripts may run without a page.
  if (typeof document === 'undefined') return null;
  // Step 1: the first call reads the element and starts the clock.
  if (startData === undefined) {
    freshUntil = performance.now() + FRESH_MILLISECONDS;
    startData = parseStartData();
  }
  // Step 2: after that, the kept answers until they are too old.
  if (performance.now() > freshUntil) startData = null;
  return startData;
}

/**
 * Parses the element's text.
 *
 * @returns the answers; null without the element (the dev server, a page served as a plain file),
 *   after the Back button, or when the text is damaged (the app then asks the database itself)
 */
function parseStartData(): StartData | null {
  const text = document.getElementById(START_DATA_ELEMENT_ID)?.textContent ?? '';
  if (text === '') return null;
  const [visit] = performance.getEntriesByType?.('navigation') ?? [];
  if ((visit as PerformanceNavigationTiming | undefined)?.type === 'back_forward') return null;
  try {
    return JSON.parse(text) as StartData;
  } catch {
    console.warn('The answers sent with the page could not be read; asking the database instead.');
    return null;
  }
}

/**
 * Says whether a request is an ordinary visitor's: the public key, and no answer of their own.
 *
 * @param headers - the request's headers
 * @returns true when the server's answers for visitors hold for it
 */
function isPlainVisitor(headers: Headers): boolean {
  const isSignedOut = headers.get('Authorization') === `Bearer ${headers.get('apikey') ?? ''}`;
  return isSignedOut && !visitorAnswerHeaders.some((name) => headers.has(name));
}

/**
 * Names a request the way the server did, when it is one the server could have asked.
 *
 * @param input - the address or request, as fetch takes it
 * @param init - the request's options, as fetch takes them
 * @returns the request's key, or null for anything but a plain read or function call
 */
function keyOf(input: RequestInfo | URL, init: RequestInit): string | null {
  // Step 1: only the database's tables and functions, by address.
  if (input instanceof Request || !String(input).includes('/rest/v1/')) return null;
  // Step 2: a read has no body and a function call a text one. A write without a body (a delete)
  // must never be mistaken for a read.
  const method = init.method ?? 'GET';
  const body = init.body ?? '';
  if (typeof body !== 'string' || (body === '' && method !== 'GET')) return null;
  return startRequestKey(String(input), body);
}

/**
 * The answer the page brought for one request, if it did.
 *
 * @param input - the address or request, as fetch takes it
 * @param init - the request's options, as fetch takes them
 * @returns a response like the database's own, or null when the request must be sent
 */
export function startAnswerFor(input: RequestInfo | URL, init: RequestInit = {}): Response | null {
  // Step 1: is there anything to use, in the language the page is drawn in?
  const data = readStartData();
  if (data === null || data.language !== document.documentElement.lang) return null;
  // Step 2: a request for one row as an object (".single()") gets another shape of answer.
  const headers = new Headers(init.headers);
  if (headers.get('Accept')?.includes('vnd.pgrst') === true) return null;
  // Step 3: the same question, among the answers that hold for this person.
  const key = keyOf(input, init);
  if (key === null) return null;
  const answers = [data.everyone, isPlainVisitor(headers) ? data.visitors : {}].find((candidate) =>
    Object.hasOwn(candidate, key),
  );
  if (answers === undefined) return null;
  return new Response(JSON.stringify(answers[key]), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  });
}

/**
 * The visitor's country the page brought, so nothing waits for /api/signup-context.
 *
 * @returns the country and its signed tokens, or null when they must be asked for
 */
export function startCountry(): StartCountry | null {
  return readStartData()?.country ?? null;
}

/** The app's own question for the open interface languages (fetchOpenInterfaceLanguages()). */
const openLanguagesKey = startRequestKey(
  // Only the path and the question count; startRequestKey() leaves the address's host out.
  `${window.location.origin}/rest/v1/languages?select=code&is_interface=eq.true&status=eq.open`,
);

/**
 * The open interface languages the page brought, for the moment before the app has a language
 * (S1-E18-25).
 *
 * @returns their codes, or null when the page didn't bring them
 */
export function startOpenLanguages(): string[] | null {
  const rows = readStartData()?.everyone[openLanguagesKey];
  if (!Array.isArray(rows)) return null;
  return (rows as { code: string }[]).map((row) => row.code);
}

/** For unit tests only: forgets what was read, so the next call reads the page again. */
export function resetStartDataForTests(): void {
  startData = undefined;
}
