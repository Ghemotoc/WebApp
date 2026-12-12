/**
 * WritingWeekBody: the writing week as boards A01 ("This week" on Home) and A03 ("Writing days"
 * on the Writers' hub) draw it: "3 of 4 writing days" (A03 adds "this week"; with no target,
 * "3 writing days"), the week strip, the streak's length for a member from 18 who keeps one, and
 * a note ("Missed a day? Don’t beat yourself up. You can start again today.", canvas V81)
 * (NEWLOOK-3c).
 * Who shows it: HubWritingDays and HomeWritingWeek. What it calls: WeekStrip.
 */
import type { WritingDays } from '../api/writingDays';
import { useHubTranslation } from '../registerHubTranslations';

import { WeekStrip } from './WeekStrip';

/**
 * "3 of 4 writing days this week", or "3 writing days this week" when no target is set.
 *
 * @returns the line's text
 */
function useWeekLine(days: WritingDays, withThisWeek: boolean): string {
  const { t } = useHubTranslation();
  const count = days.week.filter((day) => day.wrote).length;
  const suffix = withThisWeek ? 'ThisWeek' : '';
  if (days.daysPerWeek === null) return t(`hub.writingDays.noTarget${suffix}`, { count });
  return t(`hub.writingDays.ofTarget${suffix}`, { count, target: days.daysPerWeek });
}

/** The streak's line, only for a member from 18 who asked for it. */
function StreakLine({ days }: { days: WritingDays }) {
  const { t } = useHubTranslation();
  if (days.streak === null) return null;
  const key = days.streak.isRunning ? 'streak' : 'lastStreak';
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t(`hub.writingDays.${key}`, { count: days.streak.days })}
    </p>
  );
}

/**
 * The week line, the strip, the streak and the note, shared with Home's "This week".
 *
 * @returns the block
 */
export function WritingWeekBody(props: {
  days: WritingDays;
  withThisWeek: boolean;
  note?: string;
}) {
  const { t } = useHubTranslation();
  const line = useWeekLine(props.days, props.withThisWeek);
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 type-label font-semibold text-ink-heading">{line}</p>
      <WeekStrip days={props.days} />
      <StreakLine days={props.days} />
      <p className="m-0 type-meta text-ink-muted">{props.note ?? t('hub.writingDays.missedDay')}</p>
    </div>
  );
}
