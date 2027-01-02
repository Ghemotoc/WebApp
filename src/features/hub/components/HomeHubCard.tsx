/**
 * HomeHubCard: the Writers' hub card in Home's side column (NEWLOOK-3, board A01 of the website
 * new look: "Writers' hub" with "Open", the prompt of the week in Literata in a lilac box, under
 * it "Prompt of the week · ends in 2 days · 412 writers tried it" (S1-E20-11, board R9-Home: no
 * small label above the prompt), then the contest closing soonest under a line: "Winter Tales 2026 closes in 8 days").
 *
 * A short pointer to /hub, not the hub itself: the prompt is quoted, never answered here, and the
 * one way in is "Open". With no prompt yet the card says a new one comes soon; with no contest
 * open the contest line is left out.
 * Who shows it: MemberHomePage. What it calls: useHubPrompts (hub_writing_prompts()),
 * useHubContests (writers_hub_contests()), daysUntilClose and BoxCard.
 */
import { Link } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { BoxCard } from '@/components/ui/BoxCard';

import type { HubContest } from '../api/hubContests';
import type { HubPrompt } from '../api/hubPrompts';
import { useHubContests } from '../hooks/useHubContests';
import { useHubPrompts } from '../hooks/useHubPrompts';
import { daysUntilClose } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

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
 * The prompt of the week quoted in the story font, then what is known about it in one line.
 *
 * @param props.prompt - this week's prompt
 * @param props.now - today, for the days left
 * @returns the quote and its facts line
 */
function WeekPrompt({ prompt, now }: { prompt: HubPrompt; now: Date }) {
  const { t } = useHubTranslation();
  // Step 1: how long it still runs, then how many tried it (left out while nobody has).
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  const facts = [
    daysLeft === 0 ? t('hub.prompt.endsToday') : t('hub.prompt.endsIn', { count: daysLeft }),
  ];
  if (prompt.writerCount > 0) {
    facts.push(t('hub.prompt.tried', { count: prompt.writerCount }));
  }
  return (
    <>
      <blockquote className="m-0 rounded-field bg-card-lilac px-4 py-3 text-on-card">
        <p
          lang={prompt.wordsLanguage}
          className="m-0 font-story type-subheading font-normal wrap-anywhere text-on-card"
        >
          {prompt.words}
        </p>
      </blockquote>
      {/* Step 2: "Prompt of the week" in bold leads the line, where a small label stood before. */}
      <p className="m-0 type-meta text-ink-muted">
        <b className="font-semibold text-ink-heading">{t('hub.prompt.eyebrow')}</b> ·{' '}
        {facts.join(' · ')}
      </p>
    </>
  );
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
    <BoxCard
      title={promptLinksText('writersHub')}
      titleAside={
        <Link to="/hub" className="font-semibold text-link underline">
          {t('hub.home.hubCard.open')}
        </Link>
      }
    >
      {/* Step 2: the prompt, or a line while there is none. */}
      {prompt === null ? (
        <p className="m-0 text-ink-muted">
          <b className="font-semibold text-ink-heading">{t('hub.prompt.eyebrow')}</b> ·{' '}
          {t('hub.prompt.empty')}
        </p>
      ) : (
        <WeekPrompt prompt={prompt} now={now} />
      )}
      {/* Step 3: the contest closing soonest, under a line. */}
      {contest !== null && (
        <p className="m-0 flex items-center gap-2 border-t border-hairline pt-3">
          <ActionIcon name="award" size={20} className="shrink-0" />
          <span>
            <b className="text-ink-heading">{isRomanian ? contest.nameRo : contest.nameEn}</b>{' '}
            {closingLine(contest, now, t)}
          </span>
        </p>
      )}
    </BoxCard>
  );
}
