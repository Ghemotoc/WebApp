/**
 * Proof of age's upload addresses for a parent or guardian (DIDIT-1b, board H21).
 *
 * Why it exists: a parent or guardian opens the link from the email without an account, so
 * Storage can't check them by sign-in. This function checks their link instead and signs one
 * upload address for each of their two files (their ID and the member's birth certificate). Only
 * the service role key can sign one, and it lives in Edge Functions alone (CLAUDE.md rule 2).
 *
 * What it does, in order:
 * 1. answers the browser's CORS check, and takes only POST with { token, idEnding,
 *    certificateEnding } (endings jpg, jpeg, png, webp or pdf);
 * 2. asks the database for two fresh file names for this link
 *    (issue_guardian_age_proof_names(), service role only), which also refuses a used, declined,
 *    replaced or expired link;
 * 3. signs an upload address for each name in the private age-proofs bucket;
 * 4. answers { id: { path, token }, certificate: { path, token } } for Storage's
 *    uploadToSignedUrl(). The page then calls submit_guardian_age_proof() itself.
 * Never logged: the token, file names or keys (CLAUDE.md rule 12).
 * Who calls it: index.ts in this folder; the page /age-check/guardian (src/features/age-check/).
 * The shape matches src/schemas/ageProof.ts (guardianUploadRequestSchema and
 * guardianUploadAnswerSchema). Tested by uploads.test.ts.
 */

/** What the function needs: the project's address and its service role key. */
export interface UploadOptions {
  supabaseUrl: string;
  serviceRoleKey: string;
  /** The fetch to use; the tests pass a fake one. */
  fetchFunction?: typeof fetch;
}

/** The request, once checked. */
interface UploadRequest {
  token: string;
  idEnding: string;
  certificateEnding: string;
}

/** The file endings the age-proofs bucket takes. */
const knownEndings = ['jpg', 'jpeg', 'png', 'webp', 'pdf'];

/** The private bucket proof goes to. */
const bucket = 'age-proofs';

/** The browser may call this from the site; no cookies are involved, the link's token is the key. */
const corsHeaders: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
};

/**
 * A JSON answer that no cache keeps.
 *
 * @returns the response
 */
function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/**
 * The headers every call to the project carries: the service role key.
 *
 * @returns the headers
 */
function serviceHeaders(options: UploadOptions): Record<string, string> {
  return {
    apikey: options.serviceRoleKey,
    Authorization: `Bearer ${options.serviceRoleKey}`,
    'Content-Type': 'application/json',
  };
}

/**
 * One text field of the body, or an empty text when it is missing or not text.
 *
 * @returns the text
 */
function textField(body: Record<string, unknown> | null, name: string): string {
  const value = body?.[name];
  return typeof value === 'string' ? value : '';
}

/**
 * Reads and checks the request's body.
 *
 * @returns the request, or null when anything is missing or unknown
 */
async function readRequest(request: Request): Promise<UploadRequest | null> {
  const body = (await request.json().catch(() => null)) as Record<string, unknown> | null;
  const token = textField(body, 'token');
  const idEnding = textField(body, 'idEnding').toLowerCase();
  const certificateEnding = textField(body, 'certificateEnding').toLowerCase();
  if (token.length < 20 || token.length > 200) return null;
  if (!knownEndings.includes(idEnding) || !knownEndings.includes(certificateEnding)) return null;
  return { token, idEnding, certificateEnding };
}

/**
 * Asks the database for the link's two file names.
 *
 * @returns the names, or the link's state when it no longer works ('gone' when the call fails)
 */
async function issueNames(
  options: UploadOptions,
  upload: UploadRequest,
): Promise<{ id: string; certificate: string } | { outcome: string }> {
  const fetchFunction = options.fetchFunction ?? fetch;
  const response = await fetchFunction(
    `${options.supabaseUrl}/rest/v1/rpc/issue_guardian_age_proof_names`,
    {
      method: 'POST',
      headers: serviceHeaders(options),
      body: JSON.stringify({
        token: upload.token,
        guardian_id_ending: upload.idEnding,
        certificate_ending: upload.certificateEnding,
      }),
    },
  ).catch(() => null);
  const answer = (await response?.json().catch(() => null)) as Record<string, unknown> | null;
  if (response?.ok !== true || answer === null) return { outcome: 'unavailable' };
  if (answer.outcome !== 'ok') return { outcome: String(answer.outcome ?? 'gone') };
  return { id: String(answer.guardian_id), certificate: String(answer.birth_certificate) };
}

/**
 * Signs one upload address in the bucket (Storage's /object/upload/sign).
 *
 * @returns { path, token } for uploadToSignedUrl(), or null when Storage refused
 */
async function signUpload(
  options: UploadOptions,
  name: string,
): Promise<{ path: string; token: string } | null> {
  const fetchFunction = options.fetchFunction ?? fetch;
  const response = await fetchFunction(
    `${options.supabaseUrl}/storage/v1/object/upload/sign/${bucket}/${encodeURIComponent(name)}`,
    { method: 'POST', headers: serviceHeaders(options) },
  ).catch(() => null);
  const answer = (await response?.json().catch(() => null)) as { url?: string } | null;
  if (response?.ok !== true || typeof answer?.url !== 'string') return null;
  // Storage answers a relative address whose "token" query value is what the client needs.
  const token = new URL(answer.url, 'http://storage.local').searchParams.get('token');
  return token === null ? null : { path: name, token };
}

/**
 * Answers the age-proofs Edge Function.
 *
 * @param request - the request
 * @param options - the project's address and service role key
 * @returns 200 with both addresses; 400 for a bad request; 409 with { error: <state> } for a link
 *   that no longer works; 503 when the database or Storage failed
 * Errors: none thrown; nothing is logged.
 */
export async function handleAgeProofUploads(
  request: Request,
  options: UploadOptions,
): Promise<Response> {
  // Step 1: the browser's check, then only POST with a sound body.
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: corsHeaders });
  if (request.method !== 'POST') return json({ error: 'not_found' }, 404);
  if (!options.serviceRoleKey) return json({ error: 'unavailable' }, 503);
  const upload = await readRequest(request);
  if (upload === null) return json({ error: 'invalid' }, 400);
  // Step 2: the two names, which only a working link gets.
  const names = await issueNames(options, upload);
  if ('outcome' in names) {
    const status = names.outcome === 'unavailable' ? 503 : 409;
    return json({ error: names.outcome }, status);
  }
  // Step 3: one signed upload address for each file.
  const id = await signUpload(options, names.id);
  const certificate = await signUpload(options, names.certificate);
  if (id === null || certificate === null) return json({ error: 'unavailable' }, 503);
  return json({ id, certificate }, 200);
}
