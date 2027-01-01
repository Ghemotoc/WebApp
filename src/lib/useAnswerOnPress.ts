/**
 * useAnswerOnPress: asks for something new at each press and keeps the last answer on screen until
 * the next one is here (S1-E11-129).
 *
 * Why: a plain mutation empties its answer the moment it is asked again, so a card that shows
 * "the newest answer, or else the first one" went back to the first one for a moment at every press.
 * Who calls it: useRandomNames (names for characters) and useRandomPrompt (writing prompts). What it
 * calls: useMutation.
 */
import { useMutation } from '@tanstack/react-query';
import { useState } from 'react';

/** The last answer and what a button may do. */
export interface AnswerOnPress<Wish, Answer> {
  /** The newest answer; undefined before the first one. */
  data: Answer | undefined;
  /** True when the last press got no answer; the earlier one stays in `data`. */
  isError: boolean;
  /** Asks again. */
  mutate: (wish: Wish) => void;
  /** Forgets the answer. */
  reset: () => void;
}

/**
 * Follows the presses.
 *
 * @param ask - reads one answer; it may throw, which sets `isError`
 * @returns the last answer and the two actions
 */
export function useAnswerOnPress<Wish, Answer>(
  ask: (wish: Wish) => Promise<Answer>,
): AnswerOnPress<Wish, Answer> {
  const [kept, setKept] = useState<{ answer: Answer } | null>(null);
  const { mutate, reset, isError } = useMutation({
    mutationFn: ask,
    onSuccess: (answer) => setKept({ answer }),
  });
  return {
    data: kept?.answer,
    isError,
    mutate: (wish) => mutate(wish),
    reset: () => {
      reset();
      setKept(null);
    },
  };
}
