/**
 * Deletes the file of a suspected abuse image, and says so when it can't (stories S1-E10-27 and
 * S1-E10-28; Nora, SAFETY, 23 Dec 2026). The nightly storage sweep is only a fallback, so staff must know when the
 * file is still there.
 *
 * Who calls it: server/abuse-image.ts, right after the record is saved, and "Try again" on the staff
 * pages through DELETE /api/abuse-image (functions/api/abuse-image.ts on Cloudflare,
 * server/pages-functions-plugin.ts locally). What it calls next: Supabase Storage with the
 * moderator's own sign-in. The Storage policies (abuse_image_files_delete) let them delete only a
 * file whose record they saved themselves, or one they started to delete with
 * admin_start_abuse_file_delete(), which logs them first; no other file can be deleted this way.
 */
import {
  abuseImageFileSchema,
  abuseImageRetrySchema,
  type AbuseImageFile,
} from '../src/schemas/abuseImage';

import {
  answer,
  callDatabase,
  failed,
  headersFor,
  storageAddress,
  type AbuseImageOptions,
  type AsModerator,
} from './abuse-image-calls';
import { bearerToken } from './picture-check';

/** The first try and two more (Nora, SAFETY, 23 Dec 2026). */
const deleteTries = 3;

/** The pause before another try, in milliseconds: a short fault in Storage has time to pass. */
const pauseBetweenTries = 300;

/**
 * Asks Storage once to delete the file.
 *
 * @returns true when Storage says it did
 */
async function deleteOnce(caller: AsModerator, file: AbuseImageFile): Promise<boolean> {
  const response = await fetch(storageAddress(caller, 'object', file), {
    method: 'DELETE',
    headers: headersFor(caller),
  }).catch(() => null);
  return response !== null && response.ok;
}

/**
 * Whether the file is already gone, for example because the sweep took it.
 *
 * Storage answers "not found" both for a missing file and for one the caller may not see, so the
 * database is asked first whether this caller may reach it.
 *
 * @returns true only when the caller would see the file and Storage has none
 */
async function isAlreadyGone(caller: AsModerator, file: AbuseImageFile): Promise<boolean> {
  // Step 1: may this person reach the file at all?
  const permission = await callDatabase(caller, 'abuse_image_file_may_go', {
    bucket: file.bucket,
    path: file.path,
  });
  if (permission === null || !permission.ok) return false;
  if ((await permission.json().catch(() => false)) !== true) return false;
  // Step 2: they may, so "not found" now means that there is no file.
  const address = storageAddress(caller, 'object/info/authenticated', file);
  const info = await fetch(address, { headers: headersFor(caller) }).catch(() => null);
  if (info === null || info.ok) return false;
  const problem = (await info.json().catch(() => null)) as { statusCode?: string } | null;
  return problem?.statusCode === '404';
}

/**
 * Deletes the file, trying three times.
 *
 * @param caller - the database and the moderator's token
 * @param file - where the file is
 * @returns true when the file is gone, false when it is still there or nobody can tell
 */
export async function deleteAbuseImageFile(
  caller: AsModerator,
  file: AbuseImageFile,
): Promise<boolean> {
  for (let attempt = 1; attempt <= deleteTries; attempt += 1) {
    if (await deleteOnce(caller, file)) return true;
    if (attempt < deleteTries)
      await new Promise((resolve) => setTimeout(resolve, pauseBetweenTries));
  }
  return isAlreadyGone(caller, file);
}

/**
 * Deletes the file of a record that still waits, for any picture reviewer (S1-E10-28).
 *
 * @param caller - the database and the reviewer's token
 * @param evidenceId - the record
 * @returns 200 with {} once the file is gone, else { error }
 */
async function deleteWaitingFile(caller: AsModerator, evidenceId: string): Promise<Response> {
  const parameters = { target_evidence_id: evidenceId };
  // Step 1: the database logs who asks, lets them reach the file and says where it is.
  const started = await callDatabase(caller, 'admin_start_abuse_file_delete', parameters);
  if (started === null) return failed('unreachable');
  const found: unknown = await started.json().catch(() => undefined);
  if (!started.ok) {
    const isRefused = (found as { code?: string } | undefined)?.code === '42501';
    return failed(isRefused ? 'not_allowed' : 'unreachable');
  }
  // Step 2: null means that the file went in the meantime, for example with the sweep.
  if (found === null) return answer({}, 200);
  const file = abuseImageFileSchema.safeParse(found);
  if (!file.success) return failed('unreachable');
  if (!(await deleteAbuseImageFile(caller, file.data))) return failed('file_not_deleted');
  // Step 3: the staff log says who deleted it. The file is gone even when this call fails, and the
  // log already says who started.
  await callDatabase(caller, 'admin_log_abuse_file_deleted', parameters);
  return answer({}, 200);
}

/**
 * Answers DELETE /api/abuse-image: "Try again" for a file that is still there.
 *
 * @param request - the file or its record (abuseImageRetrySchema) with the moderator's token
 * @param options - the database
 * @returns 200 with {} once the file is gone, else { error }: file_not_deleted when it is still there
 * Errors: none thrown; nothing is logged.
 */
export async function handleAbuseImageFile(
  request: Request,
  options: AbuseImageOptions,
): Promise<Response> {
  const wanted = abuseImageRetrySchema.safeParse(await request.json().catch(() => null));
  if (!wanted.success) return failed('invalid');
  const token = bearerToken(request);
  if (token === null) return failed('signed_out');
  const caller = { ...options, token };
  if ('evidenceId' in wanted.data) return deleteWaitingFile(caller, wanted.data.evidenceId);
  const isGone = await deleteAbuseImageFile(caller, wanted.data);
  return isGone ? answer({}, 200) : failed('file_not_deleted');
}
