/**
 * The addresses of the first readers screens (story S1-E3-24), in one place because the publish
 * window, the Inbox and the notifications all lead to them.
 */

/** The writer's page for one draft chapter. */
export function firstReadersAddress(storySlug: string, chapterCode: string): string {
  return `/write/s/${storySlug}/c/${chapterCode}/first-readers`;
}

/** One reader's answers, open in the writer's Inbox. */
export function firstReaderAnswersAddress(answersId: string): string {
  return `/inbox?answers=${answersId}`;
}
