/**
 * ContestsPage: "Contests and results" at /hub/contests (NEWLOOK-3c), where the link at the right
 * of the Writers' hub's Contests heading goes (board A03 of the website new look; Robert, 5 Dec
 * 2026, 17:03 UTC: build every feature the boards show).
 *
 * Three lists, drawn as the hub draws its rows: the contests open for entries to this member
 * (closing words first, then who runs it, the word limit, the prize and the entries so far), the
 * competitions running in the member's own classes, and the contests whose results staff
 * published, newest first (when, the winner's pen name, the entries and who ran it). Every
 * contest opens its own landing page at /c/<slug>, where its rules and its full results are. A
 * visitor who isn't signed in sees the results and a log-in line, as on the hub.
 * Who shows it: the router (/hub/contests). What it calls: useHubContests, useMyClassContests,
 * useContestResults, HubRows, ClassContestItem and lib/contestFacts.
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { useSession } from '@/features/auth/hooks/useSession';
import { dateLocaleFor } from '@/lib/romania-time';

import type { ContestWithResults } from '../api/contestsAndResults';
import { useContestResults } from '../hooks/useContestResults';
import { useHubContests } from '../hooks/useHubContests';
import { useMyClassContests } from '../hooks/useMyClassContests';
import { closingWords, contestFacts, organiserWords, type Translate } from '../lib/contestFacts';
import { useHubTranslation } from '../registerHubTranslations';

import { ClassContestItem } from './ClassContestItem';
import { HubRows, type HubRow } from './HubRows';

/**
 * The open contests this member can enter, as rows.
 *
 * @param props.now - today, for the days left
 * @returns the section
 */
function OpenContests({ now }: { now: Date }) {
  const { t, i18n } = useHubTranslation();
  const { contests, isLoaded, loadFailed } = useHubContests();
  const isRomanian = i18n.language === 'ro';
  if (loadFailed) return <Notice tone="error">{t('hub.contests.loadFailed')}</Notice>;
  // Each contest: its name, then when it closes (in colour) and its facts.
  const rows: HubRow[] = contests.map((contest) => ({
    key: contest.contestId,
    title: isRomanian ? contest.nameRo : contest.nameEn,
    href: `/c/${contest.pageSlug}`,
    facts: [
      { text: closingWords(contest, now, t), kind: 'deadline' },
      ...contestFacts(contest, t, isRomanian),
    ],
  }));
  return (
    <>
      <HubRows headingId="contests-open" heading={t('hub.contestsPage.openHeading')} rows={rows} />
      {isLoaded && rows.length === 0 && (
        <p className="m-0 text-ink-muted">{t('hub.contests.empty')}</p>
      )}
    </>
  );
}

/**
 * The competitions running in the member's classes; nothing when there are none.
 *
 * @returns the section, or nothing
 */
function ClassContests() {
  const { t } = useHubTranslation();
  const { classContests } = useMyClassContests();
  if (classContests.length === 0) return null;
  return (
    <section aria-labelledby="contests-classes" className="flex flex-col">
      <h2 id="contests-classes" className="m-0 mb-3 type-h2 text-ink-heading">
        {t('hub.contestsPage.classesHeading')}
      </h2>
      <ul className="m-0 list-none p-0">
        {classContests.map((classContest) => (
          <ClassContestItem
            key={`${classContest.spaceSlug}-${classContest.contestName}`}
            classContest={classContest}
          />
        ))}
      </ul>
    </section>
  );
}

/**
 * One finished contest as a row: when the results went up, the winner, the entries and who ran it.
 *
 * @returns the row
 */
function resultRow(contest: ContestWithResults, t: Translate, language: string): HubRow {
  const day = new Intl.DateTimeFormat(dateLocaleFor(language), {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(new Date(contest.resultsPublishedAt));
  const facts: HubRow['facts'] = [{ text: t('hub.contestsPage.resultsOn', { day }) }];
  // The winner by pen name only when staff named one.
  if (contest.winnerName !== '') {
    facts.push({ text: t('hub.contestsPage.winner', { name: contest.winnerName }) });
  }
  facts.push({ text: t('hub.contests.entries', { count: contest.entryCount }) });
  facts.push({ text: organiserWords(contest.sponsorName, t) });
  return {
    key: contest.contestId,
    title: language === 'ro' ? contest.nameRo : contest.nameEn,
    href: `/c/${contest.pageSlug}`,
    facts,
  };
}

/**
 * The contests whose results are published, newest first.
 *
 * @returns the section
 */
function PublishedResults() {
  const { t, i18n } = useHubTranslation();
  const { results, isLoaded, loadFailed } = useContestResults();
  if (loadFailed) return <Notice tone="error">{t('hub.contestsPage.resultsLoadFailed')}</Notice>;
  const rows = results.map((contest) => resultRow(contest, t, i18n.language));
  return (
    <>
      <HubRows
        headingId="contests-results"
        heading={t('hub.contestsPage.resultsHeading')}
        rows={rows}
      />
      {isLoaded && rows.length === 0 && (
        <p className="m-0 text-ink-muted">{t('hub.contestsPage.resultsEmpty')}</p>
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the page
 */
export function ContestsPage() {
  const { t } = useHubTranslation();
  const { userId, isKnown } = useSession();
  // One moment for every "closes in" on the page.
  const now = new Date();
  return (
    <PageContainer className="flex flex-col gap-10 pt-8 pb-16">
      <title>{t('hub.contestsPage.documentTitle', { productName: brand.productName })}</title>
      <header className="flex flex-col gap-2">
        <Link to="/hub" className="self-start type-body font-semibold text-link underline">
          {t('hub.contestsPage.backToHub')}
        </Link>
        <h1 className="page-title">{t('hub.contests.andResults')}</h1>
        <p className="m-0 type-long text-ink-muted">{t('hub.contestsPage.intro')}</p>
      </header>
      {/* Signed out: a log-in line instead of the lists that depend on the member. */}
      {isKnown && userId === null && (
        <p className="m-0 text-ink-muted">
          {t('hub.contestsPage.signedOut')}{' '}
          <Link to="/sign-in" className="text-link underline">
            {t('hub.logIn')}
          </Link>
        </p>
      )}
      {userId !== null && <OpenContests now={now} />}
      {userId !== null && <ClassContests />}
      <PublishedResults />
    </PageContainer>
  );
}
