/**
 * QuestionFields: "The three questions" as fields, with Reset (story S1-E3-24, board D21).
 *
 * Who shows it: StartSharing and, for a new version, SharedChapter. What it calls: nothing; the
 * words live in hooks/useThreeQuestions.ts.
 */
import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import { longestQuestion, questionFieldId, type ThreeQuestions } from '../hooks/useThreeQuestions';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/** What the fields need. */
export interface QuestionFieldsProps {
  fields: ThreeQuestions;
  /** Called on every change, so a note about the old words can close. */
  onEdit: () => void;
}

/**
 * Renders the three fields.
 *
 * @returns the section
 */
export function QuestionFields({ fields, onEdit }: QuestionFieldsProps) {
  const { t } = useFirstReadersTranslation();
  return (
    <section aria-labelledby="first-reader-questions" className="flex flex-col gap-5">
      <div className="flex flex-wrap items-center justify-between gap-x-4">
        <h2 id="first-reader-questions" className="m-0 type-heading text-ink-heading">
          {t('questions.heading')}
        </h2>
        <Button
          variant="text"
          onClick={() => {
            onEdit();
            fields.reset();
          }}
        >
          {t('questions.reset')}
        </Button>
      </div>
      {fields.questions.map((question, index) => (
        <TextInput
          // The three places never move, so the place is the key.
          key={questionFieldId(index)}
          id={questionFieldId(index)}
          label={t('questions.label', { number: index + 1 })}
          value={question}
          maxLength={longestQuestion}
          autoComplete="off"
          className="max-w-[640px]"
          errorMessage={
            fields.wasSentEmpty && question.trim() === '' ? t('questions.missing') : undefined
          }
          onChange={(event) => {
            onEdit();
            fields.set(index, event.target.value);
          }}
        />
      ))}
    </section>
  );
}
