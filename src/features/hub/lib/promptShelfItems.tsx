/**
 * promptShelfItems: the cards of a prompt's stories, ready for a Shelf (S1-E11-105, S1-E11-107).
 *
 * Who calls it: PromptStories (the Writers' hub) and PromptSection (/prompts), so a story looks the
 * same in both. What it calls: the cards of every story list and the shared cover rules, which keep
 * neighbors in a row from wearing the same design.
 */
import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import type { ShelfItem } from '@/components/ui/Shelf';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { ListedStoryCard } from '@/features/discovery/components/ListedStoryCard';

/**
 * Turns stories into a shelf's items.
 *
 * @param stories - the stories, in the order they show
 * @returns one item for each story
 */
export function promptShelfItems(stories: ListedStory[]): ShelfItem[] {
  const designs = designsForRow(stories);
  return stories.map((story, place) => ({
    key: story.id,
    content: (
      <ListedStoryCard
        story={story}
        cover={designs[place] ?? resolveCoverChoice(story)}
        pillSet="none"
      />
    ),
  }));
}
