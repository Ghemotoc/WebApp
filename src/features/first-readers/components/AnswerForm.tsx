/**
 * AnswerForm: "Three questions from teo_ink" under the shared chapter (story S1-E3-24, board D21d).
 * The answers go once; one is enough.
 *
 * Before they are sent, the same two stops as in every other text box: the short rules before an
 * under-18's first post (MUST-1c) and "Post anyway?" when the words look like contact details
 * (MUST-1b). Asked for by Nora (SAFETY) and Vera (PRIVACY), 28 Dec 2026.
 * Who shows it: FirstReadingPage. What it calls: useFirstReading's run().
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { PersonalDetailsGateNote } from '@/features/privacy/components/PersonalDetailsNote';
import { usePersonalDetailsGate } from '@/features/privacy/hooks/usePersonalDetailsCheck';
import { RulesWalkthrough } from '@/features/safety/components/RulesWalkthrough';
import { useRulesBeforeSubmit } from '@/features/safety/hooks/useRulesWalkthrough';
import { useMissingField } from '@/lib/forms/useMissingField';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReading, SendingFailure, SharedCopy } from '../api/firstReading';
import type { FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/** The longest answer the database takes. */
const longestAnswer = 1000;

/** The id of one answer's box. */
const answerBoxId = (index: number) => `first-reader-answer-${index + 1}`;

/** Whose questions these are, and that the answers go once. */
function QuestionsHeader({ name }: { name: string }) {
  const { t } = useFirstReadingTranslation();
  const { names } = useMyNames();
  return (
    <div className="flex flex-col gap-2">
      <h2 id="first-reader-questions" className="m-0 type-heading wrap-anywhere text-ink-heading">
        {t('questions.heading', { name })}
      </h2>
      <p className="m-0 type-body wrap-anywhere text-ink-muted">
        {t('questions.once', { name, handle: names?.handle ?? '' })}
      </p>
    </div>
  );
}

/** What the form needs. */
export interface AnswerFormProps {
  item: FirstReading;
  copy: SharedCopy;
  state: FirstReadingState;
  unit: ChapterUnit;
}

/**
 * Renders the questions with their boxes.
 *
 * @returns the form
 */
export function AnswerForm({ item, copy, state, unit }: AnswerFormProps) {
  const { t } = useFirstReadingTranslation();
  const [answers, setAnswers] = useState(() => copy.questions.map(() => ''));
  const [failure, setFailure] = useState<SendingFailure | null>(null);

  /** Sends the three answers; a refusal shows above the button. */
  async function sendNow() {
    setFailure(null);
    const problem = await state.run({ kind: 'send', copyId: copy.id, answers });
    if (problem !== null) setFailure(problem.failure);
  }

  const gate = usePersonalDetailsGate({ text: answers.join('\n'), sendNow });
  const first = useRulesBeforeSubmit(gate.submit);
  const isEmpty = answers.every((answer) => answer.trim() === '');
  const missing = useMissingField(isEmpty, answerBoxId(0));

  return (
    <form
      aria-labelledby="first-reader-questions"
      onSubmit={missing.submitWhenReady(first.submit)}
      className="flex flex-col gap-6"
    >
      <QuestionsHeader name={item.writer.displayName} />
      {copy.questions.map((question, index) => (
        <Textarea
          // The three places never move, so the place is the key.
          key={answerBoxId(index)}
          id={answerBoxId(index)}
          label={question}
          maxLength={longestAnswer}
          value={answers[index] ?? ''}
          errorMessage={index === 0 && missing.isShown ? t('questions.missing') : undefined}
          onChange={(event) => {
            const typed = event.target.value;
            gate.whileEditing(() =>
              setAnswers((old) => old.map((answer, place) => (place === index ? typed : answer))),
            )(typed);
          }}
        />
      ))}
      <RulesWalkthrough
        walkthrough={first.rules}
        onClosed={() => document.getElementById(answerBoxId(0))?.focus()}
      />
      <PersonalDetailsGateNote gate={gate} isSending={state.isBusy} />
      {failure !== null && (
        <Notice tone="error">
          {t(failure === 'empty' ? 'questions.missing' : `problems.${failure}`, unitContext(unit))}
        </Notice>
      )}
      <ButtonRow>
        <Button type="submit" disabled={state.isBusy}>
          {t('questions.send')}
        </Button>
      </ButtonRow>
    </form>
  );
}
