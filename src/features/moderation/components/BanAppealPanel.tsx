/**
 * BanAppealPanel: the "Appeal by email" section of a banned account (S1-E10-30; DSA art. 20).
 *
 * A banned person can't sign in, so the appeal is a reply to the email about the ban. This says until when
 * they can appeal, shows the newest appeal and lets moderation and support staff record one. While an
 * appeal is open there is no second form.
 * Who shows it: AccountPage. What it calls: useBanAppeal's result and RecordAppealForm.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { dateLocaleFor } from '@/lib/romania-time';

import type { BanAppeal, EmailedAppeal } from '../api/banAppeal';
import type { useBanAppeal } from '../hooks/useBanAppeal';

import { RecordAppealForm } from './RecordAppealForm';

/** useBanAppeal's result. */
type AppealState = ReturnType<typeof useBanAppeal>;

/**
 * Turns "2027-06-23" into words.
 *
 * @returns a function that writes a calendar day in the page's language
 */
function useDayInWords() {
  const { i18n } = useTranslation();
  const format = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    dateStyle: 'long',
    timeZone: 'UTC',
  });
  return (day: string) => format.format(new Date(`${day}T00:00:00Z`));
}

/**
 * The last day to appeal and the newest appeal.
 *
 * @returns the label rows and, for a deleted address, that the answer goes by hand
 */
function AppealFacts({ banAppeal }: { banAppeal: BanAppeal }) {
  const { t } = useTranslation('moderation');
  const dayInWords = useDayInWords();
  const { appeal, appealUntil } = banAppeal;
  const rows = [];
  if (appealUntil !== null)
    rows.push({ label: t('banAppeal.until'), value: dayInWords(appealUntil) });
  if (appeal !== null) {
    const date = dayInWords(appeal.sentOn);
    rows.push({
      label: t('banAppeal.latest', { reference: appeal.reference, date }),
      value: t(`appeals.statuses.${appeal.status}`),
    });
  }
  return (
    <>
      {rows.length > 0 && <LabelRows rows={rows} />}
      {!banAppeal.hasEmail && <Notice tone="info">{t('banAppeal.noEmail')}</Notice>}
    </>
  );
}

/**
 * The button, then the form.
 *
 * @returns the button or the form
 */
function RecordAppeal({ state }: { state: AppealState }) {
  const { t } = useTranslation('moderation');
  const [isOpen, setIsOpen] = useState(false);
  /** Records it and closes the form; a refusal keeps the form with its words. */
  const record = (appeal: EmailedAppeal) => {
    state.record(appeal).then(
      () => setIsOpen(false),
      // The panel shows the reason (recordFailure).
      () => undefined,
    );
  };
  if (!isOpen) {
    return (
      <Button variant="secondary" className="self-start" onClick={() => setIsOpen(true)}>
        {t('banAppeal.open')}
      </Button>
    );
  }
  return (
    <RecordAppealForm
      isSaving={state.isRecording}
      onRecord={record}
      onCancel={() => setIsOpen(false)}
    />
  );
}

/**
 * Renders the section's content.
 *
 * @param props.state - useBanAppeal's result
 * @returns the facts and the form, or why there is none
 */
export function BanAppealPanel({ state }: { state: AppealState }) {
  const { t } = useTranslation('moderation');
  const { banAppeal, recordedReference } = state;
  if (banAppeal === null)
    return <Notice tone="error">{t('banAppeal.failures.unreachable')}</Notice>;
  const isTold = banAppeal.appealUntil !== null;
  const mayRecord = isTold && banAppeal.appeal?.status !== 'open';
  return (
    <div className="flex flex-col gap-4">
      <p className="m-0 text-ink-muted">{t('banAppeal.intro')}</p>
      {!isTold && <Notice tone="info">{t('banAppeal.notTold')}</Notice>}
      <AppealFacts banAppeal={banAppeal} />
      <div role="status">
        {recordedReference !== null && (
          <Notice tone="success">{t('banAppeal.done', { reference: recordedReference })}</Notice>
        )}
      </div>
      {state.recordFailure !== null && (
        <Notice tone="error">{t(`banAppeal.failures.${state.recordFailure}`)}</Notice>
      )}
      {mayRecord && <RecordAppeal state={state} />}
    </div>
  );
}
