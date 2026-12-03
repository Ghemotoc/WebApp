/**
 * RemovalOrderNotice: an open removal order, above the Needs you list (story S1-E11-44,
 * criterion 2; S1-E10-09). EU Regulation 2021/784 art. 3(3) gives one hour from the order to
 * remove terrorist content, so the notice says the time left in words and links straight to it.
 *
 * Who shows it: StaffTodayList, once for each open order. Amber only for this warning (staff
 * pages at night, 22 Nov 2026).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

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
      className="flex flex-col gap-2 rounded-card border border-(--warning-border) bg-(--warning-bg) p-4 text-(--warning-text)"
    >
      <h2 id={headingId} className="m-0 type-subheading">
        {t('today.removalOrder.heading', { label: order.label ?? '' })}
      </h2>
      {order.detail !== null && <p className="m-0 type-body">{order.detail}</p>}
      <p className="m-0 type-body font-semibold">{t(timeKey, { when })}</p>
      <Link
        to={todayItemHref(order)}
        className="self-start type-label text-(--warning-text) underline"
      >
        {t('today.removalOrder.open')}
      </Link>
    </section>
  );
}
