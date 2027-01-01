/**
 * AtlasFrame: the layout every Story Atlas page shares (redrawn in NEWLOOK-8a as boards E21 to
 * E34 draw it; bundle CALM-9a before).
 *
 * The page sits on the Isabelline ground of the writing pages (the kit's .edpage, like the chapter
 * editor). The top bar runs across it. Under it, from 1024 px, a 240 px left column holds the
 * story picker, "The plan" and its sections (and, on every page but At a glance, the yellow Words
 * card), and the page's own content sits on a white sheet of paper beside it, 32 px apart (the
 * kit's .ed.at and .atpaper). At a glance (board E21) and the storyline's Timeline (board E29) add a 300 px right column from 1440 px;
 * between 1024 and 1440 px that column drops under the paper. Under 1024 px the sections are one
 * line that scrolls sideways above the paper. A signed-out visitor sees the content only (the page
 * says why), with no bar or menu.
 * Both menus are drawn and CSS shows one: a screen reader and the keyboard meet only the one on
 * screen, because the other is display:none.
 * Who uses it: StoryAtlasPage, CharactersPage, ConnectionsPage, BiblePage, StorylinePage,
 * IdeasPage, MarketingPage, ReaderViewPage, PlanPreviewPage and AtlasSearchPage. What it calls:
 * PageContainer, useMyStories for the story's language (every box on the page carries it,
 * S1-E3-29), AtlasTopBar, StorySwitcher, AtlasSectionNav, AtlasWordsCard and AtlasLearnLink; useRememberAtlasSection keeps
 * the open section for the story, so links into the Atlas come back to it (design books item 17).
 */
import type { ReactNode } from 'react';

import { PageContainer } from '@/components/ui/PageContainer';
import { cn } from '@/lib/utils';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { WritingLanguageContext } from '@/lib/writing-language';

import { useRememberAtlasSection } from '../hooks/useLastAtlasSection';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasLearnLink } from './AtlasLearnLink';
import { AtlasSectionNav, type AtlasSection } from './AtlasSectionNav';
import { AtlasTopBar } from './AtlasTopBar';
import { AtlasWordsCard } from './AtlasWordsCard';
import { StorySwitcher } from './StorySwitcher';

/** What the frame needs. */
export interface AtlasFrameProps {
  /** The story open now. */
  slug: string;
  /** Where "Write" goes: the latest chapter, or the chapter list. */
  writeAddress: string;
  /** The section open now, or null on the search page. */
  section: AtlasSection | null;
  /** False while nobody is signed in: then only the content shows. */
  showsChrome: boolean;
  /** The right-hand column (At a glance, board E21, and the Timeline, board E29), or nothing. */
  aside?: ReactNode;
  /** The page's own content, drawn on the paper. */
  children: ReactNode;
}

/**
 * Renders the frame.
 *
 * @returns the page with the top bar, the plan's column, the paper and any right column
 */
export function AtlasFrame({
  slug,
  writeAddress,
  section,
  showsChrome,
  aside,
  children,
}: AtlasFrameProps) {
  // The writer's own Atlas: keep the open section for the next visit (design books item 17).
  useRememberAtlasSection(slug, showsChrome ? section : null);
  // The language the plan is written in: the story's own (S1-E3-29).
  const { stories } = useMyStories();
  const language = stories.find((story) => story.slug === slug)?.languageCode ?? null;
  // Signed out: the content alone, which says the plan is only for its writer.
  if (!showsChrome) {
    return (
      <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-12">{children}</PageContainer>
    );
  }
  const hasAside = aside !== undefined;
  return (
    // -mb-24 takes the tint down to the footer, over the footer's own 96 px gap (S1-E17-36).
    <div className="tmc-rise -mb-24 min-h-dvh bg-editor-page pb-8">
      <AtlasTopBar slug={slug} writeAddress={writeAddress} />
      <div
        className={cn(
          'grid min-w-0 items-start gap-6 px-4 pt-5 min-[640px]:px-6 min-[1024px]:grid-cols-[240px_minmax(0,1fr)] min-[1024px]:gap-8 min-[1024px]:px-8',
          hasAside && 'min-[1440px]:grid-cols-[240px_minmax(0,1fr)_300px]',
        )}
      >
        <PlanColumn slug={slug} section={section} />
        <WritingLanguageContext value={language}>
          <AtlasPaper>{children}</AtlasPaper>
          {hasAside && (
            <div className="flex min-w-0 flex-col gap-4 min-[1024px]:col-start-2 min-[1440px]:col-start-3">
              {aside}
            </div>
          )}
        </WritingLanguageContext>
      </div>
    </div>
  );
}

/**
 * The left column: the story picker, then the plan's sections, then the Words card on every page
 * but a novel's At a glance (which shows the words in its own hero; a book of poems keeps the
 * card there, board E38). From 1024 px the sections are a list
 * down the column; under it they are one sideways line and the Words card stays out (the paper
 * follows straight away). The link to the Help page ends the column, also from 1024 px only
 * (S1-E21-04). One picker serves both, so a page never has two fields named "Story".
 */
function PlanColumn({ slug, section }: { slug: string; section: AtlasSection | null }) {
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <StorySwitcher id="atlas-story-switcher" currentSlug={slug} />
      <div className="hidden min-[1024px]:block">
        <AtlasSectionNav slug={slug} current={section} layout="side" />
      </div>
      <div className="min-w-0 min-[1024px]:hidden">
        <AtlasSectionNav slug={slug} current={section} layout="line" />
      </div>
      {/* Desktop only: under 1024 px the paper follows the sections straight away. */}
      <AtlasWordsCard slug={slug} isOnGlance={section === 'glance'} />
      <AtlasLearnLink page="help" className="hidden min-[1024px]:block" />
    </div>
  );
}

/** The white sheet the page's own content is drawn on (the kit's .atpaper). */
function AtlasPaper({ children }: { children: ReactNode }) {
  const { t } = useAtlasTranslation();
  return (
    <section
      aria-label={t('paper.label')}
      className="flex min-w-0 flex-col gap-8 rounded-card border border-border bg-editor-paper p-5 min-[640px]:p-6 min-[1440px]:px-10 min-[1440px]:pt-8 min-[1440px]:pb-10"
    >
      {children}
    </section>
  );
}
