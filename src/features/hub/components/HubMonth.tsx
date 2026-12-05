/**
 * HubMonth: "Badges this month" in the Writers' hub's side column (bundle GAPS-12f; user story
 * 1.3, board A03-WritersHub). The Home page's writing month card links here ("See the badges").
 *
 * Five badges as rows in a box (NEWLOOK-3c, board A03 of the website new look), each with "Earned"
 * and a tick or "Not yet" written at its right, so colour is never the only sign. Private: only the writer sees it, and nobody is ranked.
 * Who shows it: WritersHubPage. What it calls: useHubMonth.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';

import { monthBadgeKeys, type HubMonth as HubMonthNumbers } from '../api/hubMonth';
import { useHubMonth } from '../hooks/useHubMonth';
import { useHubTranslation } from '../registerHubTranslations';

import { monthBadgesAnchor } from './HubMonthSummary';

/**
 * Renders "Badges this month" in a box: one row per badge with its state at the right, a hairline
 * under each (board A03 of the website new look draws "Milestones this month" the same way, kit
 * .lbox and .dl; the milestones themselves come with their own pull request).
 *
 * @returns the section, or nothing while the month loads
 */
export function HubMonth() {
  const { t } = useHubTranslation();
  const { month } = useHubMonth();
  if (month === null) return null;
  return (
    <section
      id={monthBadgesAnchor}
      aria-labelledby="hub-month-badges"
      className="flex scroll-mt-24 flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id="hub-month-badges" className="m-0 type-subheading text-ink-heading">
        {t('hub.month.badgesHeading')}
      </h2>
      <MonthBadges badges={month.badges} />
      <p className="m-0 type-meta text-ink-muted">{t('hub.month.note')}</p>
    </section>
  );
}

/**
 * The badges, earned or not yet: the state is written out ("Earned" with a tick, or "Not yet"),
 * so colour is never the only sign.
 *
 * @param props.badges - which badges the writer earned this month
 * @returns the list
 */
function MonthBadges({ badges }: { badges: HubMonthNumbers['badges'] }) {
  const { t } = useHubTranslation();
  return (
    <ul aria-labelledby="hub-month-badges" className="m-0 flex list-none flex-col p-0">
      {monthBadgeKeys.map((key) => (
        <li
          key={key}
          className="flex items-center justify-between gap-4 border-b border-hairline py-2"
        >
          <span className="type-meta text-ink-muted">{t(`hub.month.badges.${key}`)}</span>
          <span
            className={cn(
              'inline-flex items-center gap-1 text-right type-meta',
              badges[key] ? 'font-semibold text-ink-heading' : 'text-ink-muted',
            )}
          >
            {badges[key] && <CheckIcon aria-hidden="true" />}
            {badges[key] ? t('hub.month.earned') : t('hub.month.notYet')}
          </span>
        </li>
      ))}
    </ul>
  );
}
