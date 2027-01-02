/**
 * The question and the answer of POST /api/word-meaning (story S1-E4-18a). Who uses it:
 * server/word-meaning.ts checks the question; the reader's card and later the apps read the
 * answer. The word travels in the body, never in the address (Vera, 1 Jan 2027).
 */
import { z } from 'zod';

/** One word and the dictionary's language. Only the word is sent, never the sentence around it. */
export const wordMeaningRequestSchema = z.strictObject({
  language: z.literal('en'),
  word: z.string().trim().min(1).max(60),
});

/** Up to three meanings in all, by kind; `word` is null when the dictionary doesn't have it. */
export const wordMeaningResponseSchema = z.object({
  word: z.string().nullable(),
  groups: z.array(
    z.object({
      kind: z.enum(['noun', 'verb', 'adjective', 'adverb']),
      meanings: z.array(z.string()),
    }),
  ),
});

export type WordMeaningRequest = z.infer<typeof wordMeaningRequestSchema>;
export type WordMeaningAnswer = z.infer<typeof wordMeaningResponseSchema>;
