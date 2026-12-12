/**
 * ClassContestItem: one competition running in one of the member's classes, as a row of the
 * hub's Contests list and of the Contests and results page (NEWLOOK-3c, board A03: "Class 9B: My
 * town in 2050 · Class contest · only the class sees it").
 *
 * The title names the class and the competition and links to the class page, where the class
 * takes part (S1-E8-15); the meta line says it is a class contest that only the class sees.
 * Who shows it: HubContests and ContestsPage. What it calls: MetaLine.
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';

import type { ClassContest } from '../api/contestsAndResults';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the row as a list item.
 *
 * @param props.classContest - the competition and its class
 * @returns the list item
 */
export function ClassContestItem({ classContest }: { classContest: ClassContest }) {
  const { t } = useHubTranslation();
  return (
    <li className="border-b border-hairline">
      <Link
        to={`/spaces/${encodeURIComponent(classContest.spaceSlug)}`}
        className="flex min-w-0 flex-col gap-1 py-3 text-ink no-underline hover:underline"
      >
        {/* Class and competition names are the teacher's own words, shown as typed. */}
        <span className="font-semibold break-words text-ink-heading">
          {t('hub.contests.classTitle', {
            className: classContest.className,
            contestName: classContest.contestName,
          })}
        </span>
        <MetaLine
          facts={[{ text: t('hub.contests.classContest') }, { text: t('hub.contests.classOnly') }]}
        />
      </Link>
    </li>
  );
}
