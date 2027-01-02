/**
 * StoryPage: a story's public page, screen 3.4 (story S1-E3-05 starts it; since bundle CALM-7c,
 * board New-Story and the simplified design handover, Step 3, "Story page"; page template: shelf
 * page).
 *
 * Who shows it: the router, at /s/:storySlug; shared links, story cards and Your writing's "See
 * story page" lead here.
 * What it shows, top to bottom (S1-E20-13, board R8-StoryPage of the design review; approved by
 * Robert, 31 Dec 2026): the lilac band across the window (StoryHero: the path, the cover, title,
 * writer, facts, blurb and, at the right, the one raspberry button with the reader's place). Then
 * two columns from 1024 px: the story on the left (StoryMainColumn: chapters, Story Atlas, Ranked,
 * Tags, the advert), people and labels on the right (StorySideColumn: the writer's box, the
 * edition, the labels). Under 1024 px the right column follows the left one. Last, "More by" and
 * "Stories like this" (StorySuggestions, S1-E15-06). The owner sees a note while nothing is
 * published yet.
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
import { brand } from '@/config/brand';
import { storyPageTitle } from '@/lib/workCredit';

import type { StoryPageData } from '../api/storyPage';
import { useOpeningEdition } from '../hooks/useOpeningEdition';
import { useStoryPage } from '../hooks/useStoryPage';
import { useStoryPreview } from '../hooks/useStoryPreview';
import { useWorkCredit } from '../hooks/useWorkCredit';

import { NoPreviewNotice } from './NoPreviewNotice';
import { CopiedWorkNote } from './CopiedWorkNote';
import { StoryHero } from './StoryHero';
import { StoryMainColumn } from './StoryMainColumn';
import { StorySideColumn } from './StorySideColumn';
import { useStoryStatement } from '../hooks/useStoryStatement';
import { useStoryLanguageNames } from '../hooks/useStoryLanguageNames';

/** MATURE-1: the gate (boards B23 and B23b), loaded only for a mature work. */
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
 * The two columns under the band: the story left, people and labels right, 320 px from 1024 px and
 * 380 px from 1200 px. Narrower, the side column follows the story.
 */
const columnGrid =
  'grid grid-cols-[minmax(0,1fr)] items-start gap-12 pt-10 min-[1024px]:grid-cols-[minmax(0,1fr)_320px] min-[1024px]:pt-12 min-[1200px]:grid-cols-[minmax(0,1fr)_380px]';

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
    // The entrance ends with no transform left behind (fill-mode backwards). A transform would hold
    // the "Add to a bookshelf" panel, which a phone draws at the foot of the window, at the foot of
    // the whole page instead.
    <div className="tmc-rise pb-16 [animation-fill-mode:backwards]! min-[1024px]:pb-20">
      <StoryDocumentTitle story={story} />
      <StoryNotes story={story} />
      <StoryHero story={story} />
      <PageContainer className="flex flex-col">
        <div className={columnGrid}>
          <StoryMainColumn story={story} />
          <StorySideColumn story={story} />
        </div>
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
