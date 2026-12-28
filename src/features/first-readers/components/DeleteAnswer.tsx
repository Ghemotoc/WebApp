/**
 * DeleteAnswer: Delete under one answer, which asks once more in place, because a deleted answer
 * can't come back (WCAG 2.2, 3.3.4; story S1-E3-24, board D21e).
 *
 * Who shows it: OwnAnswers (the reader's own) and AnswersFromReader (the writer's Inbox). What it
 * calls: the onDelete it is given.
 */
import { useEffect, useRef, useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';

import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/** What Delete needs. */
export interface DeleteAnswerProps {
  /** The question's number, which the button's name ends with. */
  number: number;
  isBusy: boolean;
  /** Deletes the answer and says whether it worked. */
  onDelete: () => Promise<boolean>;
}

/** Puts the focus on the question once it takes the place of the button just pressed. */
function useFocusOnAsking(isAsking: boolean) {
  const questionRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (isAsking) questionRef.current?.focus();
  }, [isAsking]);
  return questionRef;
}

/**
 * Renders the word Delete, or the question once it was pressed.
 *
 * @returns the button, or the question with its two buttons
 */
export function DeleteAnswer({ number, isBusy, onDelete }: DeleteAnswerProps) {
  const { t } = useFirstReadingTranslation();
  const [isAsking, setIsAsking] = useState(false);
  const [hasFailed, setHasFailed] = useState(false);
  const questionRef = useFocusOnAsking(isAsking);

  /** Deletes; a failure stays here with its message. */
  async function deleteNow() {
    setHasFailed(false);
    if (!(await onDelete())) setHasFailed(true);
  }

  if (!isAsking) {
    return (
      <Button
        variant="text"
        // The tiny size keeps the 13 px words, the same as Report beside it.
        size="tiny"
        className="hit-target h-6 type-meta font-normal text-ink-muted"
        aria-label={t('answers.deleteName', { number })}
        onClick={() => setIsAsking(true)}
      >
        {t('answers.delete')}
      </Button>
    );
  }
  return (
    <div
      ref={questionRef}
      tabIndex={-1}
      role="group"
      aria-label={t('answers.deleteQuestion')}
      className="flex basis-full flex-col gap-3 outline-none"
    >
      <p className="m-0 type-body text-ink">{t('answers.deleteQuestion')}</p>
      {hasFailed && <Notice tone="error">{t('problems.failed')}</Notice>}
      <ButtonRow>
        <Button
          variant="destructive"
          size="small"
          disabled={isBusy}
          onClick={() => void deleteNow()}
        >
          {t('answers.deleteNow')}
        </Button>
        <Button variant="secondary" size="small" onClick={() => setIsAsking(false)}>
          {t('answers.keep')}
        </Button>
      </ButtonRow>
    </div>
  );
}
