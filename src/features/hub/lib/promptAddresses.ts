/**
 * The addresses of writing prompts (S1-E11-107): a weekly prompt's place on the page with the
 * earlier prompts, and where "Write from this prompt" goes.
 *
 * Who calls it: PromptStories, PromptWriteLink and the library of prompts (src/features/prompts).
 * The story page's tag (StoryTagChips) writes the first address itself, so the reader doesn't load
 * the hub's code. It calls nothing.
 */
import { earlierPromptsPath } from '@/lib/promptLibrary';

/**
 * A prompt's own place on the page.
 *
 * @param promptId - the prompt
 * @returns for example "/prompts/earlier#3f2b8c1e-…"; the page scrolls to it
 *   once the prompts are there
 */
export function promptPlacePath(promptId: string): string {
  return `${earlierPromptsPath}#${promptId}`;
}

/**
 * Where "Write from this prompt" goes.
 *
 * @param promptId - the prompt
 * @param isMember - true for somebody who is logged in
 * @param genre - the genre the new story starts with (S1-E11-138), or null for none
 * @returns the new-story screen with the prompt in sight; for a visitor the sign-up page, which
 *   leads there afterwards, and so does "Log in" on it
 */
export function promptWritePath(
  promptId: string,
  isMember: boolean,
  genre: string | null = null,
): string {
  const genrePart = genre === null ? '' : `&genre=${genre}`;
  const newStoryPath = `/write/new?prompt=${promptId}${genrePart}`;
  return isMember ? newStoryPath : `/sign-up?next=${encodeURIComponent(newStoryPath)}`;
}
