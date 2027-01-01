/**
 * StoryPage: a story's public page, screen 3.4 (story S1-E3-05 starts it; since bundle CALM-7c,
 * board New-Story and the simplified design handover, Step 3, "Story page"; page template: shelf
 * page).
 *
 * Who shows it: the router, at /s/:storySlug; shared links, story cards and Your writing's "See
 * story page" lead here.
 * What it shows, top to bottom (board B01, redrawn in NEWLOOK-5a): the hero band across the
 * window (StoryHero: cover, title, the writer's row, the line of facts and the read buttons); then three
 * columns from 1200 px, 260 px, the rest and 380 px (`.scols`): the numbers and Share, Report and
 * Block under the hanging cover (StoryAtGlance), the blurb, and the chapters (StoryChapterList;
 * for a classic with missing parts ClassicContentsList, board B21). From 1024 px the first column
 * narrows to 200 px and the chapters move under the blurb; under 1024 px everything stacks. Then
 * the lower band in three columns of its own (`.srows`, design version V83; Robert, 12 Dec 2026,
 * 10:22 UTC): Tags, Ranked and "Labels from the writer" with the content note (StoryTagChips,
 * RankBadges, StoryLabels); "Shared by the writer" and one 336 by 280 advert under it
 * (StoryMiddleColumn; a classic's edition box in the Atlas's place); the writer's box
 * (StorySideColumn). From 1024 px to 1199 px the band is two equal columns with the writer's box
 * spread under them (kit `.w1024 .srows`); under 1024 px it stacks left, middle, right. Last,
 * "More by" and "Stories like this"
 * (StorySuggestions, S1-E15-06). The owner sees a note while nothing is published yet.
 * A signed-out visitor on a 16+ or 18+ story gets its title and NoPreviewNotice instead of "not
 * available" (S1-E4-04; they count as under 16, Q6).
 * A story hidden in the reader's country still opens (COUNTRY-3, 28 Nov 2026): StoryHeroActions says
 * "Sorry, this book isn't available in your country" in place of the read button and the chapters
 * refuse their text. Only a database from before COUNTRY-3 answers nothing here, and then the page
 * shows board B11's notice (UnavailableHereNotice; useUnavailableHere → story_unavailable_here()).
 * A story in several languages (TRANSLATE-1b): useOpeningEdition moves the reader to the language
 * the story should open in (their own earlier choice, the page's language, a language they read,
 * then the original), and the header, chapter list and side column show the language parts.
 * What it calls: useStoryPage → get_story_page() (ADR 0004: never the tables); useStoryPreview →
 * get_link_preview() only when that answered nothing; useOpeningEdition → story_opening_edition().
 */
import { lazy, Suspense } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { UnavailableHereNotice } from '@/features/country-block/components/UnavailableHereNotice';
import { useUnavailableHere } from '@/features/country-block/hooks/useUnavailableHere';
import { StorySuggestions } from '@/features/suggestions/components/StorySuggestions';
import { RankBadges } from '@/features/tags/components/RankBadges';
import { brand } from '@/config/brand';
import { chapterUnitOf } from '@/lib/chapter-kinds';
import { languageAttributes } from '@/lib/text-direction';
import { storyPageTitle } from '@/lib/workCredit';

import type { StoryPageData } from '../api/storyPage';
import { cookbookKind } from '../lib/cookbookContents';
import { useMissingParts } from '../hooks/useMissingParts';
import { useOpeningEdition } from '../hooks/useOpeningEdition';
import { useStoryPage } from '../hooks/useStoryPage';
import { useStoryPreview } from '../hooks/useStoryPreview';
import { useWorkCredit } from '../hooks/useWorkCredit';

import { NoPreviewNotice } from './NoPreviewNotice';
import { ClassicContentsList } from './ClassicContentsList';
import { ClassicCredit } from './ClassicCredit';
import { StoryChapterList, type ChapterListEdition } from './StoryChapterList';
import { CopiedWorkNote } from './CopiedWorkNote';
import { StoryAtGlance } from './StoryAtGlance';
import { StoryHero } from './StoryHero';
import { AboutEditionCard, StoryLanguageNote } from './StoryLanguageNote';
import { MissingPartsBox } from './MissingPartsBox';
import { StoryMiddleColumn } from './StoryMiddleColumn';
import { StoryMoreLinks } from './StoryMoreLinks';
import { StoryTagChips } from './StoryTagChips';
import { StoryLabels } from './StoryLabels';
import { StorySideColumn } from './StorySideColumn';
import { useStoryStatement } from '../hooks/useStoryStatement';
import { useStoryLanguageNames } from '../hooks/useStoryLanguageNames';

/** MATURE-1: the gate (boards B23 and B23b), loaded only for a mature work. */
/** A cookbook's contents (COOK-4c): a lazy chunk, so ordinary story pages never load it. */
const CookbookContents = lazy(() => import('../recipe/CookbookContents'));

const MatureGate = lazy(async () => {
  const module = await import('./MatureGate');
  return { default: module.MatureGate };
});

/** "This story isn't available", with the way home. */
function StoryUnavailable() {
  const { t } = useTranslation('reading');
  return (
    <div className="flex flex-col items-start gap-3 rounded-card border border-border bg-surface px-8 py-8">
      <h1 className="m-0 font-heading type-heading font-bold text-ink-heading">
        {t('storyPage.unavailableTitle')}
      </h1>
      <p className="m-0 type-body text-ink-muted">{t('storyPage.unavailableBody')}</p>
      <Link to="/" className={buttonClassName({ size: 'md' })}>
        {t('storyPage.goHome')}
      </Link>
    </div>
  );
}

/** When the story can't be shown: for a signed-out visitor on a 16+ or 18+ story, why. */
function StoryMissing({ storySlug }: { storySlug: string }) {
  const { t } = useTranslation('reading');
  const { hidden, isSettled } = useStoryPreview(storySlug, null, true);
  // COUNTRY-1: a story hidden in the reader's country gets board B11's page instead (since
  // COUNTRY-3 get_story_page() answers there, so this is for an older database only).
  const country = useUnavailableHere(storySlug, true);
  if (!isSettled || !country.isSettled) return null;
  if (country.isHere) return <UnavailableHereNotice />;
  if (hidden !== null) return <NoPreviewNotice preview={hidden} />;
  return (
    <>
      <title>{t('storyPage.unavailableTitle')}</title>
      <StoryUnavailable />
    </>
  );
}

/**
 * What the chapter list needs to know about a story in several languages (TRANSLATE-1b).
 *
 * @param story - the story the page shows
 * @returns the edition on screen, or null for a story in one language
 */
function chapterListEdition(story: StoryPageData): ChapterListEdition | null {
  if (story.editions.length < 2 || story.edition === null) return null;
  return { languageCode: story.languageCode, facts: story.edition };
}

/**
 * The chapter list, after the "In the app only" notice when that applies.
 *
 * @returns the notice and the list
 */
function StoryChapters({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  // B21: a classic we only partly have lists its missing parts in their place, greyed out.
  const missing = useMissingParts(story.slug, story.writer.classicAuthor !== null);
  if (missing.length > 0 && !story.isOwner) {
    return (
      <ClassicContentsList chapters={story.chapters} storySlug={story.slug} missing={missing} />
    );
  }
  const chapterList = (
    <StoryChapterList
      chapters={story.chapters}
      isOwner={story.isOwner}
      storySlug={story.slug}
      edition={chapterListEdition(story)}
      nextChapter={story.nextChapter}
      unit={chapterUnitOf(story.categorySlug)}
    />
  );
  // COOK-4c (board K05): readers of a cookbook get its recipes as contents; the owner keeps the
  // list with drafts and scheduled chapters in words.
  const cookbook = story.isOwner ? null : cookbookKind(story.chapters);
  return (
    <>
      {/* GAPS-15 (S1-E3-08): the chapters open in the app; the list stays to browse. */}
      {story.appOnly && (
        <Notice tone="info">{t('storyPage.appOnly', { writer: story.writer.displayName })}</Notice>
      )}
      {cookbook === null ? (
        chapterList
      ) : (
        <Suspense fallback={chapterList}>
          <CookbookContents chapters={story.chapters} storySlug={story.slug} kind={cookbook} />
        </Suspense>
      )}
    </>
  );
}

/** The first row's three columns (kit `.scols`); the lower band has its own (lowerBandGrid). */
const columnGrid =
  'grid grid-cols-[minmax(0,1fr)] gap-8 min-[1024px]:grid-cols-[200px_minmax(0,1fr)] min-[1024px]:gap-10 min-[1200px]:grid-cols-[260px_minmax(0,1fr)_380px] min-[1200px]:gap-12';

/**
 * The notes above the hero: "Other members can't see this" before anything is published, and a
 * moderator's "copied from a published work" note (S1-E10-08).
 *
 * @returns the notes, inside the page's width
 */
function StoryNotes({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const isHidden = story.isOwner && !story.isPublic;
  return (
    <PageContainer className="flex flex-col gap-4 py-6 empty:hidden">
      {isHidden && <Notice tone="info">{t('storyPage.notPublicYet')}</Notice>}
      <CopiedWorkNote storyId={story.id} />
    </PageContainer>
  );
}

/**
 * The first row under the hero (kit `.scols`): numbers and links, the blurb, the chapters.
 *
 * @returns the row
 */
function StoryColumns({ story }: { story: StoryPageData }) {
  return (
    <div className={`${columnGrid} items-start pt-8`}>
      {/* The 96 px top padding leaves room for the cover hanging 96 px out of the band (kit 88 px). */}
      <div className="min-[1024px]:pt-24">
        <StoryAtGlance story={story} />
      </div>
      <div className="flex min-w-0 flex-col gap-6">
        {story.blurb !== '' && (
          <p {...languageAttributes(story.languageCode)} className="m-0 type-lead text-ink">
            {story.blurb}
          </p>
        )}
        {/* B21: a classic's source and licence, in the meta type, under the blurb. */}
        {story.writer.classicAuthor !== null && (
          <ClassicCredit author={story.writer.classicAuthor} />
        )}
        <StoryLanguageNote story={story} />
      </div>
      <div className="min-w-0 min-[1024px]:col-start-2 min-[1200px]:col-start-3">
        <StoryChapters story={story} />
      </div>
    </div>
  );
}

/**
 * The lower band's three columns (kit `.srows`): 260 px, the rest and 380 px from 1200 px, 48 px
 * apart; two equal columns 40 px apart from 1024 px (kit `.w1024 .srows`); one column below that.
 * The band keeps its own widths, apart from the first row's, as the kit does.
 */
const lowerBandGrid =
  'grid grid-cols-[minmax(0,1fr)] gap-12 min-[1024px]:grid-cols-2 min-[1024px]:gap-10 min-[1200px]:grid-cols-[260px_minmax(0,1fr)_380px] min-[1200px]:gap-12';

/**
 * The lower band (kit `.srows`, design version V83, board B01): on the left Tags, Ranked and the
 * labels with the content note; in the middle "Shared by the writer" and the advert; on the right
 * the writer's box. Under 1024 px the three stack in that order. A classic opens the left column
 * with "About this edition" (and "Why some are missing" for a collection we only partly have),
 * above its tags, and its middle holds only the advert (boards B09, B21 and B24; Robert, 16 Dec
 * 2026, 20:16 UTC: "about this edition ... is gonna go on the left side").
 *
 * @returns the band
 */
function StoryLowerRow({ story }: { story: StoryPageData }) {
  return (
    <div className={`${lowerBandGrid} items-start pt-16 min-[1024px]:pt-18`}>
      {/* Left (kit `.col-48`): Tags, Ranked, then the labels and the content note, 48 px apart;
          a classic's edition box and missing parts come first. */}
      <div className="grid min-w-0 content-start gap-12">
        {story.writer.classicAuthor !== null && <AboutEditionCard story={story} />}
        {story.writer.classicAuthor !== null && <MissingPartsBox story={story} />}
        <StoryTagChips tags={story.tags} prompt={story.writingPrompt ?? null} />
        {/* MORELINKS-1: the saved-search pages the story's labels lead to ("Sad poems"). */}
        <StoryMoreLinks storySlug={story.slug} />
        <RankBadges slug={story.slug} />
        <StoryLabels story={story} />
      </div>
      {/* Middle: the parts of the plan the writer shares (S1-E17-33), then the advert. */}
      <StoryMiddleColumn story={story} />
      {/* Right (kit `.col-24`): the writer's box. */}
      <StorySideColumn story={story} />
    </div>
  );
}

/**
 * The browser tab's title: "Letters by Ion Creangă, translated by Ana Vlad · SiteName"
 * (FOOTER-SEO-1), the same as the first HTML's.
 *
 * @returns the title element
 */
function StoryDocumentTitle({ story }: { story: StoryPageData }) {
  const credit = useWorkCredit({
    title: story.title,
    writer: story.writer,
    translatorName: story.writer.classicAuthor?.translatorName,
  });
  return <title>{storyPageTitle(credit, brand.productName)}</title>;
}

/**
 * Renders the page.
 *
 * @returns the story screen, a wait, or "not available"
 */
export function StoryPage() {
  const { t } = useTranslation('reading');
  const { storySlug = '' } = useParams();
  const { story, isLoaded, loadFailed } = useStoryPage(storySlug);
  useStoryLanguageNames(story?.languageCode, story?.edition);
  // TRANSLATE-1b: a story in several languages opens in this reader's language.
  useOpeningEdition(story);
  // CALM-9s: the footer says what this story is, for readers and search engines, once the
  // reader may see the story at all.
  useStoryStatement(storySlug, isLoaded && story !== null);

  if (loadFailed) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('storyPage.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (!isLoaded) return <PagePlaceholder shape="story" />;
  if (story === null) {
    return (
      <PageContainer className="tmc-rise pt-12 pb-6">
        <StoryMissing storySlug={storySlug} />
      </PageContainer>
    );
  }

  return (
    <div className="tmc-rise pb-16 min-[1024px]:pb-20">
      <StoryDocumentTitle story={story} />
      <StoryNotes story={story} />
      <StoryHero story={story} />
      <PageContainer className="flex flex-col">
        <StoryColumns story={story} />
        <StoryLowerRow story={story} />
        {/* "More by" and "Stories like this" (S1-E15-06), across the page's width. */}
        <div className="pt-16 min-[1024px]:pt-20">
          <StorySuggestions storySlug={story.slug} />
        </div>
      </PageContainer>
      {/* MATURE-1: a mature work's page stays behind the frosted gate until the reader goes on. */}
      {story.matureGate !== null ? (
        <Suspense fallback={null}>
          <MatureGate
            gate={story.matureGate}
            title={story.title}
            author={story.writer.displayName}
            contentNote={story.labels.contentNote}
            historical={story.historicalDocument ?? null}
          />
        </Suspense>
      ) : null}
    </div>
  );
}
