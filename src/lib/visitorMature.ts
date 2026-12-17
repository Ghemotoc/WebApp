/**
 * The mature-content answer of a visitor who isn't logged in (story MATURE-1, boards B23 and B23b;
 * Robert approved them on 16 Dec 2026, 18:15 UTC).
 *
 * Why: an Adult work staff flagged as mature content opens behind one question. A signed-in adult
 * answers once for the account (confirm_mature_content()); a visitor is asked on each visit, so
 * their answer is kept only in sessionStorage, which the browser forgets when the visit ends. It
 * is never sent anywhere but in the X-Visitor-Mature header of the app's own requests, where
 * visitor_said_mature() reads it (supabase/migrations/…_mature1_mature_content_gate.sql). The
 * database ignores it for signed-in members.
 * Who calls it: src/lib/supabase.ts (every request) and MatureGate (the main button).
 * What it calls next: sessionStorage only.
 */

/** Where the answer is kept for this visit; "yes" once given. */
export const VISITOR_MATURE_STORAGE_KEY = 'visitor-said-mature';

/** True once the visitor answered during this page's life, for browsers that block storage. */
let answeredThisPage = false;

/**
 * Whether this visitor answered the mature question during this visit.
 *
 * @returns true once answered; false when not, or when storage can't be read (they are asked again)
 */
export function hasVisitorSaidMature(): boolean {
  if (answeredThisPage) return true;
  try {
    return sessionStorage.getItem(VISITOR_MATURE_STORAGE_KEY) === 'yes';
  } catch {
    // Storage blocked: not answered, so the text stays behind the question.
    return false;
  }
}

/**
 * Keeps the visitor's answer for this visit.
 *
 * @returns true when it was saved; false when storage is blocked (it then lasts for this page)
 */
export function rememberVisitorSaidMature(): boolean {
  // Step 1: the answer for this page's requests, even when storage is blocked.
  answeredThisPage = true;
  // Step 2: the answer for the rest of the visit, when the browser lets us keep it.
  try {
    sessionStorage.setItem(VISITOR_MATURE_STORAGE_KEY, 'yes');
    return true;
  } catch {
    return false;
  }
}

/**
 * Sends a request with X-Visitor-Mature: yes when this visitor answered the mature question.
 *
 * @param input - the address or request, as fetch takes it
 * @param init - the request's options, as fetch takes them
 * @param send - the fetch to hand the request on to
 * @returns the response
 * Errors: rejects as fetch does when the network fails; each api/ file handles that.
 */
export function fetchWithVisitorMature(
  input: RequestInfo | URL,
  init: RequestInit | undefined,
  send: (input: RequestInfo | URL, init?: RequestInit) => Promise<Response>,
): Promise<Response> {
  // Step 1: no answer yet: the request goes as it is.
  if (!hasVisitorSaidMature()) return send(input, init);
  // Step 2: the same request with the one header added.
  const headers = new Headers(init?.headers);
  headers.set('X-Visitor-Mature', 'yes');
  return send(input, { ...init, headers });
}

/** For unit tests only: forgets the answer given during this page's life. */
export function resetVisitorMatureForTests(): void {
  answeredThisPage = false;
}
