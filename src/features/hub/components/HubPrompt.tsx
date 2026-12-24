/**
 * HubPrompt: the prompt of the week on the Writers' hub (bundle GAPS-12c; since NEWLOOK-3c the sky
 * block of board A03 in the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; the
 * empty block is HUBMATCH-5, Robert's decision of 28 Nov 2026, 20:18 UTC).
 *
 * One sky block, as Home's New chapter block: the small capital line ("Prompt of the week · ends
 * in 3 days"), the prompt in the reader's language in Literata, how many writers started a story
 * from it, then "Write from this prompt" (the page's one main button; the new-story screen
 * remembers the prompt) and "Another prompt" (a quiet button), which pages through the earlier
 * ones and back to the first. An earlier prompt can still be written from; it only loses "ends
 * in". With no prompt yet the block keeps its line with one quiet sentence and no buttons, and
 * fills itself once staff add a prompt.
 * The words are 28/34 and 24/30 on a phone, at most 46 characters a line, because the weekly
 * prompts are about 150 characters long (Sasha, DESIGN, 24 Dec 2026; S1-E11-104).
 * The campaign prompt is not here: HubCampaignPrompt shows it under this block (S1-E11-104).
 * Who shows it: WritersHubPage. What it calls: useHubPrompts → hub_writing_prompts().
 */
import { useId, useState } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import type { HubPrompt as HubPromptRow } from '../api/hubPrompts';
import { useHubPrompts } from '../hooks/useHubPrompts';
import { daysUntilClose } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

/** The sky block's look (board A03, kit .newch): the card colour with its own text colour. */
const blockClasses = 'flex flex-col gap-2 rounded-card bg-card-sky p-6 text-on-card lg:p-8';

/**
 * The small capital line: this week's prompt and how long it still runs, or an earlier one.
 *
 * @param props.prompt - the prompt shown
 * @param props.now - today, for the days left
 * @returns the words
 */
function promptLine(
  prompt: HubPromptRow,
  now: Date,
  t: ReturnType<typeof useHubTranslation>['t'],
): string {
  if (!prompt.isCurrent) return t('hub.prompt.earlierEyebrow');
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  const ends =
    daysLeft === 0 ? t('hub.prompt.endsToday') : t('hub.prompt.endsIn', { count: daysLeft });
  return `${t('hub.prompt.eyebrow')} · ${ends}`;
}

/**
 * The line under a prompt: "412 writers tried it · the best three go on Prompt picks".
 * The second half shows only for this week's prompt while staff keep Prompt picks on
 * (NEWLOOK-3c; the board's "Sunday shelf" is Prompt picks, Robert, 5 Dec 2026, 17:05 UTC).
 *
 * @param props.prompt - the prompt shown
 * @returns the line, or nothing when there is nothing to say
 */
function PromptMetaLine({ prompt }: { prompt: HubPromptRow }) {
  const { t } = useHubTranslation();
  const { isOn } = useFeatureFlags();
  const parts: string[] = [];
  if (prompt.writerCount > 0) parts.push(t('hub.prompt.tried', { count: prompt.writerCount }));
  if (prompt.isCurrent && isOn('prompt_picks', false)) {
    parts.push(parts.length === 0 ? t('hub.prompt.bestThreeFirst') : t('hub.prompt.bestThree'));
  }
  if (parts.length === 0) return null;
  return <p className="m-0">{parts.join(' · ')}</p>;
}

/**
 * The block while staff have written no prompt yet (HUBMATCH-5): the line stays in place with one
 * quiet sentence, so the block keeps its place on the page.
 *
 * @param props.headingId - the line's id, which names the section
 * @returns the empty block
 */
function EmptyPromptBlock({ headingId }: { headingId: string }) {
  const { t } = useHubTranslation();
  return (
    <section aria-labelledby={headingId} className={blockClasses}>
      <h2 id={headingId} className="eyebrow m-0 text-on-card">
        {t('hub.prompt.eyebrow')}
      </h2>
      <p className="m-0">{t('hub.prompt.empty')}</p>
    </section>
  );
}

/**
 * Renders the block.
 *
 * @param props.now - today, for the days left
 * @returns the sky block, the empty block, or a plain message when the prompts can't be read
 */
export function HubPrompt({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const { prompts, loadFailed } = useHubPrompts();
  // Which prompt shows: 0 is the newest; "Another prompt" moves to the next and wraps round.
  const [shownIndex, setShownIndex] = useState(0);
  const headingId = useId();
  if (loadFailed) return <Notice tone="error">{t('hub.prompt.loadFailed')}</Notice>;
  // The list can shrink while the block is open (staff delete one), so the index stays inside it.
  const prompt = prompts[shownIndex % Math.max(prompts.length, 1)];
  if (prompt === undefined) return <EmptyPromptBlock headingId={headingId} />;
  return (
    <section aria-labelledby={headingId} className={blockClasses}>
      {/* Step 1: the small line, which names the section. */}
      <h2 id={headingId} className="eyebrow m-0 text-on-card">
        {promptLine(prompt, now, t)}
      </h2>
      {/* Step 2: the prompt itself, announced when "Another prompt" swaps the words. */}
      <blockquote className="m-0">
        <p
          lang={prompt.wordsLanguage}
          aria-live="polite"
          className="m-0 max-w-[46ch] font-story type-heading break-words text-on-card min-[600px]:type-h2"
        >
          {prompt.words}
        </p>
      </blockquote>
      {/* Step 3: how many tried it, from the first writer, so a new prompt never reads "0",
          and, while staff keep Prompt picks on, that the best three may go there (board A03). */}
      <PromptMetaLine prompt={prompt} />
      <div className="mt-4 flex flex-wrap gap-3">
        <Link to={`/write/new?prompt=${prompt.promptId}`} className={buttonClassName()}>
          <ActionIcon name="pen" size={20} />
          {t('hub.prompt.write')}
        </Link>
        {prompts.length > 1 && (
          <Button
            variant="secondary"
            onClick={() => setShownIndex((shownIndex + 1) % prompts.length)}
          >
            <ActionIcon name="undo" size={20} />
            {t('hub.prompt.another')}
          </Button>
        )}
      </div>
    </section>
  );
}
