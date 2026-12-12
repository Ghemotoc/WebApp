/**
 * ChapterEndLine: the line over the chapter's end row (boards B05 and B06 of the website new
 * look, kit `.endline`; NEWLOOK-5b).
 *
 * A heading in Literata 600 20/26 (`type-subheading`) with a meta line beside it on the same
 * baseline, 32 px under the text:
 *   - B05, with a next chapter out: "Next: chapter 15, The lamp room" and "New today · 2,480
 *     words · 12 min" ("New today" in bold; an older chapter shows its short date; the words
 *     since V85, Robert, 12 Dec 2026);
 *   - B06, after the chapter the writer marked as the last: "That's the end of the story" and
 *     "Completed · 9 chapters · 18.6k words" (the words once the story page's facts are in).
 * After the latest chapter so far (B02) there is no line. Until the story page's chapter list
 * has loaded, a next chapter's line waits, so the title never shows half.
 * Who uses it: ChapterEnd. What it calls: chapterEndLine.ts and chapterPhrase.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { chapterPhrase, unitContext } from '@/lib/chapter-kinds';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { isStoryEnd } from '../lib/chapterPlace';
import { nextChapterFacts } from '../lib/chapterEndLine';
import { wordsSoFar } from '../lib/storyWords';
import { useReaderUnit } from '../lib/readerUnit';

/** The heading and the meta words beside it. */
function LineBox({ heading, children }: { heading: string; children: ReactNode }) {
  return (
    <div className="mt-8 mb-2 flex flex-wrap items-baseline gap-x-3 gap-y-1">
      <p className="m-0 font-story type-subheading font-semibold text-ink-heading">{heading}</p>
      <p className="m-0 type-meta text-ink-muted">{children}</p>
    </div>
  );
}

/**
 * B06: the end of the story, with "Completed · 9 chapters · 18.6k words".
 *
 * @returns the line
 */
function StoryEndLine({ chapter, story }: { chapter: ReaderChapter; story: StoryPageData | null }) {
  const { t, i18n } = useTranslation('reading');
  // B06's "18.6k words": shortened the reader's way, once the story page's facts are in.
  const words = wordsSoFar(story);
  const shortNumber = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  return (
    <LineBox heading={t('reader.endLine.storyEnd')}>
      <b className="font-semibold text-ink">{t('reader.endLine.completed')}</b>
      {' · '}
      {t('reader.endLine.chapters', { count: chapter.total })}
      {words !== null && (
        <>
          {' · '}
          {t('storyPage.words', { count: words, value: shortNumber.format(words) })}
        </>
      )}
    </LineBox>
  );
}

/**
 * B05: the next chapter's place and title, when it came out, its words and its minutes.
 *
 * @returns the line, or nothing until the chapter list has the next chapter
 */
function NextChapterLine({ chapter, story }: { chapter: ReaderChapter; story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const unit = useReaderUnit();
  const next = story.chapters.find((row) => row.code === chapter.nextCode);
  if (next === undefined) return null;
  const place = chapterPhrase(
    t,
    { kind: chapter.nextKind, kindNumber: chapter.nextKindNumber },
    { numbered: 'reader.readNext', named: 'reader.readNextNamed' },
    unitContext(unit),
  );
  const heading =
    next.title === '' ? place : t('reader.endLine.next', { place, title: next.title });
  const facts = nextChapterFacts(next, i18n.language, new Date(), t);
  return (
    <LineBox heading={heading}>
      {facts.when !== null && (
        <>
          <span className={facts.isNew ? 'font-semibold text-ink' : undefined}>{facts.when}</span>
          {' · '}
        </>
      )}
      {facts.words !== null && `${facts.words} · `}
      {facts.minutes}
    </LineBox>
  );
}

/**
 * Renders the line for the chapter's end.
 *
 * @param props.chapter - the open chapter
 * @param props.story - the story page's facts, or null while they load
 * @returns the line, or nothing after the latest chapter so far
 */
export function ChapterEndLine(props: { chapter: ReaderChapter; story: StoryPageData | null }) {
  const { chapter, story } = props;
  if (isStoryEnd(chapter)) return <StoryEndLine chapter={chapter} story={story} />;
  if (chapter.nextCode === null || story === null) return null;
  return <NextChapterLine chapter={chapter} story={story} />;
}
