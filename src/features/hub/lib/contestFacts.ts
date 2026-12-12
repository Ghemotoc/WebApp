/**
 * contestFacts: the words the Writers' hub shows about an open contest (user story 1.3, board
 * A03-WritersHub): its deadline and its facts.
 * Who calls it: HubContests. What it calls: hubDates.
 */
import type { HubContest } from '../api/hubContests';
import type { MetaFact } from '@/components/ui/MetaLine';
import type { useHubTranslation } from '../registerHubTranslations';

import { daysUntilClose } from './hubDates';

export type Translate = ReturnType<typeof useHubTranslation>['t'];

/** The Contests and results page (NEWLOOK-3c, board A03). */
export const contestsPagePath = '/hub/contests';

/**
 * Who runs the contest, as board A03 writes it: "sponsored by Libris" when staff named a sponsor,
 * otherwise "<product name> contest" (NEWLOOK-3c).
 *
 * @returns the words
 */
export function organiserWords(sponsorName: string, t: Translate): string {
  if (sponsorName === '') return t('hub.contests.ourContest');
  return t('hub.contests.sponsoredBy', { sponsor: sponsorName });
}

/**
 * The contest's facts: who runs it, who it is for, the word limit, the prize and the entries so far.
 *
 * @returns the facts, each only when it is known
 */
export function contestFacts(contest: HubContest, t: Translate, isRomanian: boolean): MetaFact[] {
  // Board A03 names who runs the contest first (NEWLOOK-3c).
  const facts: MetaFact[] = [
    { text: organiserWords(contest.sponsorName, t) },
    // Its audience in the rating words the live sessions use too ("Young Adult" on the board).
    { text: t(`hub.sessions.rating.${contest.audience}`) },
  ];
  if (contest.wordLimit !== null) {
    const words = contest.wordLimit.toLocaleString(isRomanian ? 'ro' : 'en-GB');
    facts.push({ text: t('hub.contests.wordLimit', { count: contest.wordLimit, words }) });
  }
  const prize = isRomanian ? contest.prizeRo : contest.prizeEn;
  if (prize !== '') facts.push({ text: t('hub.contests.prize', { prize }) });
  if (contest.entryCount > 0) {
    facts.push({ text: t('hub.contests.entries', { count: contest.entryCount }) });
  }
  return facts;
}

/**
 * "Closes in 23 days", or "Closes today" on the last day.
 *
 * @returns the words
 */
export function closingWords(contest: HubContest, now: Date, t: Translate): string {
  const daysLeft = daysUntilClose(contest.entriesCloseOn, now);
  if (daysLeft === 0) return t('hub.contests.closesToday');
  return t('hub.contests.closesIn', { count: daysLeft });
}
