/**
 * ChapterReaderPage: one chapter to read, screen 3.5 (story S1-E4-01a; the simplified design,
 * bundle CALM-5; boards New-Reader and New-PhoneReader).
 *
 * Who shows it: the router, at /s/:storySlug/:chapterCode; the story page's chapter list, the
 * chapter navigation and shared links lead here. A shared passage's address adds a spot
 * (/s/:storySlug/:chapterCode/:spot, p3 or p3-5; S1-E4-11).
 * What it shows, once useChapter → get_chapter() (ADR 0004) has answered:
 *   - ChapterReading for a reader who may read the chapter: the chapter bar, the paper, the
 *     chapter navigation, the adverts, the comments and the side column (see that file);
 *   - TeaserPage for a signed-out visitor: the first part of the chapter and a prompt to log in
 *     (S1-E4-04, board 3.8); NoPreviewNotice stays as a fallback when the chapter answered
 *     nothing but the preview says the story is hidden (useStoryPreview → get_link_preview());
 *   - AdultQuestionNotice for a visitor on a 16+ or 18+ story (INDEX-16) who hasn't yet said
 *     they are 18 or over (CALM-9m);
 *   - ChapterReading too for a chapter this language edition doesn't have yet (TRANSLATE-1b,
 *     board B08: the bar and the navigation around MissingTranslationNotice), and AppOnlyNotice
 *     when the writer chose "In the app only" (S1-E4-09);
 *   - UnavailableHereNotice (board B11) when the story is hidden in the reader's country
 *     (COUNTRY-1, useUnavailableHere → story_unavailable_here());
 *   - otherwise "This chapter isn't available", with the way home.
 * What it calls: useChapter, ChapterReading, ChapterMissing (loaded only when needed) and the
 * notices above.
 */
import { lazy, Suspense, useEffect, useMemo } from 'react';
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { parseSpot, type SpotRange } from '@/lib/chapter-blocks';
import { releaseForReader } from '@/lib/readerFirst';

import type { ReaderChapter } from '../api/chapter';
import { useChapter } from '../hooks/useChapter';
import { useStoryStatement } from '../hooks/useStoryStatement';
import { useStoryLanguageNames } from '../hooks/useStoryLanguageNames';

import { ChapterReading } from './ChapterReading';
import { chapterHeading } from '@/lib/chapter-kinds';

/**
 * Why a chapter can't be shown (no preview, not in your country, or not available): loaded only
 * when the chapter answered nothing, so it stays out of a reader's cold load (the 1,320 KB script
 * budget, S1-E4-01b; COUNTRY-1).
 */
const ChapterMissing = lazy(async () => {
  const module = await import('./ChapterMissing');
  return { default: module.ChapterMissing };
});

/** The short preview and log-in prompt for a signed-out visitor (S1-E4-04): a signed-in reader
 * never sees it, so it stays out of their cold load (the 1,320 KB script budget, S1-E4-01b). */
const TeaserPage = lazy(async () => {
  const module = await import('./TeaserPage');
  return { default: module.TeaserPage };
});

/** "In the app only" (S1-E4-09): rare on the web, so fetched only when needed. */
const AppOnlyNotice = lazy(async () => {
  const module = await import('./AppOnlyNotice');
  return { default: module.AppOnlyNotice };
});

// MATURE-1: the gate before an Adult work flagged as mature content (boards B23 and B23b).
const MatureGate = lazy(async () => {
  const module = await import('./MatureGate');
  return { default: module.MatureGate };
});
/** "For mature readers": a visitor on a 16+ or 18+ chapter (CALM-9m, S1-E10-15); rare. */
const AdultQuestionNotice = lazy(async () => {
  const module = await import('./AdultQuestionNotice');
  return { default: module.AdultQuestionNotice };
});

/**
 * What the page shows once the read has answered: the chapter, the teaser, the app only notice
 * or why not.
 */
function ChapterShown(props: {
  storySlug: string;
  chapterCode: string;
  chapter: ReaderChapter | null;
  spot: SpotRange | null;
}) {
  if (props.chapter === null) {
    return (
      <Suspense fallback={null}>
        <ChapterMissing storySlug={props.storySlug} chapterCode={props.chapterCode} />
      </Suspense>
    );
  }
  // TRANSLATE-1b: a chapter this language edition doesn't have yet opens in the reader too, with
  // the bar and the navigation around the notice (board B08); ChapterReading draws it.
  // GAPS-15: the writer chose "In the app only" and it applies, so no text came (S1-E4-09).
  if (props.chapter.appOnly) {
    return (
      <Suspense fallback={null}>
        <AppOnlyNotice chapter={props.chapter} />
      </Suspense>
    );
  }
  // MATURE-1: a mature work's chapter waits behind the gate; get_chapter() sent no text.
  if (props.chapter.matureGate !== null) {
    return (
      <Suspense fallback={null}>
        <title>{props.chapter.story.title}</title>
        <MatureGate
          gate={props.chapter.matureGate}
          title={props.chapter.story.title}
          author={props.chapter.story.writer.displayName}
          contentNote=""
          historical={props.chapter.story.historicalDocument ?? null}
        />
      </Suspense>
    );
  }
  // S1-E10-15: a visitor answers "18 or over?" first, or logs in; no text came.
  if (props.chapter.adultGate !== null) {
    return (
      <Suspense fallback={null}>
        <AdultQuestionNotice chapter={props.chapter} gate={props.chapter.adultGate} />
      </Suspense>
    );
  }
  if (props.chapter.isTeaser) {
    return (
      <Suspense fallback={null}>
        <TeaserPage chapter={props.chapter} />
      </Suspense>
    );
  }
  return <ChapterReading chapter={props.chapter} spot={props.spot} />;
}

/**
 * Renders the page.
 *
 * @returns the reader, the teaser, a wait, a plain message, or "not available"
 */
/**
 * Whether the reader shows the chapter's text (ChapterReading) rather than a notice or a teaser.
 *
 * @param chapter - the answer, or null when there is no chapter for this reader
 * @returns true when ChapterReading draws the text
 */
function showsText(chapter: ReaderChapter | null): boolean {
  if (chapter === null || chapter.body === null) return false;
  if (chapter.missingTranslation !== null || chapter.appOnly) return false;
  if (chapter.matureGate !== null) return false;
  return chapter.adultGate === null && !chapter.isTeaser;
}

/**
 * Lets the app's other requests go (src/lib/readerFirst.ts) when there is no text to paint
 * first, and when the reader is left. ChapterReading lets them go itself once the text is painted.
 *
 * @param chapter - the answer, or null
 * @param isSettled - true once the answer is in or the read failed
 */
function useReleaseWithoutText(chapter: ReaderChapter | null, isSettled: boolean): void {
  useEffect(() => {
    if (isSettled && !showsText(chapter)) releaseForReader();
  }, [chapter, isSettled]);
  useEffect(() => releaseForReader, []);
}

export function ChapterReaderPage() {
  const { t } = useTranslation('reading');
  const { storySlug = '', chapterCode = '', spot } = useParams();
  // A shared passage's spot (S1-E4-11); anything that isn't one is read as no spot.
  const sharedSpot = useMemo(() => parseSpot(spot), [spot]);
  const { chapter, isLoaded, loadFailed } = useChapter(storySlug, chapterCode);
  useStoryLanguageNames(chapter?.story.languageCode, chapter?.edition);
  // CALM-9s: the footer under the reader says what the story is, as on the story page, but only
  // when this reader may see the chapter (a rating or a missing chapter keeps it out).
  // FOOTER-SEO-1: the footer's closing line names the chapter ("Read Chapter 3 of …").
  const chapterName = chapter === null ? null : chapterHeading(t, chapter);
  useStoryStatement(storySlug, isLoaded && chapter !== null, chapterName);
  useReleaseWithoutText(chapter, isLoaded || loadFailed);

  if (loadFailed) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('reader.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (!isLoaded) return <PagePlaceholder shape="reader" />;
  return (
    <PageContainer className="tmc-rise flex flex-col pt-3 pb-12 lg:pt-6">
      <ChapterShown
        storySlug={storySlug}
        chapterCode={chapterCode}
        chapter={chapter}
        spot={sharedSpot}
      />
    </PageContainer>
  );
}
