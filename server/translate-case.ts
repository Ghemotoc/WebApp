/**
 * The Translate button of a case page, server side (story S1-E18-04, part 2).
 *
 * POST /api/translate-case { caseId }, with the moderator's own sign-in:
 * 1. admin_case_texts_to_translate() decides whether this moderator may, logs the read and returns the
 *    texts, without usernames;
 * 2. each text goes to the service in a call of its own, into English, and gets a warning when its
 *    translation may leave something out (translation-gaps.ts);
 * 3. admin_mark_case_translated() remembers it, so a ban asks for a second yes and the notice says that
 *    a machine translated the text. Without that nothing is shown.
 * Nothing is stored or logged here (CLAUDE.md rule 12), and no service key is used (rule 2). When any
 * part fails the page says so, and the moderator can still decide the case.
 *
 * Who calls it: functions/api/translate-case.ts on Cloudflare, server/pages-functions-plugin.ts locally;
 * src/features/moderation/api/caseTranslation.ts asks for it.
 */
import {
  caseTextsSchema,
  translateCaseRequestSchema,
  type CaseText,
  type TranslateCaseFailure,
  type TranslatedText,
} from '../src/schemas/translateCase';

import type { TranslateText } from './case-translator';
import { bearerToken } from './picture-check';
import { mayLeaveSomethingOut } from './translation-gaps';

/** How long the service may take before the page says that it didn't answer. */
const longestWaitMs = 45_000;

/** What the handler needs from its surroundings. */
export interface TranslateCaseOptions {
  supabaseUrl: string;
  anonKey: string;
  /** The service; undefined where none is set up. */
  translate: TranslateText | undefined;
  /** Only the tests change it. */
  waitMs?: number;
}

/** The answer's HTTP status for each failure. */
const statusForFailure: Record<TranslateCaseFailure, number> = {
  signed_out: 401,
  not_allowed: 403,
  unavailable: 503,
};

/**
 * A JSON answer that no cache keeps.
 *
 * @returns the response
 */
function json(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/**
 * A failure as JSON, with its status.
 *
 * @returns the response
 */
function fail(failure: TranslateCaseFailure): Response {
  return json({ error: failure }, statusForFailure[failure]);
}

/** What a database function answered: its value, or why there is none. */
type DatabaseAnswer = { value: unknown } | { failure: TranslateCaseFailure };

/**
 * Calls a database function about the case, as the moderator.
 *
 * @param name - the function
 * @param caseId - the case
 * @param accessToken - the moderator's own sign-in
 * @param options - the database
 * @returns the value, or the failure: a refusal is not_allowed, an ended sign-in signed_out
 */
async function askDatabase(
  name: 'admin_case_texts_to_translate' | 'admin_mark_case_translated',
  caseId: string,
  accessToken: string,
  options: TranslateCaseOptions,
): Promise<DatabaseAnswer> {
  const response = await fetch(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ target_case_id: caseId }),
  }).catch(() => null);
  if (response === null) return { failure: 'unavailable' };
  if (response.status === 401) return { failure: 'signed_out' };
  if (response.status === 403) return { failure: 'not_allowed' };
  if (!response.ok) return { failure: 'unavailable' };
  return { value: await response.json().catch(() => null) };
}

/**
 * Translates every text into English.
 *
 * @param texts - the case's texts
 * @param translate - the service
 * @returns each text with its translation
 * Errors: rejects when one translation fails, so a moderator never decides on half of a case.
 */
function translateAll(texts: CaseText[], translate: TranslateText): Promise<TranslatedText[]> {
  return Promise.all(
    texts.map(async (text) => {
      const en = await translate(text.text);
      return {
        kind: text.kind,
        original: text.text,
        en,
        mayBeIncomplete: mayLeaveSomethingOut(text.text, en),
        isReported: text.is_reported,
        isCut: text.is_cut,
      };
    }),
  );
}

/**
 * Waits for the translations, or gives up.
 *
 * @param work - the translations
 * @param milliseconds - the longest wait
 * @returns the translations, or null when the service failed or was too slow
 */
async function translationsInTime(work: Promise<TranslatedText[]>, milliseconds: number) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const tooLate = new Promise<null>((resolve) => {
    timer = setTimeout(() => resolve(null), milliseconds);
  });
  try {
    // A failure of the service is an answer here: the page then says that it didn't work.
    return await Promise.race([work.catch(() => null), tooLate]);
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Answers POST /api/translate-case.
 *
 * @param request - { caseId }, with the moderator's sign-in as its bearer token
 * @param options - the database and the service
 * @returns { texts }, or { error } with its status; 400 for a bad request; 405 for another method.
 *   Errors: none thrown; nothing is logged.
 */
export async function handleTranslateCase(
  request: Request,
  options: TranslateCaseOptions,
): Promise<Response> {
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  const accessToken = bearerToken(request);
  if (accessToken === null) return fail('signed_out');
  const body = translateCaseRequestSchema.safeParse(await request.json().catch(() => null));
  if (!body.success) return json({ error: 'bad_request' }, 400);
  // Step 1: without a service, nothing is read.
  if (options.translate === undefined) return fail('unavailable');
  const { caseId } = body.data;
  // Step 2: the texts, if the database lets this moderator have them translated.
  const answer = await askDatabase('admin_case_texts_to_translate', caseId, accessToken, options);
  if ('failure' in answer) return fail(answer.failure);
  const texts = caseTextsSchema.safeParse(answer.value);
  if (!texts.success) return fail('unavailable');
  // Step 3: all of the texts or nothing.
  const translated = await translationsInTime(
    translateAll(texts.data, options.translate),
    options.waitMs ?? longestWaitMs,
  );
  if (translated === null) return fail('unavailable');
  // Step 4: the case remembers it before anybody reads it.
  const mark = await askDatabase('admin_mark_case_translated', caseId, accessToken, options);
  if ('failure' in mark) return fail(mark.failure);
  return json({ texts: translated }, 200);
}
