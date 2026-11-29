/**
 * ChapterEndAboutWhenNear: About this story at the end of a chapter, fetched when the reader
 * nears the end (bundle WIDE-4, board B18-ReaderWide).
 *
 * Why: the block brings the writer's picture, Follow and its own texts with it, and the chapter
 * reader keeps to its script budget (e2e/reader-performance.spec.ts, S1-E4-01b). So, like the
 * Share button and the More by rows, its file is fetched only when the end of the chapter comes
 * within about a screen. Until then an empty marker holds the place.
 * Who uses it: ChapterReading (TheRestUnderThePaper). What it calls: useIsNear, then
 * ChapterEndAbout.
 */
import { lazy, Suspense, useRef } from 'react';

import { useIsNear } from '@/lib/use-is-near';

import type { StoryPageData } from '../api/storyPage';

/** The block and what it needs, in its own file. */
const ChapterEndAbout = lazy(async () => {
  const module = await import('./ChapterEndAbout');
  return { default: module.ChapterEndAbout };
});

/** How near the end must be before the block is fetched. */
const fetchMargin = '800px';

/**
 * Renders the marker, then the block once the reader is near and its file has arrived.
 *
 * @param props.story - the story page's facts, or null while they load (nothing is drawn then)
 * @param props.chapterTotal - how many chapters readers can open
 * @returns the block, or the empty marker
 */
export function ChapterEndAboutWhenNear(props: {
  story: StoryPageData | null;
  chapterTotal: number;
}) {
  const { story, chapterTotal } = props;
  const marker = useRef<HTMLDivElement>(null);
  const isNear = useIsNear(marker, fetchMargin);
  return (
    <div ref={marker} className="mx-auto w-full max-w-[760px]">
      {isNear && story !== null && (
        <Suspense fallback={null}>
          <ChapterEndAbout story={story} chapterTotal={chapterTotal} />
        </Suspense>
      )}
    </div>
  );
}
