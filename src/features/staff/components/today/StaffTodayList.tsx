/**
 * StaffTodayList: the Today page's open removal orders and its Needs you table (story S1-E11-44,
 * criteria 1 to 3; board S01 in NEWLOOK-14).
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
 * Renders the waiting items as board S01's table: a bordered box with the column names on the
 * Isabelline fill, one row per item, and "Most urgent first" at its foot. Under 768 px the column
 * names hide and each row's cells stack, so nothing scrolls sideways (CLAUDE.md rule 21).
 *
 * @param props.items - the waiting items, most urgent first
 * @returns the table
 */
function TodayTable({ items }: { items: TodayItem[] }) {
  const { t } = useTranslation('staff');
  const headClasses =
    'px-4 py-3 text-left type-meta font-semibold whitespace-nowrap text-ink-muted';
  return (
    <div className="overflow-hidden rounded-card border border-border bg-paper">
      <table className="w-full border-collapse max-md:block">
        <thead className="border-b border-border bg-surface max-md:sr-only">
          <tr>
            <th scope="col" className={headClasses}>
              {t('today.area')}
            </th>
            <th scope="col" className={headClasses}>
              {t('today.what')}
            </th>
            <th scope="col" className={headClasses}>
              {t('today.deadline')}
            </th>
            <th scope="col" className={headClasses}>
              {t('today.action')}
            </th>
          </tr>
        </thead>
        <tbody className="max-md:block">
          {items.map((item) => (
            <TodayRow key={`${item.kind}:${item.recordId}`} item={item} />
          ))}
        </tbody>
      </table>
      <p className="m-0 border-t border-border px-4 py-3 type-meta text-ink-muted">
        {t('today.mostUrgentFirst')}
      </p>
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
  return <TodayTable items={items} />;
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
      <section aria-labelledby="staff-today-needs-you" className="flex flex-col gap-4">
        <div className="flex flex-wrap items-baseline gap-3">
          <h2 id="staff-today-needs-you" className="m-0 type-h2 text-ink-heading">
            {t('today.needsYou')}
          </h2>
          <p className="m-0 type-meta text-ink-muted">{t('today.onlyYourAreas')}</p>
        </div>
        <ListBody items={waiting} loadFailed={loadFailed} lastClosedAt={lastClosedAt} />
      </section>
    </>
  );
}
