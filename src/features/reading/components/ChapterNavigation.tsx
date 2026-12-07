/**
 * ChapterNavigation: the line under the chapter's end with the previous chapter, the chapter dots
 * and the next one (story S1-E4-01a; boards B02, B05 and B06 of the website new look, kit
 * `.chnav` and `.dots`; NEWLOOK-5b).
 *
 * As drawn: a hairline above and below, 16 px inside, 40 px under what comes before. On the left
 * the small quiet button "‹ Chapter 14"; in the middle the dots; on the right "Chapter 15 ›", or
 * the meta words "Latest" after the latest chapter so far (B02) and "The end" after the chapter
 * the writer marked as the last (B06). At the first chapter the left place stays empty, so no
 * control does nothing. Nothing else goes in it: no progress bar, percentage, words, minutes,
 * comments or likes (Robert, 20 Nov 2026, 12:07 UTC).
 * Each button's name starts with its words and adds the chapter's title for a screen reader
 * ("Chapter 14: The salt"), once the story page's list is in. The dots are hidden from screen
 * readers, which hear "Chapter 15 of 15" instead: 6 px dots, the chapters read in the ink colour,
 * the current one a 16 px raspberry bar (white at night, --thread) and the ones ahead in the
 * line colour. A story with more than 15 chapters shows the 15 dots around the current one.
 * A classic we only partly have says "5 of 43 in the library" in the middle instead (B22).
 * Who uses it: ChapterReading. What it calls: chapterDots() for which dots to draw,
 * chapterHeading() for each button's words and useMissingParts() for a partial classic.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { chapterHeading, type ChapterKindPlace } from '@/lib/chapter-kinds';
import { cn } from '@/lib/utils';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';
import { chapterPlaceText, isStoryEnd } from '../lib/chapterPlace';
import { useReaderUnit } from '../lib/readerUnit';
import { chapterDots, type ChapterDot } from '../lib/chapterDots';

/** The kit's small quiet button (btn-quiet btn-s: 36 px, 13 px words). */
const smallQuiet = buttonClassName({ variant: 'secondary', size: 'small' });

/** Each dot's look: where it stands against the chapter being read (kit `.dots i`). */
const dotLook: Record<ChapterDot, string> = {
  read: 'w-1.5 bg-ink',
  current: 'w-4 bg-thread',
  ahead: 'w-1.5 bg-border',
};

/** What the navigation needs. */
export interface ChapterNavigationProps {
  chapter: ReaderChapter;
  /** The story page's facts, or null while they load (for the chapters' kinds and titles). */
  story: StoryPageData | null;
}

/** One side's chapter: where it goes, its words and its title for screen readers. */
interface SideChapter {
  code: string;
  words: string;
  title: string;
}

/**
 * The previous or next chapter's words and title, from the story page's list once it is in;
 * until then the words come from what the chapter itself knows.
 *
 * @param story - the story page's facts, or null
 * @param code - the chapter's code
 * @param fallback - its kind and number when the list isn't in yet, or null to say the direction
 * @param direction - which side, for the words when nothing else is known ("Previous chapter")
 * @returns the side's chapter
 */
function useSideChapter(
  story: StoryPageData | null,
  code: string,
  fallback: ChapterKindPlace | null,
  direction: 'previous' | 'next',
): SideChapter {
  const { t } = useTranslation('reading');
  const unit = useReaderUnit();
  const row = story?.chapters.find((chapter) => chapter.code === code);
  if (row !== undefined) {
    const words = chapterHeading(t, { kind: row.kind, kindNumber: row.kindNumber }, unit);
    return { code, words, title: row.title };
  }
  if (fallback !== null) return { code, words: chapterHeading(t, fallback, unit), title: '' };
  return { code, words: t(`reader.${direction}Chapter`), title: '' };
}

/**
 * A side's button: "‹ Chapter 14" or "Chapter 15 ›", named "Chapter 14: <title>".
 *
 * @returns the link
 */
function SideLink(props: { storySlug: string; side: SideChapter; direction: 'previous' | 'next' }) {
  const { storySlug, side, direction } = props;
  const { t } = useTranslation('reading');
  // The name carries the title the button doesn't show. An aria-label, not a hidden span: a
  // hidden span is a block of its own to the browser, which would read "Chapter 14 : <title>".
  const name =
    side.title === ''
      ? undefined
      : t('reader.navigation.sideName', { words: side.words, title: side.title });
  return (
    <Link to={`/s/${storySlug}/${side.code}`} aria-label={name} className={smallQuiet}>
      {direction === 'previous' && <span aria-hidden="true">‹ </span>}
      {side.words}
      {direction === 'next' && <span aria-hidden="true"> ›</span>}
    </Link>
  );
}

/**
 * The left side: the previous chapter, or an empty place at the first chapter.
 *
 * @returns the button or the empty place
 */
function PreviousSide({ chapter, story }: ChapterNavigationProps) {
  const code = chapter.previousCode ?? '';
  const side = useSideChapter(story, code, null, 'previous');
  if (chapter.previousCode === null) return <span aria-hidden="true" />;
  return <SideLink storySlug={chapter.story.slug} side={side} direction="previous" />;
}

/**
 * The right side: the next chapter, "The end" after the last chapter (B06) or "Latest" after
 * the latest one so far (B02).
 *
 * @returns the button or the words
 */
function NextSide({ chapter, story }: ChapterNavigationProps) {
  const { t } = useTranslation('reading');
  const code = chapter.nextCode ?? '';
  const fallback = { kind: chapter.nextKind, kindNumber: chapter.nextKindNumber };
  const side = useSideChapter(story, code, fallback, 'next');
  if (chapter.nextCode !== null) {
    return <SideLink storySlug={chapter.story.slug} side={side} direction="next" />;
  }
  const words = isStoryEnd(chapter) ? t('reader.navigation.theEnd') : t('reader.navigation.latest');
  return <span className="type-meta text-ink-muted">{words}</span>;
}

/**
 * The middle: the dots, or for a classic we only partly have "5 of 43 in the library" in words
 * (board B22), since dots would count only the parts we have.
 *
 * @returns the dots or the words
 */
function NavigationMiddle({ chapter }: { chapter: ReaderChapter }) {
  const { t } = useTranslation('reading');
  const unit = useReaderUnit();
  const missing = useMissingParts(chapter.story.slug, chapter.story.isClassic);
  if (missing.length > 0) {
    return (
      <span className="type-meta text-ink-muted">
        {t('missingParts.navigationPlace', { number: chapter.number, count: chapter.total })}
      </span>
    );
  }
  return (
    <>
      <span aria-hidden="true" className="flex items-center gap-2">
        {chapterDots(chapter.number, chapter.total).map((dot) => (
          <i key={dot.number} className={cn('block h-1.5 rounded-full', dotLook[dot.kind])} />
        ))}
      </span>
      <span className="sr-only">{chapterPlaceText(t, chapter, unit)}</span>
    </>
  );
}

/**
 * Renders the navigation.
 *
 * @returns the navigation, or nothing for a story of one chapter
 */
export function ChapterNavigation({ chapter, story }: ChapterNavigationProps) {
  const { t } = useTranslation('reading');
  if (chapter.total < 2) return null;
  return (
    <nav
      aria-label={t('reader.chapterNavigation')}
      className="mx-auto mt-10 grid w-full max-w-[760px] grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] items-center gap-4 border-y border-border py-4"
    >
      <div className="justify-self-start">
        <PreviousSide chapter={chapter} story={story} />
      </div>
      <div className="flex justify-center">
        <NavigationMiddle chapter={chapter} />
      </div>
      <div className="justify-self-end">
        <NextSide chapter={chapter} story={story} />
      </div>
    </nav>
  );
}
