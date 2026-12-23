/**
 * AbuseImageStep: "Sexual image of a minor" on an open picture case (story S1-E10-18, REPORT-1;
 * Nora, SAFETY, 22 and 23 Dec 2026).
 *
 * While uploads aren't checked first (PICTURES-LIVE, Robert, 18 Dec 2026), such a picture reaches
 * staff as a report, so the case page offers the step that Pictures to check has. It asks for the
 * words the police will read and a note, and shows what the uploader will read. One press hides
 * the picture, saves the record, deletes the file and closes the account. If the record can't be
 * saved, the picture stays hidden, the file is kept and the button says "Try again".
 * Only staff with the picture review permission can press it; the others read who can. The
 * database also asks for the safeguarding permission on a safeguarding case.
 * Who shows it: OpenPictureDecision, on CasePage. What it calls: useCasePicture and the step it is given.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { languageAttributes } from '@/lib/text-direction';

import { useCasePicture } from '../hooks/useCaseClaim';
import type { useAbuseImageStep } from '../hooks/useAbuseImageStep';
import { abuseImageMessages, type AbuseImageMessages } from '../lib/abuseImageMessages';

import { MinorImageFields } from './MinorImageFields';

/** The step's state, from CasePage. */
type StepState = ReturnType<typeof useAbuseImageStep>;

/**
 * What the uploader will read once the notice leaves, in their language.
 *
 * @returns the preview
 */
function NoticePreview(props: { messages: AbuseImageMessages; language: string }) {
  const { t } = useTranslation('moderation');
  return (
    <div className="flex flex-col gap-2">
      <p className="m-0 font-semibold text-ink-heading">{t('abuseStep.preview')}</p>
      {[props.messages.pictureMessage, props.messages.accountMessage].map((message) => (
        <p
          key={message}
          className="m-0 text-ink-muted wrap-anywhere"
          {...languageAttributes(props.language)}
        >
          {message}
        </p>
      ))}
    </div>
  );
}

/** What the form needs. */
interface StepFormProps {
  caseId: string;
  uploaderLocale: string;
  step: StepState;
  onCancel: () => void;
}

/**
 * The form: the words for the police, the note, the preview and the button.
 *
 * @returns the form
 */
function StepForm({ caseId, uploaderLocale, step, onCancel }: StepFormProps) {
  const { t, i18n } = useTranslation('moderation');
  const [policeDescription, setPoliceDescription] = useState('');
  const [note, setNote] = useState('');
  const [wasSent, setWasSent] = useState(false);
  const messages = abuseImageMessages(i18n.getFixedT, uploaderLocale);
  const isNoteMissing = wasSent && note.trim() === '';

  /** Sends once both boxes are filled in; otherwise each empty one says so. */
  function submit(event: FormEvent) {
    event.preventDefault();
    setWasSent(true);
    if (policeDescription.trim() === '' || note.trim() === '') return;
    step.reject({
      caseId,
      policeDescription: policeDescription.trim(),
      ...messages,
      note: note.trim(),
    });
  }

  return (
    <form noValidate onSubmit={submit} className="flex flex-col gap-4">
      <MinorImageFields
        id="abuse-step-police"
        value={policeDescription}
        isMissing={wasSent && policeDescription.trim() === ''}
        onChange={setPoliceDescription}
      />
      <Textarea
        id="abuse-step-note"
        label={t('pictures.rejectNote')}
        hint={t('pictures.rejectNoteHint')}
        errorMessage={isNoteMissing ? t('case.form.noteMissing') : undefined}
        value={note}
        maxLength={2000}
        onChange={(event) => setNote(event.target.value)}
      />
      <NoticePreview messages={messages} language={uploaderLocale} />
      {step.failure !== null && <Notice tone="error">{t(`failures.${step.failure}`)}</Notice>}
      <ButtonRow>
        <Button type="submit" variant="destructive" disabled={step.isSaving}>
          {t(step.failure === null ? 'abuseStep.confirm' : 'abuseStep.tryAgain')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('pictures.cancel')}
        </Button>
      </ButtonRow>
    </form>
  );
}

/**
 * Renders the step.
 *
 * @param props.caseId - the open picture case
 * @param props.step - useAbuseImageStep's state
 * @returns the step, or null until the picture is known
 */
export function AbuseImageStep({ caseId, step }: { caseId: string; step: StepState }) {
  const { t } = useTranslation('moderation');
  const [isAsking, setIsAsking] = useState(false);
  const picture = useCasePicture(caseId, true).data;
  if (picture === undefined || picture === null) return null;
  return (
    <section
      aria-labelledby="abuse-step-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="abuse-step-heading" className="m-0 type-heading text-ink-heading">
        {t('abuseStep.heading')}
      </h2>
      <p className="m-0 text-ink-muted">
        {t(picture.canSee ? 'abuseStep.intro' : 'abuseStep.reviewersOnly')}
      </p>
      {picture.canSee && !isAsking && (
        <div>
          <Button variant="destructive" onClick={() => setIsAsking(true)}>
            {t('abuseStep.open')}
          </Button>
        </div>
      )}
      {picture.canSee && isAsking && (
        <StepForm
          caseId={caseId}
          uploaderLocale={picture.uploaderLocale}
          step={step}
          onCancel={() => setIsAsking(false)}
        />
      )}
    </section>
  );
}
