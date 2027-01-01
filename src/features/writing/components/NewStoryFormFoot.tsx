/**
 * NewStoryFormFoot: the row under every step of a new story (NEWLOOK-7a, boards D16, D02 and
 * D17; kit .formfoot).
 *
 * Over a hairline, left to right: the main button, then Back (from step 2), then Cancel, then the
 * meta line "Nothing is public until the first chapter is published." The main button is "Next"
 * with an arrow on steps 1 to 4 (it submits the form, so Enter in a field does the same) and
 * "Create and write chapter one" on step 5 ("… poem one" for a book of poems), with a quiet "Create
 * and import a file" beside it (S1-E3-31). Above the row: the
 * steps still to finish, in words, after a press of Create, and a failed save or a read-only
 * account in plain words.
 * Who shows it: NewStoryPage. What it calls: Button, Notice and the router's Link to /write.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { CreateAndImportButton } from '@/features/manuscript-import/components/CreateAndImportButton';

import type { NewStoryFormError } from '../hooks/useNewStoryForm';

/** What the row needs. */
export interface NewStoryFormFootProps {
  isFirstStep: boolean;
  isLastStep: boolean;
  isPoetry: boolean;
  isSubmitting: boolean;
  formError: NewStoryFormError | null;
  /** The titles of the steps that still hold a mistake, after a press of Create. */
  missingSteps: string[];
  onBack: () => void;
  /** Creates the story and opens the import (S1-E3-31). */
  onCreateAndImport: () => void;
}

/** The message and tone for each reason the story wasn't made. */
const formErrorNotices = {
  notActive: { tone: 'warning', key: 'newStory.notActive' },
  // 18+ needs a writer of 18 and over (ADULT-18a).
  adultNeeds18: { tone: 'warning', key: 'labels.adultNeeds18' },
  createFailed: { tone: 'error', key: 'newStory.createFailed' },
} as const;

/** The notices above the row: what is missing, and a failed save. */
function FootNotices({
  formError,
  missingSteps,
}: Pick<NewStoryFormFootProps, 'formError' | 'missingSteps'>) {
  const { t } = useTranslation('writing');
  return (
    <>
      {missingSteps.length > 0 && (
        <Notice tone="warning">{t('newStory.missing', { steps: missingSteps.join(', ') })}</Notice>
      )}
      {formError !== null && (
        <Notice tone={formErrorNotices[formError].tone}>
          {t(formErrorNotices[formError].key)}
        </Notice>
      )}
    </>
  );
}

/** The main button's words: Next, or Create on the last step (Creating… while it saves). */
function useMainWords({ isLastStep, isPoetry, isSubmitting }: NewStoryFormFootProps): string {
  const { t } = useTranslation('writing');
  if (!isLastStep) return t('newStory.next');
  if (isSubmitting) return t('newStory.creating');
  return t(isPoetry ? 'newStory.createPoem' : 'newStory.create');
}

/**
 * Renders the notices and the row.
 *
 * @returns the form's foot
 */
export function NewStoryFormFoot(props: NewStoryFormFootProps) {
  const { t } = useTranslation('writing');
  const mainWords = useMainWords(props);
  return (
    <div className="flex flex-col gap-4">
      <FootNotices formError={props.formError} missingSteps={props.missingSteps} />
      <div className="flex flex-wrap items-center gap-4 border-t border-border pt-6">
        {/* A submit button: the form's onSubmit moves on a step, or creates on the last one. */}
        <Button type="submit" disabled={props.isSubmitting}>
          {mainWords}
          {!props.isLastStep && <ActionIcon name="arrowRight" size={18} />}
        </Button>
        {props.isLastStep && (
          <CreateAndImportButton
            isDisabled={props.isSubmitting}
            onPress={props.onCreateAndImport}
          />
        )}
        {!props.isFirstStep && (
          <Button type="button" variant="secondary" onClick={props.onBack}>
            <ActionIcon name="arrowLeft" size={18} />
            {t('newStory.back')}
          </Button>
        )}
        <Link to="/write" className={buttonClassName({ variant: 'text' })}>
          {t('newStory.cancel')}
        </Link>
        <p className="m-0 type-meta">{t('newStory.nothingPublic')}</p>
      </div>
    </div>
  );
}
