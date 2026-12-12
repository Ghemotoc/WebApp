/**
 * The parts of the reader under the paper that a reader reaches only after the text (NEWLOOK-5b,
 * boards B02, B05, B06 and B03): About this story, the "More by" and "Stories like this" rows
 * after the latest chapter, and the chapter comments.
 *
 * Who calls it: ChapterReading, lazily, once the chapter's text has painted, so this code is
 * fetched after the text and stays out of the reader's first download (the reader budget,
 * scripts/check-bundle-size.ts).
 * It also passes on ChapterNavigation, so the navigation and these parts come in one file and
 * the first download names one lazy file, not two (the first-load budget).
 * What it calls: ChapterEndAboutWhenNear (get_story_page facts), StorySuggestionsWhenNear
 * (S1-E15-06, fetched when near) and ChapterComments (S1-E6-01).
 */
import { StorySuggestionsWhenNear } from '@/features/suggestions/components/StorySuggestionsWhenNear';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';

import { ChapterComments } from './ChapterComments';

export { ChapterNavigation } from './ChapterNavigation';
import { ChapterEndAboutWhenNear } from './ChapterEndAboutWhenNear';

/**
 * About this story (WIDE-4, boards B02, B05 and B18: after the navigation, fetched when near),
 * then after the latest chapter the "More by" and "Stories like this" rows (board B06, 56 px
 * below; S1-E15-06, fetched when near), then the comments.
 *
 * @param props.chapter - the open chapter
 * @param props.story - the story page's facts, or null while they load
 * @returns About this story, the rows after the latest chapter, and the comments
 */
export function TheRestUnderThePaper(props: {
  chapter: ReaderChapter;
  story: StoryPageData | null;
}) {
  const { chapter, story } = props;
  return (
    <>
      <ChapterEndAboutWhenNear story={story} chapterTotal={chapter.total} />
      {chapter.nextCode === null && (
        <div className="mx-auto mt-14 w-full max-w-[760px]">
          <StorySuggestionsWhenNear storySlug={chapter.story.slug} />
        </div>
      )}
      <div className="mx-auto w-full max-w-[760px]">
        <ChapterComments address={{ storySlug: chapter.story.slug, chapterCode: chapter.code }} />
      </div>
    </>
  );
}
