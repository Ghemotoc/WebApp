/**
 * The contract of the Translate button on a case page: what POST /api/translate-case takes and answers
 * (story S1-E18-04, part 2).
 *
 * Shared by the site (src/features/moderation/) and the server (server/translate-case.ts), so both check
 * the same shape. Imported with a relative path in server/, because Cloudflare's functions build doesn't
 * know the "@/" alias.
 */
import { z } from 'zod';

/** The request: which case. The moderator's own sign-in says who asks. */
export const translateCaseRequestSchema = z.object({ caseId: z.uuid() });

/** What a text of a case is: a title, the item's words, a private message, a report's note or an appeal. */
export const caseTextKinds = ['title', 'text', 'message', 'report', 'appeal'] as const;
export type CaseTextKind = (typeof caseTextKinds)[number];

/** The texts as admin_case_texts_to_translate() returns them. */
export const caseTextsSchema = z.array(
  z.object({
    kind: z.enum(caseTextKinds),
    text: z.string(),
    is_reported: z.boolean(),
    is_cut: z.boolean(),
  }),
);
export type CaseText = z.infer<typeof caseTextsSchema>[number];

/** One text with its English translation. */
export const translatedTextSchema = z.object({
  kind: z.enum(caseTextKinds),
  original: z.string(),
  en: z.string(),
  /** Whether the translation may leave something out, so the original is read in Firefox. */
  mayBeIncomplete: z.boolean(),
  /** Whether these are the reported words, or only what was around them. */
  isReported: z.boolean(),
  /** Whether only a part of a long text was translated. */
  isCut: z.boolean(),
});
export type TranslatedText = z.infer<typeof translatedTextSchema>;

/** The answer when it worked. */
export const translateCaseAnswerSchema = z.object({ texts: z.array(translatedTextSchema) });

/** Why there is no translation. */
export const translateCaseFailures = [
  // Nobody is signed in, or the sign-in ended.
  'signed_out',
  // Not a moderator, a case about children's safety, or the switch is off.
  'not_allowed',
  // The service or the database didn't answer. The case can still be decided.
  'unavailable',
] as const;
export type TranslateCaseFailure = (typeof translateCaseFailures)[number];

/** The answer when it didn't. */
export const translateCaseErrorSchema = z.object({ error: z.enum(translateCaseFailures) });
