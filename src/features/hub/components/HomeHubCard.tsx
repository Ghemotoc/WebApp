/**
 * HomeHubCard: the Writers' hub card in Home's side column (NEWLOOK-3, board A01 of the website
 * new look: "Writers' hub" with "Open", the prompt of the week in Literata, how many writers tried
 * it, then the contest closing soonest under a line: "Winter Tales 2026 closes in 8 days").
 *
 * A short pointer to /hub, not the hub itself: the prompt is quoted, never answered here, and the
 * one way in is "Open". With no prompt yet the card says a new one comes soon; with no contest
 * open the contest line is left out.
 * Who shows it: MemberHomePage. What it calls: useHubPrompts (hub_writing_prompts()),
 * useHubContests (writers_hub_contests()) and daysUntilClose.
 */
import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { ActionIcon } from '@/components/icons/ActionIcon';

import type { HubContest } from '../api/hubContests';
import { useHubContests } from '../hooks/useHubContests';
import { useHubPrompts } from '../hooks/useHubPrompts';
import { daysUntilClose } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

import { HomeSectionHead } from './HomeSectionHead';

/**
 * The open contest that closes soonest.
 *
 * @param contests - the open contests
 * @param now - today
 * @returns that contest, or null when none is open
 */
function soonestContest(contests: HubContest[], now: Date): HubContest | null {
  let soonest: HubContest | null = null;
  for (const contest of contests) {
    const closesIn = daysUntilClose(contest.entriesCloseOn, now);
    if (soonest === null || closesIn < daysUntilClose(soonest.entriesCloseOn, now)) {
      soonest = contest;
    }
  }
  return soonest;
}

/**
 * "closes in 8 days", or "closes today" on the last day, said after the contest's name.
 *
 * @param contest - the contest
 * @param now - today
 * @param t - the hub namespace's translate function
 * @returns the words
 */
function closingLine(
  contest: HubContest,
  now: Date,
  t: ReturnType<typeof useHubTranslation>['t'],
): string {
  const daysLeft = daysUntilClose(contest.entriesCloseOn, now);
  if (daysLeft === 0) return t('hub.home.hubCard.closesToday');
  return t('hub.home.hubCard.closesIn', { count: daysLeft });
}

/**
 * Renders the card.
 *
 * @param props.now - today, for the days left
 * @returns the card
 */
export function HomeHubCard({ now }: { now: Date }) {
  const { t, i18n } = useHubTranslation();
  // The hub's name, the same words as in the account menu and on Write (S1-E21-01).
  const { t: promptLinksText } = usePromptLinksTranslation();
  const { prompts } = useHubPrompts();
  const { contests } = useHubContests();
  const isRomanian = i18n.language === 'ro';
  // Step 1: this week's prompt, the newest in the list.
  const prompt = prompts.find((each) => each.isCurrent) ?? null;
  const contest = soonestContest(contests, now);
  return (
    <section
      aria-labelledby="home-hub"
      className="box-surface flex flex-col gap-2 rounded-card p-6"
    >
      <HomeSectionHead
        headingId="home-hub"
        heading={promptLinksText('writersHub')}
        linkTo="/hub"
        linkWords={t('hub.home.hubCard.open')}
        size="side"
      />
      {/* Step 2: the prompt quoted in the story font, or a line while there is none. */}
      <p className="eyebrow m-0 pt-2">{t('hub.prompt.eyebrow')}</p>
      {prompt === null ? (
        <p className="m-0 text-ink-muted">{t('hub.prompt.empty')}</p>
      ) : (
        <>
          <blockquote className="m-0">
            <p
              lang={prompt.wordsLanguage}
              className="m-0 font-story type-subheading font-normal text-ink-heading"
            >
              {prompt.words}
            </p>
          </blockquote>
          {prompt.writerCount > 0 && (
            <p className="m-0 type-meta text-ink-muted">
              {t('hub.prompt.tried', { count: prompt.writerCount })}
            </p>
          )}
        </>
      )}
      {/* Step 3: the contest closing soonest, under a line. */}
      {contest !== null && (
        <p className="m-0 mt-2 flex items-center gap-2 border-t border-hairline pt-3">
          <ActionIcon name="award" size={20} className="shrink-0" />
          <span>
            <b className="text-ink-heading">{isRomanian ? contest.nameRo : contest.nameEn}</b>{' '}
            {closingLine(contest, now, t)}
          </span>
        </p>
      )}
    </section>
  );
}
