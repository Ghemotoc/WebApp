/**
 * HelpQuestion: one question of "Help me pick" on the names pages, with its step in words
 * (S1-E3-28, in a file of its own since S1-E3-34).
 *
 * Who shows it: HelpMePick and HelpSteps. What it calls: PickerQuestion, which the writing prompts
 * share, so both helpers look and behave the same.
 */
import type { ReactNode } from 'react';

import { PickerQuestion } from '@/components/ui/PickerQuestion';

import { useNamesTranslation } from '../registerNamesTranslations';

/**
 * A question: which step it is, the question as the heading, its answers and the way back.
 *
 * @param props.step - which question it is, from 1
 * @param props.steps - how many steps there are
 * @param props.question - the question
 * @param props.takesFocus - true once somebody has answered something: the focus then moves to the
 *   new question, but never while the page loads
 * @param props.children - the answers
 * @returns the question
 */
export function HelpQuestion(props: {
  step: number;
  steps: number;
  question: string;
  takesFocus: boolean;
  children: ReactNode;
}) {
  const { t } = useNamesTranslation();
  return (
    <PickerQuestion
      stepLine={t('helper.step', { n: props.step, m: props.steps })}
      question={props.question}
      takesFocus={props.takesFocus}
    >
      {props.children}
    </PickerQuestion>
  );
}
