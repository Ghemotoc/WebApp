/**
 * useFinishBirthDateForm: the date of birth part of the Finish account card (DOB-1b, board H17):
 * the three boxes' text, what is wrong with it, and the save.
 *
 * Who calls it: FinishAccountPage. What it calls: the same date rules as sign-up
 * (birthDateProblem, readBirthDate) and the save mutation it is given. A problem moves the focus
 * to the Day box, as every member form does (useMissingField's rule, design books item 9).
 */
import { useState } from 'react';

import type { BirthDateParts } from '@/features/auth/components/DateOfBirthField';
import { isoDay, readBirthDate, romanianDay } from '@/lib/birthDate';
import { birthDateProblem } from '@/schemas/signUp';

import { BirthDateSaveError } from '../api/finishAccount';

/** The boxes before anything is typed. */
const emptyParts: BirthDateParts = { birthDay: '', birthMonth: '', birthYear: '' };

/**
 * Holds the date and saves it.
 *
 * @param save - sends YYYY-MM-DD to set_my_birth_date(); rejects with BirthDateSaveError
 * @param dayBoxId - the Day box's id, focused when something is wrong
 * @returns parts, problem (a translation key in the auth texts), change(part, value) and submit()
 *   (resolves true when saved)
 */
export function useFinishBirthDateForm(
  save: (isoDate: string) => Promise<unknown>,
  dayBoxId: string,
) {
  const [parts, setParts] = useState<BirthDateParts>(emptyParts);
  const [problem, setProblem] = useState<string | undefined>(undefined);

  /** Shows a problem and puts the focus on the first box. */
  function showProblem(key: string) {
    setProblem(key);
    document.getElementById(dayBoxId)?.focus();
  }

  /** Checks the date as sign-up does, then saves it. */
  async function submit(): Promise<boolean> {
    // Step 1: the same check as sign-up, so the words match (a missing part, 30 February).
    const typedProblem = birthDateProblem(parts);
    const birthDate = readBirthDate(
      parts.birthDay,
      parts.birthMonth,
      parts.birthYear,
      romanianDay(),
    );
    if (typedProblem !== undefined || birthDate === null) {
      showProblem(typedProblem ?? 'signUp.errors.birthDateInvalid');
      return false;
    }
    // Step 2: save; a refusal names its rule (already saved, not a past day, another year).
    try {
      await save(isoDay(birthDate));
      setProblem(undefined);
      return true;
    } catch (error) {
      const rule = error instanceof BirthDateSaveError ? error.problem : 'other';
      showProblem(`finishAccount.problems.${rule}`);
      return false;
    }
  }

  return {
    parts,
    problem,
    change: (part: keyof BirthDateParts, value: string) =>
      setParts((current) => ({ ...current, [part]: value })),
    submit,
  };
}
