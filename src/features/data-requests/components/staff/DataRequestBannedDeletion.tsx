/**
 * DataRequestBannedDeletion: the deletion a banned person asked for, on the data request's page
 * (S1-E13-11; Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026; GDPR art. 17).
 *
 * The order the panel follows: staff check and plan it, the letter with the copy link leaves for the
 * account's own address, and the content goes on the day in the letter. Staff can stop it, or let it
 * happen the next night once the person wrote that the copy is safe.
 * Who shows it: StaffDataRequestPage. What it calls: change() from useBannedDeletion().
 */
import { Notice } from '@/components/ui/Notice';
import { LabelRows } from '@/components/ui/LabelRows';
import { formatLocalDate, formatLocalDateTime } from '@/lib/local-time';

import type { BannedDeletion } from '../../api/bannedDeletion';
import type { useBannedDeletion } from '../../hooks/useBannedDeletion';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

import { DataRequestBannedDeletionActions } from './DataRequestBannedDeletionActions';
import { DataRequestSection } from './DataRequestSection';

/**
 * The planned day, the letter, the copy and the deletion.
 *
 * @returns the label rows
 */
function DeletionDates({ deletion }: { deletion: BannedDeletion }) {
  const { t, i18n } = useDataRequestsTranslation();
  const when = (isoTime: string | null) =>
    isoTime === null ? t('deletion.notYet') : formatLocalDateTime(new Date(isoTime), i18n.language);
  const day =
    deletion.deleteAfter === null
      ? t('deletion.notYet')
      : formatLocalDate(new Date(deletion.deleteAfter), i18n.language, 'Europe/Bucharest');
  return (
    <LabelRows
      rows={[
        { label: t('deletion.rows.day'), value: day },
        { label: t('deletion.rows.letterSent'), value: when(deletion.letterSentAt) },
        { label: t('deletion.rows.copyOpened'), value: when(deletion.copyOpenedAt) },
        { label: t('deletion.rows.contentDeleted'), value: when(deletion.contentDeletedAt) },
      ]}
    />
  );
}

/**
 * What stays for now, and why.
 *
 * @returns the list, or nothing when nothing waits
 */
function DeletionWaits({ deletion }: { deletion: BannedDeletion }) {
  const { t } = useDataRequestsTranslation();
  if (deletion.completedAt !== null || deletion.waits.length === 0) return null;
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 type-label font-semibold text-ink-heading">
        {t('deletion.waitsHeading')}
      </h3>
      <ul className="m-0 flex flex-col gap-1 pl-5 text-ink">
        {deletion.waits.map((wait) => (
          <li key={wait}>{t(`deletion.waits.${wait}`)}</li>
        ))}
      </ul>
    </div>
  );
}

/**
 * Renders the panel.
 *
 * @param props.state - useBannedDeletion's result
 * @returns the panel, or nothing for a request that isn't a banned person's deletion
 */
export function DataRequestBannedDeletion({
  state,
}: {
  state: ReturnType<typeof useBannedDeletion>;
}) {
  const { t } = useDataRequestsTranslation();
  const { deletion } = state;
  if (state.loadFailed) return <Notice tone="error">{t('deletion.loadFailed')}</Notice>;
  if (deletion === null) return null;
  return (
    <DataRequestSection id="data-request-deletion" heading={t('deletion.heading')}>
      <p className="m-0 text-ink-muted">{t('deletion.intro')}</p>
      {!deletion.isPlanned &&
        deletion.checks.map((check) => (
          <Notice key={check} tone="info">
            {t(`deletion.checks.${check}`)}
          </Notice>
        ))}
      {deletion.isPlanned && <DeletionDates deletion={deletion} />}
      {deletion.isPlanned && deletion.contentDeletedAt === null && (
        <p className="m-0 text-ink-muted">{t('deletion.keepOpen')}</p>
      )}
      <DeletionWaits deletion={deletion} />
      {deletion.completedAt !== null && <Notice tone="success">{t('deletion.done')}</Notice>}
      {state.changeFailure !== null && (
        <Notice tone="error">{t(`deletion.failures.${state.changeFailure}`)}</Notice>
      )}
      <DataRequestBannedDeletionActions deletion={deletion} state={state} />
    </DataRequestSection>
  );
}
