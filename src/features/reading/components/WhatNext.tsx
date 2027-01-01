/**
 * WhatNext: the lilac "What next" box at the end of a story (board B06-ReaderLast, the kit's
 * `.thefin`; BOOKS B06, user story 2.6; NEWLOOK-5b).
 *
 * Under the chapter's end line and its meta line, on the chapter the writer marked as the last
 * (CALM-6), a box in the hero lilac says what happens now: "Five Winters in Turda moves to
 * Finished in the Library, and followers get one last notification." The series' next book is the
 * main button above it (StoryEndWayOn, S1-E21-06). Follow for the writer sits in About this story
 * just below, as on the board, so a reader still has the honest way to hear about the next story
 * (story 2.6). The box has the hero's edge, because its fill alone doesn't show on the night page
 * (Sasha, DESIGN, 1 Jan 2027).
 * Its own file, loaded only after the last chapter, so it stays out of the reader's first
 * download (e2e/reader-performance.spec.ts, S1-E4-01b).
 * Who uses it: ChapterReading (UnderThePaper), before the advert and the chapter navigation.
 * What it calls: nothing but the locale text.
 */
import { useTranslation } from 'react-i18next';

import type { ReaderChapter } from '../api/chapter';

/**
 * Renders the box.
 *
 * @param props.chapter - the last chapter of the story, just read
 * @returns the "What next" box
 */
export function WhatNext({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  return (
    <section
      aria-labelledby="what-next-heading"
      className="mx-auto mt-6 grid w-full max-w-[760px] gap-3 rounded-card border border-hero-line bg-hero p-6"
    >
      {/* The board's kicker; a heading so the box shows in the page's outline. */}
      <h2 id="what-next-heading" className="m-0 eyebrow">
        {t('reader.whatNext')}
      </h2>
      <p className="m-0 max-w-none type-body text-ink">
        {t('reader.storyComplete', { story: chapter.story.title })}
      </p>
    </section>
  );
}
