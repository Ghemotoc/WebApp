/**
 * The addresses of the first readers screens (story S1-E3-24), in one place because the publish
 * window, the Inbox and the notifications all lead to them.
 */

/** The writer's page for one draft chapter. */
export function firstReadersAddress(storySlug: string, chapterCode: string): string {
  return `/write/s/${storySlug}/c/${chapterCode}/first-readers`;
}

/** The chapter someone shared with the reader, before it is published. */
export function firstReadingAddress(itemId: string): string {
  return `/inbox/first-readers/${itemId}`;
}

/** The request to read a chapter, open in the reader's Inbox. */
export function firstReaderRequestAddress(notificationId: string): string {
  return `/inbox?show=requests&note=${notificationId}`;
}

/** One reader's answers, open in the writer's Inbox. */
export function firstReaderAnswersAddress(answersId: string): string {
  return `/inbox?answers=${answersId}`;
}
