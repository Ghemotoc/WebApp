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
 * The boards draw no "by <pen name> · date · minutes" line: the bar holds the minutes and About
 * this story the writer. A second meta line comes back only when there is something to say that
 * the bar doesn't: a translated classic's "by Ion Creangă · Translated from Romanian by Ana Vlad"
 * (board B07, TRANSLATE-1b) and "edited <date>" on a chapter changed after it came out (S1-E3-03,
 * Q10). A classic leaves its dates out: they are when the text was loaded (AUDIT-4).
 * A play adds the Characters box (PlayCastBox) under the header when the story has a cast.
 * Who uses it: ReadingPaper.
 */
import type { TFunction } from 'i18next';
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { languageNameIn } from '@/lib/language-names';
import { formatLocalShortDate } from '@/lib/local-time';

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
 * The second meta line's parts: a translated classic's translator (board B07) and the day the
 * chapter was edited (Q10). Empty for most chapters, so the line doesn't show.
 *
 * @param chapter - the open chapter
 * @param language - the interface language
 * @param t - the reading translations
 * @returns the parts, joined with " · " by the caller
 */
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
  // AUDIT-4: a classic's dates are when we loaded the text, so a classic shows no edit date.
  if (!chapter.story.isClassic && chapter.editedAt !== null) {
    parts.push(
      t('reader.edited', { date: formatLocalShortDate(new Date(chapter.editedAt), language) }),
    );
  }
  return parts;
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
  if (chapter.layout === 'play') return `${place} · ${t('play.layout')}`;
  // In a Poetry story the place already says "Poem 3", so " · a poem" would say it twice.
  if (chapter.layout === 'poem' && unit !== 'poem') return `${place} · ${t('poem.layout')}`;
  return place;
}

/**
 * The writer on a translated classic's line (board B07): a link to the profile, or plain text
 * for a classic's author, who has no account (S1-E5-06).
 *
 * @param props.chapter - the open chapter
 * @returns the name
 */
function BylineName({ chapter }: { chapter: ReaderChapter }) {
  const { writer, isClassic } = chapter.story;
  if (isClassic) return <span>{writer.displayName}</span>;
  return (
    <Link to={`/u/${encodeURIComponent(writer.handle)}`} className="hit-target text-link">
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
  const unit = useReaderUnit();
  const hasTranslator = chapter.edition !== null && !chapter.edition.isOriginal;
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
      {parts.length > 0 && (
        <p className="m-0 mt-1 type-meta text-ink-muted">
          {hasTranslator && (
            <>
              {t('reader.by')} <BylineName chapter={chapter} />
              {' · '}
            </>
          )}
          {parts.join(' · ')}
        </p>
      )}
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
