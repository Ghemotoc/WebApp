/**
 * useThreeQuestions: the three question fields of the First readers page (story S1-E3-24).
 *
 * Who calls it: StartSharing (the usual questions to begin with) and SharedChapter (the questions
 * of the version that readers have now). What it calls: nothing outside this folder.
 */
import { useState } from 'react';

/** The longest question the database takes. */
export const longestQuestion = 200;

/** The id of a question's field, so the focus can move there. */
export function questionFieldId(index: number): string {
  return `first-reader-question-${index + 1}`;
}

/**
 * Follows the three questions.
 *
 * @param startingQuestions - what the fields hold at first
 * @returns questions; set(index, words); reset(), back to the starting questions; wasSentEmpty,
 *   true after a press with an empty field; areWritten(), which moves the focus to the first empty one
 */
export function useThreeQuestions(startingQuestions: string[]) {
  const [questions, setQuestions] = useState(startingQuestions);
  const [wasSentEmpty, setWasSentEmpty] = useState(false);

  /** True when each question has words; otherwise the first empty field gets the focus. */
  function areWritten(): boolean {
    const firstEmpty = questions.findIndex((question) => question.trim() === '');
    setWasSentEmpty(firstEmpty !== -1);
    if (firstEmpty === -1) return true;
    document.getElementById(questionFieldId(firstEmpty))?.focus();
    return false;
  }

  return {
    questions,
    set: (index: number, words: string) =>
      setQuestions((current) => current.map((old, place) => (place === index ? words : old))),
    reset: () => setQuestions(startingQuestions),
    wasSentEmpty,
    areWritten,
  };
}

/** What useThreeQuestions returns, for QuestionFields. */
export type ThreeQuestions = ReturnType<typeof useThreeQuestions>;
