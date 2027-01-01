/**
 * WeekPromptSection: this week's writing prompt on /prompts/earlier, with its stories inside the sky box
 * (S1-E11-121; Robert, 28 Dec 2026, 09:42 UTC: "Stories from prompts are best."; boards A21, A21b
 * and A21c of the canvas "Prompts page").
 *
 * With stories, the box has the prompt and the page's one main button at the left and the newest
 * three covers at the right from 1280 px, and the covers under the button on narrower screens. A
 * prompt nobody wrote from yet has the box to itself: larger words, one line that invites the first
 * writer and no empty half.
 * "See 9 more" opens the rest in a row under the box (MorePromptStories). It is closed when the
 * page opens. On a phone every story is in the box's own row, so neither shows there.
 * Who shows it: PromptsPage. What it calls: PromptBoxStories, MorePromptStories, PromptWriteLink.
 */
import { useId, useState } from 'react';

import { cn } from '@/lib/utils';

import { daysUntilClose } from '../lib/hubDates';
import { promptShelfItems } from '../lib/promptShelfItems';
import { useHubTranslation } from '../registerHubTranslations';
import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

import { MorePromptStories } from './MorePromptStories';
import { PromptBoxStories, storiesInBox } from './PromptBoxStories';
import type { PromptPartProps } from './PromptSection';
import { PromptWriteLink } from './PromptWriteLink';

/** The sky box, before it takes its columns. */
const boxClasses =
  'grid min-w-0 items-center gap-6 overflow-hidden rounded-card bg-card-sky px-5 py-6 text-on-card min-[600px]:px-8';

/** The box with stories: the prompt and three covers side by side from 1280 px. */
const twoColumnClasses =
  'min-[600px]:py-8 min-[1280px]:grid-cols-[minmax(0,1fr)_392px] min-[1280px]:gap-8';

/**
 * The prompt, the main button and the day it ends; without stories also the invitation.
 *
 * @returns the left column, or the whole box while there is no story
 */
function PromptWords({ prompt, name, now }: PromptPartProps) {
  const { t } = useHubTranslation();
  const { t: tBox } = usePromptBoxTranslation();
  const hasStories = prompt.stories.length > 0;
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  return (
    <div className="flex min-w-0 flex-col gap-5">
      <p
        lang={prompt.wordsLanguage}
        className={cn(
          'm-0 font-story type-heading break-words text-on-card',
          hasStories ? 'max-w-[46ch]' : 'max-w-none min-[600px]:type-h2',
        )}
      >
        {prompt.words}
      </p>
      <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
        <PromptWriteLink promptId={prompt.promptId} promptName={name} isMain />
        {/* The hub's words are written to follow a dot ("ends in 3 days"), so here they get a
            capital of their own. */}
        <p className="m-0 type-meta text-on-card first-letter:uppercase">
          {daysLeft === 0 ? t('hub.prompt.endsToday') : t('hub.prompt.endsIn', { count: daysLeft })}
        </p>
      </div>
      {!hasStories && <p className="m-0 type-body text-on-card">{tBox('noStories')}</p>}
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.prompt - this week's prompt and its stories, newest first
 * @param props.name - its heading
 * @param props.now - today, for the days left
 * @returns the section; its id is the prompt's ID, which "/prompts/earlier#<ID>" points to
 */
export function WeekPromptSection({ prompt, name, now }: PromptPartProps) {
  const headingId = useId();
  const moreId = useId();
  const [isOpen, setIsOpen] = useState(false);
  const items = promptShelfItems(prompt.stories);
  // The row under the box starts at the fourth story, so no cover shows twice.
  const moreItems = items.slice(storiesInBox);
  return (
    <section
      id={prompt.promptId}
      aria-labelledby={headingId}
      className="flex min-w-0 scroll-mt-6 flex-col gap-4"
    >
      <h2 id={headingId} className="m-0 type-h2">
        {name}
      </h2>
      <div className={cn(boxClasses, items.length > 0 && twoColumnClasses)}>
        <PromptWords prompt={prompt} name={name} now={now} />
        {items.length > 0 && (
          <PromptBoxStories
            promptName={name}
            total={prompt.total}
            items={items}
            isOpen={isOpen}
            moreId={moreId}
            onToggle={() => setIsOpen(!isOpen)}
          />
        )}
      </div>
      {/* The place stays while the row is closed, because the button points to it. */}
      {moreItems.length > 0 && (
        <div id={moreId} hidden={!isOpen} className="max-[599px]:hidden">
          {isOpen && <MorePromptStories promptName={name} items={moreItems} />}
        </div>
      )}
    </section>
  );
}
