/**
 * Asks our own server what a word means (story S1-E4-18a). Only the word is sent, in the body
 * (Vera, 1 Jan 2027). Who uses it: useWordMeaning. What it calls: POST /api/word-meaning
 * (server/word-meaning.ts).
 */
import type { WordMeaningAnswer } from '@/schemas/wordMeaning';

/**
 * Looks one word up in the English dictionary.
 *
 * @param word - the chosen word
 * @param signal - stops the request when the card goes
 * @returns the base word and up to three meanings; word null when the dictionary lacks it
 * @throws Error when there is no connection or the server can't answer (the word isn't in it)
 */
export async function fetchWordMeaning(
  word: string,
  signal: AbortSignal,
): Promise<WordMeaningAnswer> {
  const response = await fetch('/api/word-meaning', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ language: 'en', word }),
    signal,
  });
  if (!response.ok) throw new Error('word meaning unavailable');
  return (await response.json()) as WordMeaningAnswer;
}
