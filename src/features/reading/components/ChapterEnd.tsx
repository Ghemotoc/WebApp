/**
 * ChapterEnd: what follows a chapter's text (story S1-E4-01a; boards B02, B05 and B06 of the
 * website new look, kit `.endline`, `.endrow` and `.endmeta`; NEWLOOK-5b).
 *
 * As drawn, under the last paragraph with no rule:
 *   1. the end line (ChapterEndLine): "Next: chapter 15, The lamp room · New today · 2,480 words ·
 *      12 min"
 *      when the next chapter is out (B05), "That's the end of the story · Completed · 9
 *      chapters" after the chapter the writer marked as the last (B06), nothing after the latest
 *      chapter so far (B02);
 *   2. the row: the quiet "Like · 639" (S1-E6-03) and the quiet "Chapter comments · 86", which
 *      takes the reader to the comment field under the chapter (it moves focus there), then at
 *      the far end the one main button: "Next: chapter 15";
 *      "Next chapter Friday" while the next one is scheduled (CALM-6), which opens the story page
 *      where Follow is; at the end of a story "Start book 2" when its series goes on, else "More by
 *      inkwolf" (StoryEndWayOn, S1-E21-06); or, after the latest chapter with
 *      nothing scheduled, the words "Latest chapter";
 *   3. the meta line (ChapterEndMeta): "212 notes and 86 comments on this chapter · 1,240
 *      readers reached the end", with the tiny quiet Share at its end (S1-E4-05, fetched when the
 *      line nears the screen; the boards draw no Share in the reader, so it stays out of the row,
 *      docs/board-fixes.md).
 * Report sits in the reader's bar (board B02), so the end has none. Class points follow, only on
 * a chapter shared with a class that has them on (CLASS-POINTS).
 * Who uses it: ReadingPaper. What it calls: ChapterEndLine, LikeButton, StoryEndWayOn,
 * ShareButtonWhenNear, ChapterEndMeta and ChapterClassPointsWhenNear.
 */
import { lazy, Suspense, useContext, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { ChapterClassPointsWhenNear } from '@/features/class-points/components/ChapterClassPointsWhenNear';
import { ShareButtonWhenNear } from '@/features/sharing/components/ShareButtonWhenNear';
import { chapterPhrase, unitContext } from '@/lib/chapter-kinds';
import { useIsNear } from '@/lib/use-is-near';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { isStoryEnd, nextChapterText } from '../lib/chapterPlace';
import { ParagraphCommentsContext } from '../lib/paragraphCommentsContext';
import { toSharedChapter } from '../lib/toSharedChapter';
import { useReaderUnit } from '../lib/readerUnit';

import { ChapterEndLine } from './ChapterEndLine';
import { ChapterEndMeta } from './ChapterEndMeta';
import { LikeButton } from './LikeButton';

/** The button after the last chapter and what it asks about the series, in its own file. */
const StoryEndWayOn = lazy(async () => {
  const module = await import('./StoryEndWayOn');
  return { default: module.StoryEndWayOn };
});

/** How near the end must be before that file is fetched: about a screen. */
const fetchMargin = '800px';

/** The quiet and main buttons of the row (the new look's 44 px buttons). */
const quietButton = buttonClassName({ variant: 'secondary' });
const mainButton = buttonClassName({ variant: 'primary' });

/**
 * Takes the reader to the chapter's comment field and gives it focus, or to the comments'
 * heading while the field isn't on the page (comments off, still loading).
 */
function goToCommentField() {
  const section = document.querySelector('[aria-labelledby="comments-heading"]');
  const field = section?.querySelector('textarea') ?? null;
  if (field !== null) {
    field.focus();
    return;
  }
  document.getElementById('comments-heading')?.scrollIntoView({ block: 'start' });
}

/**
 * "Chapter comments · 86": the chapter's own comments, once the counts are in. With the
 * writer's comments off there is no button.
 *
 * @returns the button, or nothing
 */
function ChapterCommentsButton() {
  const { t, i18n } = useTranslation('reading');
  const comments = useContext(ParagraphCommentsContext);
  if (comments !== null && !comments.counts.commentsEnabled) return null;
  const count = comments?.counts.chapterComments ?? null;
  return (
    <button type="button" onClick={goToCommentField} className={quietButton}>
      {/* One span, so the button's gap doesn't open up "Chapter comments  · 86" (as LikeWords). */}
      <span>
        {t('reader.chapterComments')}
        {count !== null && (
          <span className="font-normal">
            {' · '}
            {new Intl.NumberFormat(i18n.language).format(count)}
          </span>
        )}
      </span>
    </button>
  );
}

/**
 * The button after the last chapter, fetched when the end nears the screen, so the series costs
 * the reader's first download nothing. Until then an unseen button keeps the place.
 *
 * @returns the button, or the unseen one
 */
function StoryEndWayOnWhenNear({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  const marker = useRef<HTMLSpanElement>(null);
  const isNear = useIsNear(marker, fetchMargin);
  const placeholder = (
    <span ref={marker} aria-hidden="true" className={`${mainButton} invisible`}>
      {t('reader.moreBy', { name: chapter.story.writer.displayName })}
    </span>
  );
  if (!isNear) return placeholder;
  return (
    <Suspense fallback={placeholder}>
      <StoryEndWayOn chapter={chapter} placeholder={placeholder} />
    </Suspense>
  );
}

/**
 * The far end of the row: Next, the scheduled next chapter, the next book or More by, or the latest-chapter words.
 *
 * @returns the main button, or the words when there is nowhere to go yet
 */
function WayOn({ chapter }: { chapter: ReaderChapter }) {
  const { t, i18n } = useTranslation('reading');
  const unit = useReaderUnit();
  // B06: the end of the story leads to the next book of its series, or to the writer's others.
  if (isStoryEnd(chapter)) return <StoryEndWayOnWhenNear chapter={chapter} />;
  if (chapter.nextCode !== null) {
    return (
      <Link to={`/s/${chapter.story.slug}/${chapter.nextCode}`} className={mainButton}>
        {chapterPhrase(
          t,
          { kind: chapter.nextKind, kindNumber: chapter.nextKindNumber },
          { numbered: 'reader.readNext', named: 'reader.readNextNamed' },
          unitContext(unit),
        )}
      </Link>
    );
  }
  // B02: the latest chapter so far, with the next one's day while one is scheduled (CALM-6).
  const nextLine = nextChapterText(t, chapter.nextChapter, i18n.language, new Date());
  if (nextLine === null) {
    return <p className="m-0 type-body text-ink-muted">{t('reader.latestChapter')}</p>;
  }
  return (
    <Link to={`/s/${chapter.story.slug}`} className={mainButton}>
      {nextLine}
    </Link>
  );
}

/**
 * Renders the end of the chapter.
 *
 * @param props.chapter - the open chapter
 * @param props.story - the story page's facts, or null while they load (for the end line)
 * @returns the end line, the row, the meta line and class points
 */
export function ChapterEnd(props: { chapter: ReaderChapter; story: StoryPageData | null }) {
  const { chapter, story } = props;
  return (
    <>
      <ChapterEndLine chapter={chapter} story={story} />
      {/* data-chapter-end: the join prompt for visitors waits until this row is in sight
        (board A19: never mid-chapter; features/join-prompt/hooks/useJoinPromptTiming.ts). */}
      <div data-chapter-end className="mt-3 flex flex-wrap items-center gap-3">
        <LikeButton address={{ storySlug: chapter.story.slug, chapterCode: chapter.code }} />
        <ChapterCommentsButton />
        <span className="hidden flex-1 min-[600px]:block" aria-hidden="true" />
        <WayOn chapter={chapter} />
      </div>
      <div className="mt-3 flex flex-wrap items-center gap-x-3 gap-y-2">
        <ChapterEndMeta />
        <ShareButtonWhenNear chapter={toSharedChapter(chapter)} />
      </div>
      {/* CLASS-POINTS: class points, only on a chapter shared with a class that has them on. */}
      <div className="mt-8 empty:hidden">
        <ChapterClassPointsWhenNear chapterId={chapter.id} />
      </div>
    </>
  );
}
