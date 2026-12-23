/**
 * BannedContentCount: how many banned accounts are past their twelve months, while the nightly job only
 * counts them (S1-E13-12; Oscar, BUILD ORDER, 23 Dec 2026: deletion is final, so staff see the count and
 * the founder is asked once before the first one).
 *
 * Who shows it: StaffDataRequestsPage. What it calls: useBannedContentCount(). It draws nothing while the
 * switch `banned_account_rights` is off, and once the job deletes.
 */
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { formatLocalDate } from '@/lib/local-time';

import { useBannedContentCount } from '../../hooks/useBannedContentCount';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

import { DataRequestSection } from './DataRequestSection';

/**
 * Renders the counts.
 *
 * @returns the section, an error, or nothing
 */
export function BannedContentCount() {
  const { t, i18n } = useDataRequestsTranslation();
  const { count, loadFailed } = useBannedContentCount();
  if (loadFailed) return <Notice tone="error">{t('bannedCount.loadFailed')}</Notice>;
  if (count === null) return null;
  const { months } = count;
  // The date has no time, so it is read at noon UTC: the same day in Romania.
  const nextOn =
    count.nextOn === null
      ? t('bannedCount.none')
      : formatLocalDate(new Date(`${count.nextOn}T12:00:00Z`), i18n.language, 'Europe/Bucharest');
  return (
    <DataRequestSection id="banned-content-count" heading={t('bannedCount.heading', { months })}>
      <p className="m-0 text-ink-muted">{t('bannedCount.intro', { months })}</p>
      <LabelRows
        rows={[
          { label: t('bannedCount.rows.over', { months }), value: String(count.over) },
          {
            label: t('bannedCount.rows.soon', { days: count.noticeDays }),
            value: String(count.soon),
          },
          { label: t('bannedCount.rows.nextOn'), value: nextOn },
        ]}
      />
    </DataRequestSection>
  );
}
