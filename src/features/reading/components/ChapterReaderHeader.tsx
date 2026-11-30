/**
 * ChapterReaderHeader: the top of a chapter (story S1-E4-01a; board 3.5).
 *
 * The simplified design (bundle CALM-5; design handover Step 3; boards New-Reader and
 * New-PhoneReader): the eyebrow "Chapter 14 of 15" (the eyebrow style; "of 15" only while the
 * writer has marked a last chapter, else "Chapter 14", CALM-6), the chapter title as the page's H1 in the story's own type,
 * Literata 600 at 32/38 px (28/34 px on phones), and the meta line "by <pen name> · 9 Oct 2026 ·
 * 3 min read" in 14 px, 32 px above the text. An edited chapter adds "edited <date>" (S1-E3-03, Q10). The pen name
 * links to the writer's profile (WIDE-5, board B18); a classic's author has no profile, so it
 * stays plain text.
 * A classic leaves both dates out: they are when the text was loaded, not published (AUDIT-4).
 * A translated classic in a story with several languages adds "Translated from <language> by
 * <name>" after the author (TRANSLATE-1b; board TrReader).
 * A play (LAYOUTS-3; board B16-ReaderPlay) adds " · Play" to the eyebrow and the Characters box
 * (PlayCastBox) under the meta line, 24 px below it, when the story has a cast. A poem (LAYOUTS-4;
 * board B17-ReaderPoem) adds " · Poem".
 * Who uses it: ChapterReaderPage.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { languageNameIn } from '@/lib/language-names';
import { formatLocalShortDate } from '@/lib/local-time';

import type { ReaderChapter } from '../api/chapter';
import { chapterPlaceText } from '../lib/chapterPlace';

import { PlayCastBox } from './PlayCastBox';
import { languageAttributes } from '@/lib/text-direction';

/** The meta line's parts after "by <name>". */
function metaParts(chapter: ReaderChapter, language: string, t: TFunction<'reading'>) {
  const parts: string[] = [];
  // TRANSLATE-1b: the translator of a classic, named with the language it was translated from.
  const facts = chapter.edition;
  if (facts !== null && !facts.isOriginal && facts.translatorName !== null) {
    parts.push(
      t('editions.translatedFromBy', {
        language: languageNameIn(facts.originalLanguage, language),
        name: facts.translatorName,
      }),
    );
  }
  // AUDIT-4: a classic's dates are when we loaded or fixed the text, not when it was published,
  // so a classic shows neither ("by Charles Dickens · 11 Oct 2026" read as a publish date).
  const showsDates = !chapter.story.isClassic;
  if (showsDates && chapter.publishedAt !== null) {
    parts.push(formatLocalShortDate(new Date(chapter.publishedAt), language));
  }
  if (showsDates && chapter.editedAt !== null) {
    parts.push(
      t('reader.edited', { date: formatLocalShortDate(new Date(chapter.editedAt), language) }),
    );
  }
  parts.push(t('reader.minutes', { count: chapter.minutesToRead }));
  return parts;
}

/**
 * The eyebrow: the chapter's place, and the layout after it for a play or a poem.
 *
 * @param place - "Chapter 16 of 16"
 * @param layout - the chapter's layout
 * @param t - the reading translations
 * @returns the eyebrow's words
 */
function eyebrowText(place: string, layout: ReaderChapter['layout'], t: TFunction<'reading'>) {
  if (layout === 'play') return `${place} · ${t('play.layout')}`;
  if (layout === 'poem') return `${place} · ${t('poem.layout')}`;
  return place;
}

/**
 * The pen name after "by": a link to the writer's profile (WIDE-5, board B18), or plain text for
 * a classic, whose author has no account (S1-E5-06).
 *
 * @param props.chapter - the open chapter
 * @returns the name
 */
function BylineName({ chapter }: { chapter: ReaderChapter }) {
  const { writer, isClassic } = chapter.story;
  if (isClassic) {
    return <span className="font-semibold text-ink-heading">{writer.displayName}</span>;
  }
  return (
    <Link
      to={`/u/${encodeURIComponent(writer.handle)}`}
      className="hit-target font-semibold text-link"
    >
      {writer.displayName}
    </Link>
  );
}

/**
 * Renders the header.
 *
 * @returns the header with the H1
 */
export function ChapterReaderHeader({ chapter }: { chapter: ReaderChapter }) {
  const { t, i18n } = useTranslation('reading');
  const parts = metaParts(chapter, i18n.language, t);
  const isPlay = chapter.layout === 'play';
  // "Chapter 16 of 16", and for a play " · Play" (board B16), for a poem " · Poem" (board B17).
  const place = chapterPlaceText(t, chapter.number, chapter.lastChapterNumber);
  const eyebrow = eyebrowText(place, chapter.layout, t);
  return (
    <header className="flex flex-col gap-2 pb-8">
      <Eyebrow>{eyebrow}</Eyebrow>
      <h1
        id="chapter-title"
        {...languageAttributes(chapter.story.languageCode)}
        className="m-0 font-story type-heading leading-[34px] font-semibold tracking-normal break-words text-ink-heading min-[600px]:type-title min-[600px]:leading-[38px]"
      >
        {chapter.title === '' ? t('reader.untitled') : chapter.title}
      </h1>
      <p className="m-0 type-body text-ink-muted">
        {t('reader.by')} <BylineName chapter={chapter} />
        {parts.map((part) => ` · ${part}`).join('')}
      </p>
      {isPlay && chapter.playCast.length > 0 && (
        <div className="pt-6">
          <PlayCastBox cast={chapter.playCast} language={chapter.story.languageCode} />
        </div>
      )}
    </header>
  );
}
