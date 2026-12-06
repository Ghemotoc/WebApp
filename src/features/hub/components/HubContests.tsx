/**
 * HubContests: "Contests" on the Writers' hub (GAPS-12a; since NEWLOOK-3c board A03 of the website
 * new look): the contest closing first in a box (the closing words in bold raspberry, its facts,
 * how to enter, "Enter the contest" and "Rules and prizes"), then the other open contests as a
 * list of links, each with its closing words and facts.
 *
 * Since NEWLOOK-3c the heading carries the board's "Contests and results" link (to /hub/contests),
 * each contest names who runs it ("<product name> contest", "sponsored by Libris"), and the
 * competitions running in the member's own classes follow the open contests as rows ("Class 9B:
 * My town in 2050 · Class contest · only the class sees it"), each a link to its class. With no
 * contest open the section keeps its heading with one quiet line (HUBMATCH-5).
 * Who shows it: WritersHubPage. What it calls: useHubContests → writers_hub_contests(),
 * useMyClassContests → my_class_contests(), closingWords and contestFacts, HomeSectionHead and
 * ClassContestItem.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { ClassContest } from '../api/contestsAndResults';
import type { HubContest } from '../api/hubContests';
import { useHubContests } from '../hooks/useHubContests';
import { useMyClassContests } from '../hooks/useMyClassContests';
import { closingWords, contestFacts, contestsPagePath } from '../lib/contestFacts';
import { useHubTranslation } from '../registerHubTranslations';

import { ClassContestItem } from './ClassContestItem';
import { HomeSectionHead } from './HomeSectionHead';

/**
 * The leading contest, in its box.
 *
 * @param props.contest - the contest that closes first
 * @param props.now - today, for the days left
 * @returns the box
 */
function LeadContest({ contest, now }: { contest: HubContest; now: Date }) {
  const { t, i18n } = useHubTranslation();
  const isRomanian = i18n.language === 'ro';
  const name = isRomanian ? contest.nameRo : contest.nameEn;
  const address = `/c/${contest.pageSlug}`;
  return (
    <article
      aria-labelledby="hub-lead-contest"
      className="box-surface flex flex-col gap-2 rounded-card p-6"
    >
      {/* Step 1: when it closes, first and in colour, then the contest's facts. */}
      <MetaLine
        facts={[
          { text: closingWords(contest, now, t), kind: 'deadline' },
          ...contestFacts(contest, t, isRomanian),
        ]}
      />
      <h3 id="hub-lead-contest" className="m-0 type-heading text-ink-heading">
        {name}
      </h3>
      <p className="m-0">{t('hub.contests.howToEnter')}</p>
      {/* Step 2: the two ways in. */}
      <div className="mt-2 flex flex-wrap items-center gap-4">
        <Link
          to={address}
          aria-label={t('hub.contests.enterLabel', { name })}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('hub.contests.enter')}
        </Link>
        <Link to={address} className="font-semibold text-link underline underline-offset-4">
          {t('hub.contests.rules')}
        </Link>
      </div>
    </article>
  );
}

/**
 * The other open contests, then the member's class contests, as links.
 *
 * @param props.contests - the contests after the first
 * @param props.classContests - the competitions running in the member's classes
 * @param props.now - today, for the days left
 * @returns the list, or nothing when there is no other contest
 */
function MoreContests({
  contests,
  classContests,
  now,
}: {
  contests: HubContest[];
  classContests: ClassContest[];
  now: Date;
}) {
  const { t, i18n } = useHubTranslation();
  if (contests.length === 0 && classContests.length === 0) return null;
  const isRomanian = i18n.language === 'ro';
  return (
    <ul aria-label={t('hub.contests.more')} className="m-0 list-none p-0">
      {contests.map((contest) => (
        <li key={contest.contestId} className="border-b border-hairline">
          <Link
            to={`/c/${contest.pageSlug}`}
            className="flex min-w-0 flex-col gap-1 py-3 text-ink no-underline hover:underline"
          >
            <span className="font-semibold break-words text-ink-heading">
              {isRomanian ? contest.nameRo : contest.nameEn}
            </span>
            <MetaLine
              facts={[
                { text: closingWords(contest, now, t) },
                ...contestFacts(contest, t, isRomanian),
              ]}
            />
          </Link>
        </li>
      ))}
      {classContests.map((classContest) => (
        <ClassContestItem
          key={`${classContest.spaceSlug}-${classContest.contestName}`}
          classContest={classContest}
        />
      ))}
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props.now - today, for the days left
 * @returns the section
 */
export function HubContests({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const { contests, loadFailed } = useHubContests();
  const { classContests } = useMyClassContests();
  const [lead, ...rest] = contests;
  return (
    <section aria-labelledby="hub-contests" className="flex flex-col gap-4">
      {/* Board A03: "Contests and results" at the heading's right opens every contest and the
          published results. */}
      <HomeSectionHead
        headingId="hub-contests"
        heading={t('hub.contests.emptyHeading')}
        linkTo={contestsPagePath}
        linkWords={t('hub.contests.andResults')}
      />
      {loadFailed && <Notice tone="error">{t('hub.contests.loadFailed')}</Notice>}
      {/* HUBMATCH-5: with no contest open the section keeps its place with one quiet line. */}
      {!loadFailed && lead === undefined && (
        <p className="m-0 text-ink-muted">{t('hub.contests.empty')}</p>
      )}
      {lead !== undefined && <LeadContest contest={lead} now={now} />}
      <MoreContests contests={rest} classContests={classContests} now={now} />
    </section>
  );
}
