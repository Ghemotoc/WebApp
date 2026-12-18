/**
 * A visitor's acceptance of the historical-document wording (story HISTDOC-1, board B25; Robert,
 * 18 Dec 2026, 07:02 to 07:07 UTC).
 *
 * Why: a classic published as a historical document opens behind the same frosted gate as a
 * mature work (MATURE-1), with an "I understand and accept" step. A signed-in adult accepts once
 * per account per wording version (confirm_historical_document()); a visitor is asked on each
 * visit and nothing is stored about them (GDPR art. 9, LEGAL 18 Dec 2026: which works a person
 * opens can reveal political opinions). So the answer lives only in sessionStorage, which the
 * browser forgets when the visit ends, and is sent only in the X-Visitor-Historical header of the
 * app's own requests, where visitor_said_historical() reads it
 * (supabase/migrations/…_histdoc1_historical_document_gate.sql). It names no work.
 * Who calls it: src/lib/supabase.ts (every request) and HistoricalGateActions (the main button).
 * What it calls next: sessionStorage only.
 */

/** Where the answer is kept for this visit; "yes" once given. */
export const VISITOR_HISTORICAL_STORAGE_KEY = 'visitor-said-historical';

/** True once the visitor answered during this page's life, for browsers that block storage. */
let answeredThisPage = false;

/**
 * Whether this visitor accepted the historical-document wording during this visit.
 *
 * @returns true once answered; false when not, or when storage can't be read (they are asked again)
 */
export function hasVisitorSaidHistorical(): boolean {
  if (answeredThisPage) return true;
  try {
    return sessionStorage.getItem(VISITOR_HISTORICAL_STORAGE_KEY) === 'yes';
  } catch {
    // Storage blocked: not answered, so the text stays behind the question.
    return false;
  }
}

/**
 * Keeps the visitor's acceptance for this visit.
 *
 * @returns true when it was saved; false when storage is blocked (it then lasts for this page)
 */
export function rememberVisitorSaidHistorical(): boolean {
  // Step 1: the answer for this page's requests, even when storage is blocked.
  answeredThisPage = true;
  // Step 2: the answer for the rest of the visit, when the browser lets us keep it.
  try {
    sessionStorage.setItem(VISITOR_HISTORICAL_STORAGE_KEY, 'yes');
    return true;
  } catch {
    return false;
  }
}

/**
 * Sends a request with X-Visitor-Historical: yes when this visitor accepted the historical-document wording.
 *
 * @param input - the address or request, as fetch takes it
 * @param init - the request's options, as fetch takes them
 * @param send - the fetch to hand the request on to
 * @returns the response
 * Errors: rejects as fetch does when the network fails; each api/ file handles that.
 */
export function fetchWithVisitorHistorical(
  input: RequestInfo | URL,
  init: RequestInit | undefined,
  send: (input: RequestInfo | URL, init?: RequestInit) => Promise<Response>,
): Promise<Response> {
  // Step 1: no answer yet: the request goes as it is.
  if (!hasVisitorSaidHistorical()) return send(input, init);
  // Step 2: the same request with the one header added.
  const headers = new Headers(init?.headers);
  headers.set('X-Visitor-Historical', 'yes');
  return send(input, { ...init, headers });
}

/** For unit tests only: forgets the answer given during this page's life. */
export function resetVisitorHistoricalForTests(): void {
  answeredThisPage = false;
}
