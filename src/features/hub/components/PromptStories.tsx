/**
 * PromptStories: the row of stories written from a prompt, under that prompt on the Writers' hub
 * (S1-E11-105; Robert, 24 Dec 2026, 13:07 UTC: "it will be showing in that specific weekly
 * challenge place").
 *
 * One scrolling line of at most 20, newest first (CLAUDE.md rule 20), or one quiet line while
 * nobody has published a story from the prompt. The page with every story comes with S1-E11-107;
 * until then the row has no "View more".
 * Who shows it: HubPrompt and HubCampaignPrompt. What it calls: usePromptStories →
 * prompt_stories(), and the shared Shelf with the cards of every story list.
 */
import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { Notice } from '@/components/ui/Notice';
import { Shelf } from '@/components/ui/Shelf';
import { ListedStoryCard } from '@/features/discovery/components/ListedStoryCard';

import type { HubPrompt } from '../api/hubPrompts';
import { usePromptStories } from '../hooks/usePromptStories';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the row.
 *
 * @param props.prompt - the prompt the stories were written from
 * @returns the shelf, a quiet line, or a plain message when the stories can't be read
 */
export function PromptStories({ prompt }: { prompt: HubPrompt }) {
  const { t } = useHubTranslation();
  const { data, isError } = usePromptStories(prompt.promptId);
  if (isError) return <Notice tone="error">{t('hub.prompt.storiesFailed')}</Notice>;
  // While it loads the row keeps the height of its quiet line, so the page moves less.
  if (data === undefined) return <div aria-hidden="true" className="min-h-6" />;
  // Without a story there is no heading either: one quiet line says it.
  if (data.stories.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('hub.prompt.noStories')}</p>;
  }
  // The short name tells the weekly row and the campaign row apart.
  const title =
    prompt.tagName === null
      ? t('hub.prompt.storiesHeading')
      : t('hub.prompt.storiesOfNamed', { name: prompt.tagName });
  const designs = designsForRow(data.stories);
  return (
    <Shelf
      title={title}
      totalCount={data.total}
      items={data.stories.map((story, place) => ({
        key: story.id,
        content: (
          <ListedStoryCard
            story={story}
            cover={designs[place] ?? resolveCoverChoice(story)}
            pillSet="none"
          />
        ),
      }))}
    />
  );
}
