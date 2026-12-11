/**
 * TodaySummaryLine: the line under the Today page's title, "Friday 20 November · 12 things need
 * you, most urgent first" (board S01, NEWLOOK-14).
 *
 * Who shows it: StaffHomePage. What it calls: useStaffToday (the same cached staff_today() read
 * the Needs you table uses, so it costs no second call) and Intl for the date, in Romanian time
 * like every staff deadline (S1-E11-44).
 */
import { useTranslation } from 'react-i18next';

import { useStaffToday } from '../../hooks/useStaffToday';
import { dateLocaleFor } from '../../../../lib/romania-time';

/**
 * Today's weekday, day and month in Romania, in the interface language.
 *
 * @param language - the interface language
 * @returns for example "Friday 20 November" or "vineri, 20 noiembrie"
 */
function todayInRomania(language: string): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    timeZone: 'Europe/Bucharest',
  }).format(new Date());
}

/**
 * Renders the line; while the list loads or after it failed it shows the date alone.
 *
 * @returns the meta line
 */
export function TodaySummaryLine() {
  const { t, i18n } = useTranslation('staff');
  const { items } = useStaffToday();
  const date = todayInRomania(i18n.language);
  // Step 1: the date alone until the list has loaded.
  if (items === null) return <p className="m-0 type-meta text-ink-muted">{date}</p>;
  // Step 2: how many things wait, or that nothing does.
  const text =
    items.length === 0
      ? t('today.summaryNone', { date })
      : t('today.summary', { date, count: items.length });
  return <p className="m-0 max-w-none type-meta text-ink-muted">{text}</p>;
}
