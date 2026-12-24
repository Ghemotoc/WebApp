/**
 * PromptSection: one writing prompt on the page /prompts, with its stories in one row (S1-E11-107;
 * board "Prompts page (proposed)", A21-Prompts).
 *
 * This week's prompt stands in the sky block of the Writers' hub, with the page's one main button
 * and the day it ends. Every other prompt has its days, its words and a quiet button; a campaign
 * also links to its own page while that page is live. Then the row: at most 20 covers, or one line
 * that invites the first writer. The number of stories shows from the first one, never "0".
 * Who shows it: PromptsPage. What it calls: Shelf, PromptWriteLink and the hub's dates.
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { Shelf } from '@/components/ui/Shelf';

import type { PromptOnPage } from '../api/promptsPage';
import { daysUntilClose, formatDayRange, formatLastDay } from '../lib/hubDates';
import { promptShelfItems } from '../lib/promptShelfItems';
import { useHubTranslation } from '../registerHubTranslations';

import { PromptWriteLink } from './PromptWriteLink';

/** What each part of the section needs. */
interface PromptPartProps {
  prompt: PromptOnPage;
  /** The section's heading. */
  name: string;
  /** Today, for the days left. */
  now: Date;
}

/**
 * How many stories the prompt has.
 *
 * @returns "3 stories", or an empty text for none, which MetaLine leaves out
 */
function useStoryCount(total: number): string {
  const { t } = useHubTranslation();
  return total === 0 ? '' : t('hub.spotlight.works', { count: total });
}

/**
 * This week's prompt: the sky block and the number of stories under it.
 *
 * @returns the block
 */
function CurrentPromptBody({ prompt, name, now }: PromptPartProps) {
  const { t } = useHubTranslation();
  const storyCount = useStoryCount(prompt.total);
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-col gap-4 rounded-card bg-card-sky px-6 py-5 text-on-card sm:p-8">
        <p
          lang={prompt.wordsLanguage}
          className="m-0 max-w-[46ch] font-story type-heading break-words text-on-card min-[600px]:type-h2"
        >
          {prompt.words}
        </p>
        <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
          <PromptWriteLink promptId={prompt.promptId} promptName={name} isMain />
          {/* The hub's words are written to follow a dot ("ends in 3 days"), so here they get a
              capital of their own. */}
          <p className="m-0 type-meta text-on-card first-letter:uppercase">
            {daysLeft === 0
              ? t('hub.prompt.endsToday')
              : t('hub.prompt.endsIn', { count: daysLeft })}
          </p>
        </div>
      </div>
      <MetaLine facts={[{ text: storyCount }]} />
    </div>
  );
}

/**
 * A campaign or an earlier prompt: its days and number of stories, its words, then the ways on.
 *
 * @returns the lines
 */
function PromptBody({ prompt, name, now }: PromptPartProps) {
  const { t, i18n } = useHubTranslation();
  const storyCount = useStoryCount(prompt.total);
  // A prompt that still runs says its last day; one that is over says both.
  const days = prompt.isCurrent
    ? t('hub.campaign.until', { date: formatLastDay(prompt.endsOn, i18n.language) })
    : formatDayRange(prompt.startsOn, prompt.endsOn, i18n.language, now);
  return (
    <div className="-mt-2 flex flex-col gap-4">
      <MetaLine facts={[{ text: days }, { text: storyCount }]} />
      <p lang={prompt.wordsLanguage} className="m-0 type-long break-words">
        {prompt.words}
      </p>
      <div className="flex flex-wrap items-center gap-x-6 gap-y-3">
        <PromptWriteLink promptId={prompt.promptId} promptName={name} isMain={false} />
        {prompt.campaignSlug !== null && (
          <Link
            to={`/c/${prompt.campaignSlug}`}
            className="hit-target inline-flex min-h-6 items-center type-label text-link underline"
          >
            {t('hub.campaign.openPage')}
          </Link>
        )}
      </div>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.prompt - the prompt and its stories
 * @param props.isThisWeek - true for the one prompt drawn in the sky block
 * @param props.now - today, for the days left
 * @returns the section; its id is the prompt's ID, which "/prompts#<ID>" points to
 */
export function PromptSection(props: { prompt: PromptOnPage; isThisWeek: boolean; now: Date }) {
  const { prompt, isThisWeek, now } = props;
  const { t } = useHubTranslation();
  // A prompt from before the short names (S1-E11-105) is called by what it is.
  const name =
    prompt.tagName ?? t(prompt.isCurrent ? 'hub.prompt.eyebrow' : 'hub.prompt.earlierEyebrow');
  const Body = isThisWeek ? CurrentPromptBody : PromptBody;
  return (
    <Shelf
      title={name}
      anchorId={prompt.promptId}
      toolbar={<Body prompt={prompt} name={name} now={now} />}
      items={promptShelfItems(prompt.stories)}
      totalCount={prompt.total}
      emptyNote={t('promptsPage.empty')}
    />
  );
}
