/**
 * OwnAnswers: what the reader answered, once sent (story S1-E3-24). Each answer can be deleted; the
 * writer then no longer sees its words.
 *
 * Who shows it: FirstReadingPage, under the chapter and on a closed one. What it calls:
 * useFirstReading's run() through DeleteAnswer.
 */
import { useRef, useState } from 'react';

import type { FirstReading } from '../api/firstReading';
import type { FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

import { DeleteAnswer } from './DeleteAnswer';

/** The words of a question or an answer: plain text, with its line breaks, never a link. */
export const plainWordsClasses =
  'member-words m-0 type-body wrap-anywhere whitespace-pre-line text-ink';

/**
 * Renders the answers.
 *
 * @returns the section, or the line saying that the last one was deleted
 */
export function OwnAnswers({ item, state }: { item: FirstReading; state: FirstReadingState }) {
  const { t } = useFirstReadingTranslation();
  const headingRef = useRef<HTMLHeadingElement>(null);
  const [hasDeleted, setHasDeleted] = useState(false);
  if (item.answers.length === 0 && !hasDeleted) return null;

  /** Deletes one answer, then moves the focus to the heading, because its button is gone. */
  async function remove(answerId: string): Promise<boolean> {
    const problem = await state.run({ kind: 'delete', answerId });
    if (problem !== null) return false;
    setHasDeleted(true);
    headingRef.current?.focus();
    return true;
  }

  return (
    <section aria-labelledby="own-answers" className="flex flex-col gap-6">
      <div className="flex flex-col gap-1">
        <h2
          id="own-answers"
          ref={headingRef}
          tabIndex={-1}
          className="m-0 type-heading text-ink-heading"
        >
          {t('questions.sent')}
        </h2>
        <p role="status" className="m-0 type-meta text-ink-muted">
          {hasDeleted
            ? t('received.deleted')
            : t('questions.onlyWriter', { name: item.writer.displayName })}
        </p>
      </div>
      {item.answers.map((answer) => (
        <div key={answer.id} className="flex flex-col gap-2 border-t border-border pt-4">
          <h3 className="m-0 type-label font-semibold wrap-anywhere text-ink-heading">
            {answer.question}
          </h3>
          <p className={plainWordsClasses}>{answer.body}</p>
          <div className="flex flex-wrap items-center gap-4">
            <DeleteAnswer
              number={answer.number}
              isBusy={state.isBusy}
              onDelete={() => remove(answer.id)}
            />
          </div>
        </div>
      ))}
    </section>
  );
}
