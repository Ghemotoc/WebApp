/**
 * HubWritingDays: "Writing days" in the Writers' hub's side column (NEWLOOK-3c; board A03, kit
 * .lbox, .wk, .goal and .meter; handover Features tab: "Writing days with a weekly target; from
 * 18 an optional streak with two rest days").
 *
 * The heading with "Change target" (Settings › Reading › Writing days), the week
 * (WritingWeekBody: "3 of 4 writing days this week", the strip, "Missed a day? Don’t beat yourself up…", canvas V81)
 * and, under a line, the writing month: "closes in 10 days", the bar and "6,240 of 15,000 words
 * · 42% of the goal". Staff switch the whole box off on Staff › Hub (flag writing_days). Only
 * the member sees any of it.
 * Who shows it: WritersHubPage. What it calls: useWritingDays and WritingWeekBody.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { dateLocaleFor } from '@/lib/romania-time';

import {
  daysUntilMonthCloses,
  monthPercent,
  writingDaysSettingsPath,
  type WritingDays,
} from '../api/writingDays';
import { useWritingDays } from '../hooks/useWritingDays';
import { useHubTranslation } from '../registerHubTranslations';

import { WritingWeekBody } from './WritingWeekBody';

/**
 * The writing month under the week: the days left, the bar and the words against the goal.
 *
 * @returns the block
 */
function WritingMonth({ days }: { days: WritingDays }) {
  const { t, i18n } = useHubTranslation();
  const numbers = new Intl.NumberFormat(dateLocaleFor(i18n.language));
  const percent = monthPercent(days.month.words, days.month.goal);
  const words = numbers.format(days.month.words);
  const goal = numbers.format(days.month.goal);
  const daysLeft = daysUntilMonthCloses(days.today, days.month.lastDay);
  return (
    <div className="mt-4 flex flex-col border-t border-hairline pt-4">
      <div className="flex items-baseline justify-between gap-4">
        <p className="m-0 type-label font-semibold text-ink-heading">
          {t('hub.writingDays.monthHeading')}
        </p>
        <p className="m-0 type-meta text-ink-muted">
          {daysLeft === 0
            ? t('hub.writingDays.closesToday')
            : t('hub.writingDays.closesIn', { count: daysLeft })}
        </p>
      </div>
      <span
        role="img"
        aria-label={t('hub.writingDays.wordsOfGoal', { words, goal })}
        className="tmc-writing-meter mt-3 mb-2"
      >
        <span style={{ width: `${String(percent)}%` }} />
      </span>
      <p className="m-0 type-meta text-ink-muted">
        {t('hub.writingDays.monthLine', { words, goal, percent })}
      </p>
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the section, or nothing while loading or switched off
 */
export function HubWritingDays() {
  const { t } = useHubTranslation();
  const { days, loadFailed } = useWritingDays();
  if (loadFailed) return <Notice tone="error">{t('hub.writingDays.loadFailed')}</Notice>;
  if (days === null || !days.isWeekShown) return null;
  return (
    <section
      aria-labelledby="hub-writing-days"
      className="flex flex-col rounded-card border border-hairline bg-paper p-6"
    >
      <div className="mb-3 flex items-baseline justify-between gap-4">
        <h2 id="hub-writing-days" className="m-0 type-subheading text-ink-heading">
          {t('hub.writingDays.heading')}
        </h2>
        <Link to={writingDaysSettingsPath} className={buttonClassName({ variant: 'text' })}>
          {t('hub.writingDays.changeTarget')}
        </Link>
      </div>
      <WritingWeekBody days={days} withThisWeek />
      <WritingMonth days={days} />
    </section>
  );
}
