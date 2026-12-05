/**
 * HomeWritingWeek: "This week" in Home's side column (NEWLOOK-3c; board A01, kit .lbox and .wk).
 *
 * The heading with "Change target" (Settings › Reading › Writing days), "3 of 4 writing days",
 * the week strip and "The target comes from Settings. A missed day costs nothing." The board's
 * reading goal under it ("3 of 5 stories this month") is a feature of its own and joins this card
 * in its own pull request. Staff switch the writing days off on Staff › Hub (flag writing_days),
 * and the card goes with them. Only the member sees it.
 * Who shows it: MemberHomePage. What it calls: useWritingDays and WritingWeekBody.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

import { writingDaysSettingsPath } from '../api/writingDays';
import { useWritingDays } from '../hooks/useWritingDays';
import { useHubTranslation } from '../registerHubTranslations';

import { WritingWeekBody } from './WritingWeekBody';

/**
 * Renders the card.
 *
 * @returns the section, or nothing while loading, after a failure or while switched off (Home
 *   stays calm: the Writers' hub says when the numbers can't be read)
 */
export function HomeWritingWeek() {
  const { t } = useHubTranslation();
  const { days } = useWritingDays();
  if (days === null || !days.isWeekShown) return null;
  return (
    <section
      aria-labelledby="home-writing-week"
      className="flex flex-col rounded-card border border-hairline bg-paper p-6"
    >
      <div className="mb-3 flex items-baseline justify-between gap-4">
        <h2 id="home-writing-week" className="m-0 type-subheading text-ink-heading">
          {t('hub.writingDays.homeHeading')}
        </h2>
        <Link to={writingDaysSettingsPath} className={buttonClassName({ variant: 'text' })}>
          {t('hub.writingDays.changeTarget')}
        </Link>
      </div>
      <WritingWeekBody days={days} withThisWeek={false} note={t('hub.writingDays.homeNote')} />
    </section>
  );
}
