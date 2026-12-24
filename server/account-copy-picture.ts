/**
 * One chapter picture of a banned person's data copy, server side (S1-E13-10).
 *
 * POST /api/account-copy/picture with { token, path } answers { address }: an address for that one
 * picture that works for a minute. The link's token goes on to Storage in the x-account-copy-token
 * header, and policy chapter_images_select_account_copy signs the address only for the person's own
 * picture, in the hour after they pressed the download button. Works signed out, because a banned
 * person can't sign in; no service key (CLAUDE.md rule 2), and nothing is logged (rule 12).
 * Who calls it: functions/api/account-copy/picture.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally; in the browser downloadCopyPicture() (src/features/account-copy/api/accountCopy.ts).
 * What it calls: Supabase Storage.
 */
import {
  accountCopyPictureRequestSchema,
  type AccountCopyPictureFailure,
} from '../src/schemas/accountCopy';

/** An address lasts a minute: long enough for the browser to read the picture. */
const addressSeconds = 60;

/** The database as a visitor reaches it. */
export interface VisitorDatabase {
  supabaseUrl: string;
  anonKey: string;
}

/** The status of each failure. */
const statusOf: Record<AccountCopyPictureFailure, number> = {
  invalid: 400,
  not_found: 404,
  unavailable: 503,
};

/**
 * A failure as JSON.
 *
 * @returns { error } with its status
 */
function refused(failure: AccountCopyPictureFailure): Response {
  return Response.json({ error: failure }, { status: statusOf[failure] });
}

/**
 * Answers POST /api/account-copy/picture.
 *
 * @param request - the request, with { token, path } as its body
 * @param database - the Supabase address and public key
 * @returns { address }, or { error }: invalid for a body of another shape, not_found when Storage
 *   refuses, unavailable when it can't be reached; 405 for anything but POST
 */
export async function handleAccountCopyPicture(
  request: Request,
  database: VisitorDatabase,
): Promise<Response> {
  if (request.method !== 'POST') return new Response(null, { status: 405 });
  // Step 1: a token and a path of the shape we make.
  const parsed = accountCopyPictureRequestSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return refused('invalid');
  const { token, path } = parsed.data;
  // Step 2: Storage signs the address, or refuses.
  const response = await fetch(
    `${database.supabaseUrl}/storage/v1/object/sign/chapter-images/${path}`,
    {
      method: 'POST',
      headers: {
        apikey: database.anonKey,
        Authorization: `Bearer ${database.anonKey}`,
        'Content-Type': 'application/json',
        'x-account-copy-token': token,
      },
      body: JSON.stringify({ expiresIn: addressSeconds }),
    },
  ).catch(() => null);
  if (response === null || response.status >= 500) return refused('unavailable');
  const answer = (await response.json().catch(() => null)) as { signedURL?: unknown } | null;
  if (!response.ok || typeof answer?.signedURL !== 'string') return refused('not_found');
  return Response.json(
    { address: `${database.supabaseUrl}/storage/v1${answer.signedURL}` },
    { headers: { 'Cache-Control': 'no-store' } },
  );
}
