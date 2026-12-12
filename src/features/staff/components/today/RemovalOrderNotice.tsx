/**
 * RemovalOrderNotice: an open removal order, above the Needs you list (story S1-E11-44,
 * criterion 2; S1-E10-09). EU Regulation 2021/784 art. 3(3) gives one hour from the order to
 * remove terrorist content, so the notice says the time left in words and links straight to it.
 *
 * Who shows it: StaffTodayList, once for each open order. Drawn as board S01's alert (NEWLOOK-14):
 * the shield, the order and its time in the staff warning colour (red by day, amber at night) on
 * its pale fill, and Open the order as the page's one main button.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { StaffMenuIcon } from '@/components/icons/StaffMenuIcon';

import { todayItemHref, type TodayItem } from '../../api/staffToday';
import { isOverdue, relativeTime } from '../../lib/todayTime';
import { dateLocaleFor } from '../../../../lib/romania-time';

/**
 * Renders the notice.
 *
 * @param props.order - the open removal order's row
 * @returns the warning box
 */
export function RemovalOrderNotice({ order }: { order: TodayItem }) {
  const { t, i18n } = useTranslation('staff');
  const now = new Date();
  const headingId = `removal-order-${order.recordId}`;
  // Step 1: the time left, or how long ago the hour ran out.
  const when =
    order.deadlineAt === null
      ? ''
      : relativeTime(order.deadlineAt, now, dateLocaleFor(i18n.language));
  const timeKey = isOverdue(order.deadlineAt, now)
    ? 'today.removalOrder.overdue'
    : 'today.removalOrder.timeLeft';

  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-wrap items-center gap-4 rounded-card border border-(--staff-warn) bg-(--staff-warn-bg) px-5 py-4 text-ink"
    >
      <span className="text-(--staff-warn)">
        <StaffMenuIcon name="safety" size={24} />
      </span>
      <div className="flex min-w-0 flex-[1_1_320px] flex-col gap-1">
        <h2 id={headingId} className="m-0 type-label font-semibold text-(--staff-warn)">
          {t('today.removalOrder.heading', { label: order.label ?? '' })}
        </h2>
        <p className="m-0 type-body font-semibold text-(--staff-warn)">{t(timeKey, { when })}</p>
        {order.detail !== null && <p className="m-0 max-w-none type-body">{order.detail}</p>}
      </div>
      <Link to={todayItemHref(order)} className={buttonClassName({ variant: 'primary' })}>
        {t('today.removalOrder.open')}
      </Link>
    </section>
  );
}
