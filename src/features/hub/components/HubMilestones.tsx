/**
 * HubMilestones: "Milestones this month" in the Writers' hub's side column (NEWLOOK-3c; board
 * A03, kit .lbox and .dl; handover Features tab: "Milestones as text marks").
 *
 * The milestones reached this month, oldest first, each with its day ("9 Nov"), then the next one
 * still ahead marked "next", and the note "Text marks only, no badges to collect." The four
 * milestones are the first 5,000 words (left out when the goal is 5,000), 10 notes from readers
 * on one chapter, the first contest entry and the month's goal (api/writingDays.ts,
 * writing_milestones_of()). Staff switch the box off on Staff › Hub (flag writing_milestones).
 * Only the member sees it. Who shows it: WritersHubPage. What it calls: useWritingDays and
 * milestonesToShow.
 */
import { dateLocaleFor } from '@/lib/romania-time';

import { milestonesToShow, type Milestone } from '../api/writingDays';
import { useWritingDays } from '../hooks/useWritingDays';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Writes a milestone's day as the board does: "9 Nov" or "9 nov.".
 *
 * @param day - YYYY-MM-DD
 * @param language - the interface language
 * @returns the day's text
 */
function shortDay(day: string, language: string): string {
  // Noon UTC keeps the date on the same day in every time zone the browser may be in.
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    day: 'numeric',
    month: 'short',
    timeZone: 'UTC',
  }).format(new Date(`${day}T12:00:00Z`));
}

/** One row: the milestone's name and its day, or "next". */
function MilestoneRow({ milestone }: { milestone: Milestone }) {
  const { t, i18n } = useHubTranslation();
  const words =
    milestone.words === null
      ? ''
      : new Intl.NumberFormat(dateLocaleFor(i18n.language)).format(milestone.words);
  return (
    <div className="flex justify-between gap-4 border-b border-hairline">
      <dt className="type-meta text-ink-muted">
        {t(`hub.milestones.names.${milestone.key}`, { words })}
      </dt>
      <dd className="m-0 text-right type-label font-semibold text-ink-heading">
        {milestone.reachedOn === null
          ? t('hub.milestones.next')
          : shortDay(milestone.reachedOn, i18n.language)}
      </dd>
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the section, or nothing while loading, after a failure (the writing days box says
 *   so) or while staff switched it off
 */
export function HubMilestones() {
  const { t } = useHubTranslation();
  const { days } = useWritingDays();
  if (days === null || days.milestones === null) return null;
  const rows = milestonesToShow(days.milestones);
  return (
    <section
      aria-labelledby="hub-milestones"
      className="flex flex-col rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id="hub-milestones" className="m-0 mb-3 type-subheading text-ink-heading">
        {t('hub.milestones.heading')}
      </h2>
      <dl className="tmc-mark-list m-0 grid">
        {rows.map((milestone) => (
          <MilestoneRow key={milestone.key} milestone={milestone} />
        ))}
      </dl>
      <p className="tmc-mark-list__note m-0 type-meta text-ink-muted">{t('hub.milestones.note')}</p>
    </section>
  );
}
