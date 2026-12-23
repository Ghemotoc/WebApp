/**
 * One file of the copy a parent's link opens, server side (STORAGE-1; story S1-E11-09: "for a
 * parent, a one-time link to the checked email address").
 *
 * POST /api/data-request-parent/file with { token, fileName } answers { address }: an address for
 * that one file that works for a minute. The link's token goes on to Storage in the
 * x-parent-copy-token header, and policy exports_select_parent_link signs the address only when
 * the token belongs to the link that opened this file less than an hour ago
 * (…_storage1_tighten_storage_read_rules.sql). Works signed out; no service key (CLAUDE.md rule 2),
 * and nothing is logged (rule 12).
 * Who calls it: server/data-request-parent.ts; in the browser parentCopyFileAddress()
 * (src/features/data-requests/api/dataRequestParent.ts). What it calls: Supabase Storage.
 */
import { parentCopyFileRequestSchema } from '../../src/schemas/dataRequestParent';

/** An address lasts a minute: long enough to start the download. */
const addressSeconds = 60;

/** The database as a visitor reaches it. */
interface VisitorDatabase {
  supabaseUrl: string;
  anonKey: string;
}

/**
 * Asks for the address of one file with the link's token.
 *
 * @param request - the request, with { token, fileName } as its body
 * @param database - the Supabase address and public key
 * @returns the address, "invalid" for a body of another shape, "not_found" when Storage refuses
 *   (another link's file, an hour gone, files deleted) or "unavailable" when it can't be reached
 */
export async function parentCopyFile(
  request: Request,
  database: VisitorDatabase,
): Promise<{ address: string } | { failure: 'invalid' | 'not_found' | 'unavailable' }> {
  // Step 1: a token and a file name of the shape we make.
  const parsed = parentCopyFileRequestSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return { failure: 'invalid' };
  const { token, fileName } = parsed.data;
  // Step 2: Storage signs the address, or refuses.
  const response = await fetch(
    `${database.supabaseUrl}/storage/v1/object/sign/exports/${encodeURIComponent(fileName)}`,
    {
      method: 'POST',
      headers: {
        apikey: database.anonKey,
        Authorization: `Bearer ${database.anonKey}`,
        'Content-Type': 'application/json',
        'x-parent-copy-token': token,
      },
      body: JSON.stringify({ expiresIn: addressSeconds }),
    },
  ).catch(() => null);
  if (response === null || response.status >= 500) return { failure: 'unavailable' };
  const answer = (await response.json().catch(() => null)) as { signedURL?: unknown } | null;
  if (!response.ok || typeof answer?.signedURL !== 'string') return { failure: 'not_found' };
  return { address: `${database.supabaseUrl}/storage/v1${answer.signedURL}` };
}
