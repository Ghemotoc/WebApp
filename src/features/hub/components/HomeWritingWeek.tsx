/**
 * HomeWritingWeek: "This week" in Home's side column (NEWLOOK-3c; board A01, kit .lbox, .wk and
 * .goal).
 *
 * The heading with "Change target" (Settings › Reading › Writing days), "3 of 4 writing days",
 * the week strip and "Missed a day? Don’t beat yourself up. You can start again today." (canvas V81), then, under a
 * line, the reading goal: the ring, "3 of 5 stories this month" and "Reading goal · only you see
 * it". The goal is opt-in (engagement idea 4), so it shows only once the member set one in the
 * Library. Staff switch the writing days (flag writing_days) and the reading goal (flag
 * reading_goal) on Staff › Hub; the card shows while either has something to show. Only the member
 * sees it.
 * Who shows it: MemberHomePage. What it calls: useWritingDays, WritingWeekBody, useReadingGoal and
 * ReadingGoalRing.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import type { ReadingGoal } from '@/features/library/api/readingGoal';
import { ReadingGoalRing } from '@/features/library/components/ReadingGoalRing';
import { useReadingGoal } from '@/features/library/hooks/useReadingGoal';

import { writingDaysSettingsPath, type WritingDays } from '../api/writingDays';
import { useWritingDays } from '../hooks/useWritingDays';
import { useHubTranslation } from '../registerHubTranslations';

import { WritingWeekBody } from './WritingWeekBody';

/** The goal under the week (or alone, when staff switched the week off). */
function HomeReadingGoal(props: { readingGoal: ReadingGoal; isUnderWeek: boolean }) {
  const { t } = useHubTranslation();
  const goal = props.readingGoal.goal;
  if (goal === null) return null;
  const done = props.readingGoal.finishedThisMonth;
  return (
    <div className={props.isUnderWeek ? 'tmc-goal tmc-goal--under-week' : 'tmc-goal'}>
      <ReadingGoalRing done={done} goal={goal.storiesPerMonth} />
      <div className="flex min-w-0 flex-col gap-1">
        <p className="m-0 type-label font-semibold text-ink-heading">
          {t('hub.readingGoal.progress', { done, count: goal.storiesPerMonth })}
        </p>
        <p className="m-0 type-meta text-ink-muted">{t('hub.readingGoal.note')}</p>
      </div>
    </div>
  );
}

/**
 * The parts the card shows: the week while staff keep it on, the goal while staff keep it on and
 * the member set one.
 *
 * @returns the week's numbers and the goal, each null when it doesn't show
 */
function useThisWeekParts(): { weekDays: WritingDays | null; shownGoal: ReadingGoal | null } {
  const { days } = useWritingDays();
  const { readingGoal } = useReadingGoal();
  const weekDays = days !== null && days.isWeekShown ? days : null;
  const shownGoal = readingGoal?.isShown === true && readingGoal.goal !== null ? readingGoal : null;
  return { weekDays, shownGoal };
}

/**
 * Renders the card.
 *
 * @returns the section, or nothing while loading, after a failure or while there is nothing to
 *   show (Home stays calm: the Writers' hub and the Library say when the numbers can't be read)
 */
export function HomeWritingWeek() {
  const { t } = useHubTranslation();
  const { weekDays, shownGoal } = useThisWeekParts();
  if (weekDays === null && shownGoal === null) return null;
  return (
    <section
      aria-labelledby="home-writing-week"
      className="flex flex-col rounded-card border border-hairline bg-paper p-6"
    >
      <div className="mb-3 flex items-baseline justify-between gap-4">
        <h2 id="home-writing-week" className="m-0 type-subheading text-ink-heading">
          {t('hub.writingDays.homeHeading')}
        </h2>
        {weekDays !== null && (
          <Link to={writingDaysSettingsPath} className={buttonClassName({ variant: 'text' })}>
            {t('hub.writingDays.changeTarget')}
          </Link>
        )}
      </div>
      {weekDays !== null && (
        <WritingWeekBody
          days={weekDays}
          withThisWeek={false}
          note={t('hub.writingDays.homeNote')}
        />
      )}
      {shownGoal !== null && (
        <HomeReadingGoal readingGoal={shownGoal} isUnderWeek={weekDays !== null} />
      )}
    </section>
  );
}
