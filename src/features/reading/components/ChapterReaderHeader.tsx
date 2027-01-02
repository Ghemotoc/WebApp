/**
 * ChapterReaderHeader: the top of a chapter (story S1-E4-01a; boards B02, B06, B07, B16, B17 and
 * B18 of the website new look, NEWLOOK-5b).
 *
 * As drawn (kit `.rhead`): the place in the meta style, "Chapter 15" ("of 15" only while the
 * writer has marked a last chapter, CALM-6), then the chapter title as the page's H1 in Literata
 * 600 at 48/52 px from 1024 px (`type-display`; 34/38 px below, the nearest step to the board's
 * 40 and 30 px), 32 px above the text (the board's 28 px, the nearest spacing step). The
 * place line adds " · the last chapter" after the chapter the writer marked as the last (B06),
 * " · a play" (B16) or " · a poem" (B17).
 * Under the title a meta line gives the work's full credit (FOOTER-SEO-1, part 3; Robert, 19 Dec
 * 2026: the title of the work, who wrote it and, for a translation, who translated it, wherever
 * someone reads): "Letters by Ion Creangă, translated by Ana Vlad", or "Letters by Ion Creangă ·
 * Translated from Romanian by Ana Vlad" when the reader can also open the original (board B07,
 * TRANSLATE-1b). It ends with "edited <date>" on a chapter changed after it came out (S1-E3-03,
 * Q10); a classic leaves its dates out, as they are when the text was loaded (AUDIT-4). The
 * minutes stay in the bar.
 * A play adds the Characters box (PlayCastBox) under the header when the story has a cast.
 * Who uses it: ReadingPaper.
 */
import type { TFunction } from 'i18next';
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { hasSongPart, hasSoundLine } from '@/lib/chapter-bracket-names';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';
import { formatLocalShortDate } from '@/lib/local-time';
import { creditName } from '@/lib/workCredit';

import type { ReaderChapter } from '../api/chapter';
import { chapterPlaceText, isStoryEnd } from '../lib/chapterPlace';
import { useReaderUnit } from '../lib/readerUnit';

import { languageAttributes } from '@/lib/text-direction';

// A play's cast box loads only for a play (LAYOUTS-3), so prose chapters don't download it.
const PlayCastBox = lazy(async () => {
  const module = await import('./PlayCastBox');
  return { default: module.PlayCastBox };
});

/**
 * What follows the title and the writer in the credit line: the translator (board B07) and the day
 * the chapter was edited (Q10). Empty for most chapters.
 *
 * @param chapter - the open chapter
 * @param language - the interface language
 * @param t - the reading translations
 * @returns the words, with their own separators
 */
function afterTheWriter(chapter: ReaderChapter, language: string, t: TFunction<'reading'>) {
  let words = '';
  // TRANSLATE-1b: the translator of a classic, named with the language it was translated from when
  // the original is here too; a translation on its own says who translated it.
  const facts = chapter.edition;
  const translator = chapter.story.translatorName ?? null;
  if (facts !== null && !facts.isOriginal && facts.translatorName !== null) {
    const from = languageNameIn(facts.originalLanguage, language);
    words = ` · ${t('editions.translatedFromBy', { language: from, name: facts.translatorName })}`;
  } else if (translator !== null) {
    words = `, ${t('storyFooter.translatedBy', { translator })}`;
  }
  // AUDIT-4: a classic's dates are when we loaded the text, so a classic shows no edit date.
  if (!chapter.story.isClassic && chapter.editedAt !== null) {
    const date = formatLocalShortDate(new Date(chapter.editedAt), language);
    words += ` · ${t('reader.edited', { date })}`;
  }
  return words;
}

/**
 * What kind of text the chapter is, for the place line. A song and an audio drama are a poem and a
 * play with something more in the text (S1-E3-27, S1-E3-26), so the text itself says it.
 *
 * @param chapter - the open chapter
 * @param t - the reading translations
 * @param unit - "poem" in a Poetry story
 * @returns "a play", "a poem", "song lyrics" and so on, or null for prose
 */
function layoutWords(chapter: ReaderChapter, t: TFunction<'reading'>, unit: ChapterUnit) {
  const text = chapter.body ?? '';
  switch (chapter.layout) {
    case 'play':
      return hasSoundLine(text) ? t('play.audioDrama') : t('play.layout');
    case 'script':
      // S1-E3-25: a film script says so the same way.
      return t('script.layout');
    case 'poem':
      if (hasSongPart(text)) return t('poem.songLyrics');
      // In a Poetry story the place already says "Poem 3", so " · a poem" would say it twice.
      return unit === 'poem' ? null : t('poem.layout');
    default:
      return null;
  }
}

/**
 * The place line: the chapter's place, then " · the last chapter" (B06), " · a play" (B16) or
 * " · a poem" (B17).
 *
 * @param chapter - the open chapter
 * @param t - the reading translations
 * @param unit - "poem" in a Poetry story (board B19)
 * @returns the line's words
 */
function placeLineText(chapter: ReaderChapter, t: TFunction<'reading'>, unit: ChapterUnit) {
  const place = chapterPlaceText(t, chapter, unit);
  if (isStoryEnd(chapter)) return `${place} · ${t('reader.theLastChapter', unitContext(unit))}`;
  const words = layoutWords(chapter, t, unit);
  return words === null ? place : `${place} · ${words}`;
}

/**
 * The writer in the credit line: a link to the profile, or to the page of a classic's author, who
 * has no account; plain text for an author without a page (S1-E5-06, S1-E5-17). Underlined, as a
 * link inside a sentence must not rely on colour alone (WCAG 1.4.1).
 *
 * @param props.chapter - the open chapter
 * @returns the name
 */
function BylineName({ chapter }: { chapter: ReaderChapter }) {
  const { writer, isClassic, authorPageSlug } = chapter.story;
  if (isClassic) {
    if (authorPageSlug == null) return <span>{writer.displayName}</span>;
    return (
      <Link to={authorPagePath(authorPageSlug)} className="hit-target text-link underline">
        {writer.displayName}
      </Link>
    );
  }
  return (
    <Link to={`/u/${encodeURIComponent(writer.handle)}`} className="hit-target text-link underline">
      {creditName(writer.displayName, writer.handle)}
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
  const unit = useReaderUnit();
  const isPlay = chapter.layout === 'play';
  return (
    <header className="flex flex-col gap-1 pb-8">
      <p className="m-0 type-meta text-ink-muted">{placeLineText(chapter, t, unit)}</p>
      <h1
        id="chapter-title"
        {...languageAttributes(chapter.story.languageCode)}
        className="m-0 font-story type-title font-semibold break-words text-ink-heading lg:type-display"
      >
        {chapter.title === '' ? t('reader.untitled') : chapter.title}
      </h1>
      <p className="m-0 mt-1 type-meta break-words text-ink-muted">
        <cite {...languageAttributes(chapter.story.languageCode)} className="not-italic">
          {chapter.story.title}
        </cite>{' '}
        {t('reader.by')} <BylineName chapter={chapter} />
        {afterTheWriter(chapter, i18n.language, t)}
      </p>
      {isPlay && chapter.playCast.length > 0 && (
        <div className="pt-6">
          <Suspense fallback={null}>
            <PlayCastBox cast={chapter.playCast} language={chapter.story.languageCode} />
          </Suspense>
        </div>
      )}
    </header>
  );
}
