/**
 * WeekPromptSection: this week's writing prompt on /prompts/earlier, with its stories inside the sky box
 * (S1-E11-121; Robert, 28 Dec 2026, 09:42 UTC: "Stories from prompts are best."; boards A21, A21b
 * and A21c of the canvas "Prompts page").
 *
 * With stories, the box has the prompt and the page's one main button at the left and the newest
 * three covers at the right from 1280 px, and the covers under the button on narrower screens. A
 * prompt nobody wrote from yet has the box to itself: larger words and no empty half. One line under
 * the box says that the first story shows there.
 * The box starts with "The prompt of this week" and has a link to the earlier prompts beside the
 * button (S1-E20-02, board R4-SmallNumbers, approved by Robert, 31 Dec 2026).
 * "See 9 more" opens the rest in a row under the box (MorePromptStories). It is closed when the
 * page opens. On a phone every story is in the box's own row, so neither shows there.
 * Who shows it: PromptsPage. What it calls: PromptBoxStories, MorePromptStories, PromptWriteLink.
 */
import { useId, useState } from 'react';
import { Link } from 'react-router';

import { cn } from '@/lib/utils';

import { daysUntilClose } from '../lib/hubDates';
import { promptShelfItems } from '../lib/promptShelfItems';
import { useHubTranslation } from '../registerHubTranslations';
import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

import { MorePromptStories } from './MorePromptStories';
import { PromptBoxStories, storiesInBox } from './PromptBoxStories';
import type { PromptPartProps } from './PromptSection';
import { PromptWriteLink } from './PromptWriteLink';

/** The id of the "Earlier prompts" heading on the page, which the box links to. */
export const earlierPromptsId = 'earlier-prompts';

/** What the section needs besides the prompt. */
interface WeekPromptSectionProps extends PromptPartProps {
  /** True when the page has earlier prompts to go to. */
  hasEarlier: boolean;
}

/** The sky box, before it takes its columns. */
const boxClasses =
  'grid min-w-0 items-center gap-6 overflow-hidden rounded-card bg-card-sky px-5 py-6 text-on-card min-[600px]:px-8';

/** The box with stories: the prompt and three covers side by side from 1280 px. */
const twoColumnClasses =
  'min-[600px]:py-8 min-[1280px]:grid-cols-[minmax(0,1fr)_392px] min-[1280px]:gap-8';

/**
 * What it is, the prompt, the main button, the day it ends and the way to the earlier prompts.
 *
 * @returns the left column, or the whole box while there is no story
 */
function PromptWords({ prompt, name, now, hasEarlier }: WeekPromptSectionProps) {
  const { t } = useHubTranslation();
  const hasStories = prompt.stories.length > 0;
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  return (
    <div className="flex min-w-0 flex-col gap-5">
      {/* A prompt without a short name already has these words as its heading. */}
      {prompt.tagName !== null && (
        <p className="m-0 type-meta text-on-card">{t('promptsPage.thisWeek')}</p>
      )}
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
        {hasEarlier && (
          <Link
            to={{ hash: earlierPromptsId }}
            className="hit-target inline-flex min-h-6 items-center type-label text-on-card underline underline-offset-3"
          >
            {t('promptsPage.earlier')}
          </Link>
        )}
      </div>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.prompt - this week's prompt and its stories, newest first
 * @param props.name - its heading
 * @param props.now - today, for the days left
 * @param props.hasEarlier - true when the page has earlier prompts to go to
 * @returns the section; its id is the prompt's ID, which "/prompts/earlier#<ID>" points to
 */
export function WeekPromptSection({ prompt, name, now, hasEarlier }: WeekPromptSectionProps) {
  const { t: tBox } = usePromptBoxTranslation();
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
        <PromptWords prompt={prompt} name={name} now={now} hasEarlier={hasEarlier} />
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
      {items.length === 0 && <p className="m-0 type-body text-ink-muted">{tBox('noStories')}</p>}
      {/* The place stays while the row is closed, because the button points to it. */}
      {moreItems.length > 0 && (
        <div id={moreId} hidden={!isOpen} className="max-[599px]:hidden">
          {isOpen && <MorePromptStories promptName={name} items={moreItems} />}
        </div>
      )}
    </section>
  );
}
