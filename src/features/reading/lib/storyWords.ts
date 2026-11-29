/**
 * storyWords: how many words a story's published chapters hold so far (bundle CALM-5; moved here
 * from AboutThisStory in WIDE-4, so the chapter end's About this story counts the same way).
 * Who calls it: AboutThisStory (the side column) and ChapterEndAbout (the end of a chapter).
 * What it calls: nothing; the chapters come from get_story_page() through useStoryPage.
 */
import type { StoryPageData } from '../api/storyPage';

/**
 * The words in the published chapters, or null when none says how long it is.
 *
 * @param story - the story page, or null
 * @returns the total, or null
 */
export function wordsSoFar(story: StoryPageData | null): number | null {
  if (story === null) return null;
  let total = 0;
  for (const chapter of story.chapters) {
    if (chapter.status === 'published' && chapter.wordCount !== null) total += chapter.wordCount;
  }
  return total > 0 ? total : null;
}
