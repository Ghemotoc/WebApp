/**
 * ChapterEnd: what follows a chapter's text on the paper (story S1-E4-01a; the simplified design,
 * bundle CALM-5; design handover Step 3, "Reader on wide screens", point 4; board New-Reader).
 *
 * One row under a hairline, in every reader layout (WIDE-6; board B18, "How it acts" point 7;
 * Robert, 27 Nov 2026, 18:06 UTC): the quiet Like (S1-E6-03) and "Comment on the chapter", which
 * takes the reader to the comment field under the chapter (it moves focus there), on the left,
 * and the one main button, "Next: chapter 15", on the right; on a narrow screen Next wraps to its
 * own line below. There is no "End of chapter 14 of 15" line any more. Under the row, Share
 * (S1-E4-05, fetched when the row nears the screen) and "Report chapter" (the shared
 * ReportButton, S1-E10-01, reportable type "chapter" with the chapter's row ID) as text buttons.
 * After the latest chapter: "That's the latest chapter so far." takes Next's place, with a way
 * back to the story beside Comment (and "Next chapter Thursday" while one is scheduled, CALM-6). After the chapter the writer
 * marked as the last (board B06-ReaderLast; BOOKS B06, user story 2.6): "That's the end of the
 * story." over "Completed · 15 chapters" on the left, and the main button becomes "More by
 * inkwolf", the writer's stories. What next and the More by rows follow under the paper
 * (StoryEnd, in ChapterReading).
 * Who uses it: ReadingPaper. What it calls: LikeButton, ShareButtonWhenNear, ReportButton and
 * ChapterClassPointsWhenNear.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ChapterClassPointsWhenNear } from '@/features/class-points/components/ChapterClassPointsWhenNear';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { ShareButtonWhenNear } from '@/features/sharing/components/ShareButtonWhenNear';
import { chapterPhrase } from '@/lib/chapter-kinds';

import type { ReaderChapter } from '../api/chapter';
import { isStoryEnd, nextChapterText } from '../lib/chapterPlace';
import { toSharedChapter } from '../lib/toSharedChapter';

import { LikeButton } from './LikeButton';
import { CommentIcon, ForwardArrowIcon } from './ReaderIcons';

/** The quiet 44 px button's classes ("Comment on the chapter", "Back to the story"). */
const quietButton =
  'inline-flex h-11 items-center gap-2 rounded-full button-glass px-4 type-body font-semibold text-ink-heading no-underline';

/**
 * Takes the reader to the chapter's comment field and gives it focus (handover Step 3, point 4),
 * or to the comments' heading while the field isn't on the page (comments off, still loading).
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

/** The main button's classes ("Next: chapter 15", "More by inkwolf"). */
const mainButton =
  'inline-flex h-11 items-center gap-2 rounded-full button-main px-4 type-body font-semibold no-underline';

/**
 * The right of the row: Next, or after the latest chapter why there is none yet. The end of a
 * story has its own row above (StoryEndRow), so nothing here.
 *
 * @returns Next, the latest-chapter lines, or nothing
 */
function WayOn({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  if (isStoryEnd(chapter)) return null;
  if (chapter.nextCode === null) return <NoNextYet chapter={chapter} />;
  return (
    <Link to={`/s/${chapter.story.slug}/${chapter.nextCode}`} className={mainButton}>
      {chapterPhrase(
        t,
        { kind: chapter.nextKind, kindNumber: chapter.nextKindNumber },
        { numbered: 'reader.readNext', named: 'reader.readNextNamed' },
      )}
      <ForwardArrowIcon />
    </Link>
  );
}

/**
 * The left of the row: Like and "Comment on the chapter", and after the latest chapter so far a
 * way back to the story (the end of a story has "More by" instead).
 *
 * @returns the quiet buttons
 */
function ChapterActions({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  return (
    <div className="flex flex-wrap items-center gap-2">
      <LikeButton address={{ storySlug: chapter.story.slug, chapterCode: chapter.code }} />
      <button type="button" onClick={goToCommentField} className={quietButton}>
        <CommentIcon />
        {t('reader.commentOnChapter')}
      </button>
      {chapter.nextCode === null && !isStoryEnd(chapter) && (
        <Link to={`/s/${chapter.story.slug}`} className={quietButton}>
          {t('reader.backToStory')}
        </Link>
      )}
    </div>
  );
}

/**
 * The top row at the end of a story (board B06-ReaderLast; user story 2.6): "That's the end of
 * the story." over "Completed · 15 chapters", and "More by inkwolf" as the main button, which
 * opens the writer's stories.
 */
function StoryEndRow({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  const writer = chapter.story.writer;
  return (
    <div className="mt-8 flex flex-wrap items-center justify-between gap-x-4 gap-y-3 border-t border-hairline pt-6">
      <div>
        <p className="m-0 type-label font-semibold text-ink-heading">{t('reader.endOfStory')}</p>
        <p className="m-0 type-meta text-ink-muted">
          {t('reader.completedChapters', { count: chapter.number })}
        </p>
      </div>
      <Link to={`/u/${writer.handle}/stories`} className={mainButton}>
        {t('reader.moreBy', { name: writer.displayName })}
      </Link>
    </div>
  );
}

/**
 * After the latest chapter so far (CALM-6): "That's the latest chapter so far.", with "Next
 * chapter Thursday" while one is scheduled. The end of a story has StoryEndRow instead.
 */
function NoNextYet({ chapter }: { chapter: ReaderChapter }) {
  const { t, i18n } = useTranslation('reading');
  const nextLine = nextChapterText(t, chapter.nextChapter, i18n.language, new Date());
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body text-ink-muted">{t('reader.latestChapter')}</p>
      {nextLine !== null && <p className="m-0 type-body text-ink-muted">{nextLine}</p>}
    </div>
  );
}

/**
 * Renders the end of the chapter.
 *
 * @returns the row of Like, Comment and Next, then Share and Report, and class points
 */
export function ChapterEnd({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  const isEnd = isStoryEnd(chapter);
  return (
    <>
      {/* BOOKS B06: the end of the story keeps its own row first. */}
      {isEnd && <StoryEndRow chapter={chapter} />}
      <div
        className={
          isEnd
            ? 'mt-4 flex flex-wrap items-center justify-between gap-x-4 gap-y-3'
            : 'mt-8 flex flex-wrap items-center justify-between gap-x-4 gap-y-3 border-t border-hairline pt-6'
        }
      >
        <ChapterActions chapter={chapter} />
        <WayOn chapter={chapter} />
      </div>
      <div className="mt-2 flex flex-wrap items-center gap-x-2 gap-y-1">
        <ShareButtonWhenNear chapter={toSharedChapter(chapter)} />
        <ReportButton
          itemType="chapter"
          itemReference={chapter.id}
          itemLabel={chapterPhrase(
            t,
            chapter,
            { numbered: 'reader.reportLabel', named: 'reader.reportLabelNamed' },
            { story: chapter.story.title },
          )}
        />
      </div>
      {/* CLASS-POINTS: class points, only on a chapter shared with a class that has them on. */}
      <div className="mt-8">
        <ChapterClassPointsWhenNear chapterId={chapter.id} />
      </div>
    </>
  );
}
