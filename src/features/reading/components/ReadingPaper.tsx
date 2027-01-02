/**
 * ReadingPaper: the paper a chapter sits on, and the text on it (story S1-E4-01a; boards B02,
 * B04 and B18 of the website new look, NEWLOOK-5b).
 *
 * The paper takes the theme's colours (useReadingLook), the reader's text variables and the text
 * column's width plus the paragraphs' room for their note counts (--reading-marker-room), so the
 * line length stays the reader's choice. Since V82 (Robert, 12 Dec 2026) the paper's colour fills
 * the whole reading area under the bars (ChapterReading's row, index.css .tmc-reading-area) and
 * this column is no box: no padding, corner, border or shadow (.tmc-reading-page). In it the
 * chapter's <article>:
 * ChapterReaderHeader, the text (ChapterTextBlock) and, once there is text, ChapterEnd.
 * ChapterTextBlock draws the text as real HTML (ProtectedChapterText: right-click and copy off,
 * S1-E4-06a), with a paragraph comment marker beside each paragraph (S1-E6-06), the reading
 * ruler for a reader who turned it on (IDEAS-1 part a) and, above the text, the shared passage's
 * notice or the saved place (AboveText).
 * Who uses it: ChapterReading. What it calls: ChapterReaderHeader, ProtectedChapterText,
 * ParagraphCommentMarker, EarlierVersionComments, SavedPlaceOffer, SharedPassageNotice, ChapterEnd.
 */
import { lazy, Suspense, useRef, useState, type ReactNode, type RefObject } from 'react';

import type { SpotRange } from '@/lib/chapter-blocks';
import { cn } from '@/lib/utils';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import type { useReadingLook } from '../hooks/useReadingLook';

import { ChapterEnd } from './ChapterEnd';
import { ChapterReaderHeader } from './ChapterReaderHeader';
import { EarlierVersionComments } from './EarlierVersionComments';
import { ParagraphCommentMarker } from './ParagraphCommentMarker';
import { ProtectedChapterText } from './ProtectedChapterText';
import { SavedPlaceOffer } from './SavedPlaceOffer';

/** "Share picture" under each visible picture, fetched when the first one is drawn (S1-E4-11). */
const PictureShareButton = lazy(async () => {
  const module = await import('@/features/sharing/components/PictureShareButton');
  return { default: module.PictureShareButton };
});

/** The shared passage's notice, fetched only when the address names a passage (S1-E4-11), which
 * keeps it out of a plain chapter's first load (the 1,320 KB budget, S1-E4-01b). */
const SharedPassageNotice = lazy(async () => {
  const module = await import('./SharedPassageNotice');
  return { default: module.SharedPassageNotice };
});

// A Recipe or How-to chapter draws from its fields (COOK-2b, board K01; COOK-3b, board K02):
// lazy chunks with their own texts, so the reader's first download stays the same for every
// other chapter.
const RecipeChapter = lazy(() => import('../recipe/RecipeChapter'));
const HowToChapter = lazy(() => import('../recipe/HowToChapter'));

/** The reading ruler, loaded only for a reader who turned it on (IDEAS-1 part a). */
const ReadingRuler = lazy(async () => {
  const module = await import('./ReadingRuler');
  return { default: module.ReadingRuler };
});

/** The look useReadingLook works out. */
type ReadingLook = ReturnType<typeof useReadingLook>;

/** What sits above the text needs. */
interface AboveTextProps {
  chapter: ReaderChapter;
  spot: SpotRange | null;
  savedPercent: number | null;
  placePercent: number | null;
  textRef: RefObject<HTMLDivElement | null>;
}

/**
 * What sits above the text: the shared passage's notice when the address has a spot (S1-E4-11),
 * otherwise the saved place from last time (S1-E4-03), or nothing.
 *
 * @returns the notice, the offer or nothing
 */
export function AboveText(props: AboveTextProps) {
  // The chapter the address said "#resume" for, remembered once: the address loses the hash as
  // soon as the reader jumps back, and a later redraw must not then show the offer as well.
  const [resumedChapter] = useState(() =>
    window.location.hash === '#resume' ? props.chapter.code : null,
  );
  if (props.spot !== null) {
    return (
      <Suspense fallback={null}>
        <SharedPassageNotice chapterPath={`/s/${props.chapter.story.slug}/${props.chapter.code}`} />
      </Suspense>
    );
  }
  // "You are here" on the story page (IDEAS-1 part a): straight back to the place.
  if (resumedChapter === props.chapter.code && props.placePercent !== null) {
    return <SavedPlaceOffer percent={props.placePercent} textRef={props.textRef} goesAtOnce />;
  }
  if (props.savedPercent === null) return null;
  return <SavedPlaceOffer percent={props.savedPercent} textRef={props.textRef} />;
}

/** What the paper needs. */
interface ReadingPaperProps {
  look: ReadingLook;
  chapter: ReaderChapter;
  /** The story page's facts, or null while they load (ChapterEnd's line names the next chapter). */
  story: StoryPageData | null;
  /** What sits above the chapter's header: the saved place or a shared passage's notice (AboveText; board B18 draws the offer first). */
  aboveHeader?: ReactNode;
  children: ReactNode;
}

/**
 * Renders the paper with the chapter's header, the text (children) and the chapter's end.
 *
 * @returns the paper
 */
export function ReadingPaper({ look, chapter, story, aboveHeader, children }: ReadingPaperProps) {
  const paperStyle = {
    ...look.textVariables,
    maxWidth: `calc(${look.columnWidth}px + var(--reading-marker-room))`,
  };
  return (
    <div
      data-testid="chapter-page"
      className={cn('mx-auto w-full', look.page.className)}
      data-theme={look.page.dataTheme}
      data-reading-font={look.font}
      style={paperStyle}
    >
      <article
        aria-labelledby="chapter-title"
        className="mx-auto w-full"
        style={{ maxWidth: `calc(${look.columnWidth}px + var(--reading-marker-room))` }}
      >
        {aboveHeader}
        <ChapterReaderHeader chapter={chapter} />
        {children}
        {chapter.body !== null && <ChapterEnd chapter={chapter} story={story} />}
      </article>
    </div>
  );
}

/** What the text needs. */
interface ChapterTextBlockProps {
  chapter: ReaderChapter;
  body: string;
  textRef: RefObject<HTMLDivElement | null>;
  look: ReadingLook;
  spot: SpotRange | null;
}

/**
 * How many blocks of the chapter the reader's first draw holds: more than a tall phone or a
 * laptop shows above the fold, so the rest arrives below the edge (the reader speed check,
 * 25 Nov 2026).
 */
const FIRST_DRAW_BLOCKS = 12;

/**
 * A Recipe or How-to chapter with fields draws from them (COOK-2b, COOK-3b); every other
 * chapter, and one whose fields are missing (a teaser, a gate), draws its text. While the view's
 * chunk loads, the text shows, so the page is never empty.
 *
 * @param props.chapter - the chapter
 * @param props.children - the chapter's text (ProtectedChapterText)
 * @returns the recipe, the guide or the text
 */
function RecipeOrText({ chapter, children }: { chapter: ReaderChapter; children: ReactNode }) {
  const layout = chapter.layout;
  if ((layout !== 'recipe' && layout !== 'how_to') || chapter.layoutFields == null) {
    return <>{children}</>;
  }
  const shared = {
    chapterId: chapter.id,
    layoutFields: chapter.layoutFields,
    pictures: chapter.pictures,
    writerName: chapter.story.writer.displayName,
    fallback: children,
  };
  return (
    <Suspense fallback={children}>
      {layout === 'recipe' ? (
        <RecipeChapter
          {...shared}
          chapterTitle={chapter.title}
          book={{
            title: chapter.story.title,
            writerHandle: chapter.story.writer.handle,
            chapterNumber: chapter.number,
          }}
        />
      ) : (
        <HowToChapter {...shared} />
      )}
    </Suspense>
  );
}

/**
 * The chapter's text in the reader's look. The comment marker is always passed in, so the
 * paragraphs keep the same elements when the counts arrive (a shared passage keeps its focus);
 * it draws nothing until then, or at all with comments off.
 *
 * @returns the text block
 */
export function ChapterTextBlock(props: ChapterTextBlockProps) {
  const { chapter, body, textRef, look, spot } = props;
  // The page box, which the reading ruler sits inside (IDEAS-1 part a).
  const pageRef = useRef<HTMLDivElement>(null);
  return (
    <div ref={textRef}>
      <div ref={pageRef} className={cn(look.hasRuler && 'tmc-has-ruler')}>
        {look.hasRuler && (
          <Suspense fallback={null}>
            <ReadingRuler boxRef={pageRef} />
          </Suspense>
        )}
        <RecipeOrText chapter={chapter}>
          <ProtectedChapterText
            markdown={body}
            // CLASSIC-COPY (Robert, 28 Nov 2026): a public-domain classic copies freely.
            allowCopy={chapter.story.isClassic}
            language={chapter.story.languageCode}
            isPoem={chapter.isPoem}
            isCentredPoem={chapter.isCentredPoem}
            hasLineNumbers={chapter.hasLineNumbers}
            isPlay={chapter.layout === 'play'}
            isScript={chapter.layout === 'script'}
            className="tmc-chapter-text--reader"
            pictures={chapter.pictures}
            embeds={chapter.embeds}
            writerName={chapter.story.writer.displayName}
            canReportMedia
            spot={spot}
            pictureShare={PictureShareButton}
            paragraphAddon={ParagraphCommentMarker}
            // The first screenful first, the rest a frame later (the reader speed check, 25 Nov
            // 2026); a shared spot draws whole at once, as the spot may sit further down.
            firstDrawBlocks={spot === null ? FIRST_DRAW_BLOCKS : undefined}
          />
        </RecipeOrText>
        <EarlierVersionComments />
      </div>
    </div>
  );
}
