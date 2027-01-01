/**
 * PromptStories: the row of stories written from a prompt, under that prompt on the Writers' hub
 * (S1-E11-105; Robert, 24 Dec 2026, 13:07 UTC: "it will be showing in that specific weekly
 * challenge place").
 *
 * One scrolling line of at most 20, newest first (CLAUDE.md rule 20), or one quiet line while
 * nobody has published a story from the prompt. "View more" opens the prompt on the page of every
 * prompt, /prompts (S1-E11-107): beside the heading, and at the row's end too once there are more
 * than 20.
 * Who shows it: HubPrompt and HubCampaignPrompt. What it calls: usePromptStories →
 * prompt_stories(), and the shared Shelf with the cards of every story list.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { MAXIMUM_SHELF_ITEMS, Shelf } from '@/components/ui/Shelf';

import type { HubPrompt } from '../api/hubPrompts';
import { usePromptStories } from '../hooks/usePromptStories';
import { promptPlacePath } from '../lib/promptAddresses';
import { promptShelfItems } from '../lib/promptShelfItems';
import { useHubTranslation } from '../registerHubTranslations';
import { usePromptBoxTranslation } from '../registerPromptBoxTranslations';

/**
 * "View more" beside the heading of a row that fits in one shelf; a longer row brings its own.
 *
 * @param props.address - the prompt's place on /prompts
 * @param props.title - the row's heading, which a screen reader hears after the words
 * @returns the link
 */
function ViewMoreLink({ address, title }: { address: string; title: string }) {
  const { t } = useTranslation();
  return (
    <Link to={address} className={buttonClassName({ variant: 'text' })}>
      <span>
        {t('shelf.viewMore')} <span className="sr-only">{t('shelf.inRow', { title })}</span>
      </span>
    </Link>
  );
}

/**
 * Renders the row.
 *
 * @param props.prompt - the prompt the stories were written from
 * @returns the shelf, a quiet line, or a plain message when the stories can't be read
 */
export function PromptStories({ prompt }: { prompt: HubPrompt }) {
  const { t } = useHubTranslation();
  const { t: tBox } = usePromptBoxTranslation();
  const { data, isError } = usePromptStories(prompt.promptId);
  if (isError) return <Notice tone="error">{t('hub.prompt.storiesFailed')}</Notice>;
  // While it loads the row keeps the height of its quiet line, so the page moves less.
  if (data === undefined) return <div aria-hidden="true" className="min-h-6" />;
  // Without a story there is no heading either: one quiet line says it.
  if (data.stories.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{tBox('noStories')}</p>;
  }
  // The short name tells the weekly row and the campaign row apart.
  const title =
    prompt.tagName === null
      ? t('hub.prompt.storiesHeading')
      : t('hub.prompt.storiesOfNamed', { name: prompt.tagName });
  const address = promptPlacePath(prompt.promptId);
  const fitsInOneRow = data.total <= MAXIMUM_SHELF_ITEMS;
  return (
    <Shelf
      title={title}
      totalCount={data.total}
      seeAllHref={address}
      headerAction={fitsInOneRow ? <ViewMoreLink address={address} title={title} /> : undefined}
      items={promptShelfItems(data.stories)}
    />
  );
}
