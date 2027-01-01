/**
 * ChecklistBlock: questions a writer ticks while reading their own text (story S1-E11-126; board
 * A13n-Guide). The boxes are real checkboxes, and nothing is saved or sent: a line under them says so.
 *
 * Who shows it: GuideBlockView. What it calls: GuideWords.
 */
import { useId } from 'react';

import { useGuidePageTranslation } from '../../registerGuidePageTranslations';
import { GuideWords } from './GuideWords';

/**
 * Renders the questions.
 *
 * @param props.questions - the questions, in order
 * @param props.language - the guide's language
 * @returns a named group of checkboxes and the line under it
 */
export function ChecklistBlock(props: { questions: readonly string[]; language: string }) {
  const { t } = useGuidePageTranslation();
  const noteId = useId();
  return (
    <div className="flex flex-col gap-3">
      <div
        role="group"
        aria-label={t('guidePage.checklist')}
        aria-describedby={noteId}
        className="flex flex-col rounded-card border border-border bg-surface-inner px-5"
      >
        {props.questions.map((question, index) => (
          <label
            key={`${index}-${question}`}
            className="flex min-h-14 cursor-pointer items-start gap-4 border-b border-border py-4 last:border-b-0"
          >
            <input type="checkbox" className="size-6 shrink-0 cursor-pointer accent-(--link)" />
            <GuideWords markdown={question} language={props.language} look="plain" />
          </label>
        ))}
      </div>
      <p id={noteId} className="m-0 type-meta">
        {t('guidePage.ticksNotSaved')}
      </p>
    </div>
  );
}
