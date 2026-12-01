/**
 * StaffTodayList: the Today page's open removal orders and its Needs you list (story S1-E11-44,
 * criteria 1 to 3).
 *
 * Who shows it: StaffHomePage. What it calls: useStaffToday → staff_today(), which lists only
 * what the person may act on, at most 50 items, removal orders first, then the soonest deadline.
 * An empty list says "Nothing waits for you." with when the last item closed.
 */
import { useTranslation } from 'react-i18next';

import type { TodayItem } from '../../api/staffToday';
import { useStaffToday } from '../../hooks/useStaffToday';
import { relativeTime } from '../../lib/todayTime';
import { dateLocaleFor } from '../../../../lib/romania-time';

import { RemovalOrderNotice } from './RemovalOrderNotice';
import { TodayRow } from './TodayRow';

/**
 * Renders the empty list: nothing waits, and when the last item closed.
 *
 * @param props.lastClosedAt - when an item last closed, or null
 * @returns the plain note
 */
function NothingWaits({ lastClosedAt }: { lastClosedAt: Date | null }) {
  const { t, i18n } = useTranslation('staff');
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body text-ink-heading">{t('today.empty')}</p>
      {lastClosedAt !== null && (
        <p className="m-0 type-meta text-ink-muted">
          {t('today.lastClosed', {
            when: relativeTime(lastClosedAt, new Date(), dateLocaleFor(i18n.language)),
          })}
        </p>
      )}
    </div>
  );
}

/**
 * Renders the list's body: loading, failed, empty or the rows.
 *
 * @param props.items - the waiting items other than removal orders, or null while loading
 * @param props.loadFailed - true when the read failed
 * @param props.lastClosedAt - when an item last closed, for the empty list
 * @returns the body
 */
function ListBody({
  items,
  loadFailed,
  lastClosedAt,
}: {
  items: TodayItem[] | null;
  loadFailed: boolean;
  lastClosedAt: Date | null;
}) {
  const { t } = useTranslation('staff');
  if (loadFailed) return <p className="m-0 text-ink-muted">{t('today.loadFailed')}</p>;
  if (items === null) {
    return (
      <p role="status" className="m-0 text-ink-muted">
        {t('today.loading')}
      </p>
    );
  }
  if (items.length === 0) return <NothingWaits lastClosedAt={lastClosedAt} />;
  return (
    <ul className="m-0 list-none p-0">
      {items.map((item) => (
        <TodayRow key={`${item.kind}:${item.recordId}`} item={item} />
      ))}
    </ul>
  );
}

/**
 * Renders the removal orders and the list.
 *
 * @returns the Needs you section, with any open removal order above it
 */
export function StaffTodayList() {
  const { t } = useTranslation('staff');
  const { items, loadFailed, lastClosedAt } = useStaffToday();
  // Step 1: removal orders sit above the list, not in it (criterion 2).
  const orders = items?.filter((item) => item.isRemovalOrder) ?? [];
  const waiting = items?.filter((item) => !item.isRemovalOrder) ?? null;

  return (
    <>
      {orders.map((order) => (
        <RemovalOrderNotice key={order.recordId} order={order} />
      ))}
      <section
        aria-labelledby="staff-today-needs-you"
        className="flex flex-col gap-3 rounded-card border border-border bg-surface p-6"
      >
        <h2 id="staff-today-needs-you" className="m-0 type-heading text-ink-heading">
          {t('today.needsYou')}
        </h2>
        <ListBody items={waiting} loadFailed={loadFailed} lastClosedAt={lastClosedAt} />
      </section>
    </>
  );
}
