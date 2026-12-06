/**
 * sharedStoryOf: what sharing a whole story needs (IDEAS-1c), taken from the story page's data.
 * No user ID, only what the link preview shows.
 * Who calls it: StoryAtGlance (Share) and StoryHeroActions (Share where the story is hidden in the
 * reader's country). What it calls: nothing.
 */
import type { SharedStory } from '@/features/sharing/lib/sharedStory';

import type { StoryPageData } from '../api/storyPage';

/**
 * The shared story.
 *
 * @param story - the story page's data
 * @returns the title, writer, blurb, rating and cover colour
 */
export function sharedStoryOf(story: StoryPageData): SharedStory {
  return {
    slug: story.slug,
    title: story.title,
    writerName: story.writer.displayName,
    blurb: story.blurb,
    rating: story.labels.rating,
    coverBackground: story.drawnCover?.background ?? null,
  };
}
