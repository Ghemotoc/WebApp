/**
 * PromptSection: one writing prompt on the page /prompts, with its stories in one row (S1-E11-107;
 * board "Prompts page (proposed)", A21-Prompts).
 *
 * A campaign or an earlier prompt: its days, its words and a quiet button; a campaign also links to
 * its own page while that page is live. Then the row: at most 20 covers, or one line that invites
 * the first writer. The number of stories shows from the first one, never "0". This week's prompt
 * is another component, WeekPromptSection.
 * Who shows it: PromptsPage. What it calls: Shelf, PromptWriteLink and the hub's dates.
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { Shelf } from '@/components/ui/Shelf';

import type { PromptOnPage } from '../api/promptsPage';
import { formatDayRange, formatLastDay } from '../lib/hubDates';
import { promptShelfItems } from '../lib/promptShelfItems';
import { useHubTranslation } from '../registerHubTranslations';
import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

import { PromptWriteLink } from './PromptWriteLink';

/** What the section and its words need. */
export interface PromptPartProps {
  prompt: PromptOnPage;
  /** The section's heading. */
  name: string;
  /** Today, for the days it ran or has left. */
  now: Date;
}

/**
 * A campaign or an earlier prompt: its days and number of stories, its words, then the ways on.
 *
 * @returns the lines
 */
function PromptBody({ prompt, name, now }: PromptPartProps) {
  const { t, i18n } = useHubTranslation();
  // An empty text for none, which MetaLine leaves out.
  const storyCount = prompt.total === 0 ? '' : t('hub.spotlight.works', { count: prompt.total });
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
 * @param props.name - its heading
 * @param props.now - today, for the days it ran
 * @returns the section; its id is the prompt's ID, which "/prompts/earlier#<ID>" points to
 */
export function PromptSection({ prompt, name, now }: PromptPartProps) {
  const { t } = usePromptBoxTranslation();
  return (
    <Shelf
      title={name}
      anchorId={prompt.promptId}
      toolbar={<PromptBody prompt={prompt} name={name} now={now} />}
      items={promptShelfItems(prompt.stories)}
      totalCount={prompt.total}
      emptyNote={t('noStories')}
      // A prompt that has ended stands under "Earlier prompts" on the page (S1-E20-02).
      isInGroup={!prompt.isCurrent}
    />
  );
}
