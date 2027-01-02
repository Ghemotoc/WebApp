/**
 * useWordMeaning: the state of one word's look-up (story S1-E4-18a). Kept in the card's own state,
 * not in the app's shared cache, so a pressed word is never saved. Who uses it: WordMeaningCard.
 * What it calls: fetchWordMeaning.
 */
import { useEffect, useState } from 'react';

import type { WordMeaningAnswer } from '@/schemas/wordMeaning';

import { fetchWordMeaning } from '../api/wordMeaning';

/** "Looking it up" waits this long, so a quick answer doesn't blink (board B30). */
const SHOW_LOOKING_AFTER_MS = 300;

/** Where the look-up stands. */
export type WordLookUp =
  { state: 'asking' | 'looking' | 'failed' } | { state: 'answered'; answer: WordMeaningAnswer };

/**
 * Looks the word up, again when it changes.
 *
 * @param word - the chosen word
 * @returns where the look-up stands, and how to ask again after a failure
 */
export function useWordMeaning(word: string): { lookUp: WordLookUp; tryAgain: () => void } {
  const [attempt, setAttempt] = useState(0);
  // The result remembers what it answers, so an older word's answer is never shown for a new one.
  const asked = `${String(attempt)} ${word}`;
  const [result, setResult] = useState<{ asked: string; lookUp: WordLookUp } | null>(null);
  useEffect(() => {
    const request = new AbortController();
    const timer = window.setTimeout(() => {
      setResult({ asked, lookUp: { state: 'looking' } });
    }, SHOW_LOOKING_AFTER_MS);
    /** Keeps the outcome, unless the card has moved on. */
    function finish(lookUp: WordLookUp) {
      window.clearTimeout(timer);
      if (!request.signal.aborted) setResult({ asked, lookUp });
    }
    fetchWordMeaning(word, request.signal).then(
      (answer) => finish({ state: 'answered', answer }),
      () => finish({ state: 'failed' }),
    );
    return () => {
      window.clearTimeout(timer);
      request.abort();
    };
  }, [asked, word]);
  const lookUp: WordLookUp = result?.asked === asked ? result.lookUp : { state: 'asking' };
  return { lookUp, tryAgain: () => setAttempt((count) => count + 1) };
}
