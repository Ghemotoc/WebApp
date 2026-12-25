/**
 * StorylinePage: /plan/s/:storySlug/storyline, a story's structure in Story Atlas (stories
 * S1-E17-19 to S1-E17-22).
 *
 * The Story Atlas top bar, the heading (with "Add act" at its right on the board), then the view
 * switch (Board, Timeline or Point of view, one switch away, S1-E17-22) with the board's hint
 * beside it, and the view chosen (bundle G10 ATLAS, part c1; redrawn by user stories bundle 6,
 * story 6.9, and by the new look, board E28, NEWLOOK-8b). The choice is remembered on this device, so the
 * storyline opens on it next time. Only the writer sees any of it.
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStoryline → story_storyline() and the changers; AddActForm, ChapterBoard, TimelineView,
 * PovLanesView;
 * lib/storylineView.ts ("?view=timeline" from a search result wins over it); useMyStories for
 * the top bar.
 */
import { useState } from 'react';
import { useParams, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { Storyline } from '../api/storyline';
import { useChapterLabels } from '../hooks/useChapterLabels';
import { useStoryline } from '../hooks/useStoryline';
import {
  readStorylineView,
  rememberStorylineView,
  storylineViews,
  type StorylineView,
} from '../lib/storylineView';
import { writeAddressFor } from '../lib/writeAddress';
import { useIsPoetryBook, useSectionName } from '../hooks/useSectionName';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddActButton, AddActForm } from './AddActForm';
import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasFrame } from './AtlasFrame';
import { ChapterBoard } from './ChapterBoard';
import { PovLanesView } from './PovLanesView';
import { TimelineSide, TimelineView } from './TimelineView';

/** The view chosen, in a section named after it ("Chapter board", "Timeline" …). */
function StorylineBody({
  slug,
  storyline,
  view,
}: {
  slug: string;
  storyline: Storyline;
  view: StorylineView;
}) {
  const { t } = useAtlasTranslation();
  const changers = useStoryline(slug);
  const labelOf = useChapterLabels(storyline.chapters);
  return (
    <section aria-label={t(`storyline.${view}.heading`)} className="flex min-w-0 flex-col gap-4">
      {view === 'board' && (
        <ChapterBoard
          slug={slug}
          storyline={storyline}
          refresh={changers.refresh}
          addChapter={changers.addChapter}
        />
      )}
      {view === 'timeline' && (
        <TimelineView
          slug={slug}
          storyline={storyline}
          labelOf={labelOf}
          saveEvent={changers.saveEvent}
          removeEvent={changers.removeEvent}
          putBackEvent={changers.putBackEvent}
        />
      )}
      {view === 'lanes' && <PovLanesView slug={slug} storyline={storyline} labelOf={labelOf} />}
    </section>
  );
}

/**
 * "Add an event" and "Chapters without a date" for the Atlas's right-hand column, on the timeline
 * only (board E29).
 */
function TimelineAside({ slug, storyline }: { slug: string; storyline: Storyline }) {
  const changers = useStoryline(slug);
  const labelOf = useChapterLabels(storyline.chapters);
  return (
    <TimelineSide
      slug={slug}
      storyline={storyline}
      labelOf={labelOf}
      addEvent={changers.addEvent}
    />
  );
}

/** The right-hand column: on the timeline once the storyline has loaded, else nothing. */
function timelineAsideFor(
  view: StorylineView,
  slug: string,
  storyline: Storyline | null | undefined,
) {
  if (view !== 'timeline' || !storyline) return undefined;
  return <TimelineAside slug={slug} storyline={storyline} />;
}

/** Every view's hint sits beside the switch (boards E28, E29 and E30). */
const viewsWithHintBeside: StorylineView[] = ['board', 'timeline', 'lanes'];

/**
 * Board, Timeline or Point of view (S1-E17-22) and the view's hint beside the switch (boards E28
 * to E30). Under them, on the board, where the story stands against
 * the free plan's acts and the "Add act" form once the heading's button opened it.
 */
function ViewToggle({
  slug,
  view,
  onChange,
  isAddingAct,
  onAddActClose,
  isPart,
}: {
  slug: string;
  view: StorylineView;
  onChange: (view: StorylineView) => void;
  isAddingAct: boolean;
  onAddActClose: () => void;
  /** True for a book of poems: the form asks for a part's name (board E38). */
  isPart: boolean;
}) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <div className="flex min-w-0 flex-wrap items-center gap-x-4 gap-y-2">
        <SegmentedControl
          legend={t('storyline.viewLabel')}
          isLegendVisible={false}
          name="atlas-storyline-view"
          options={storylineViews.map((option) => ({
            value: option,
            label: t(`storyline.views.${option}`),
          }))}
          value={view}
          onChange={onChange}
        />
        {viewsWithHintBeside.includes(view) && (
          // basis-60: on a phone the hint takes its own line, never a strip one word wide
          // beside the switch (S1-E18-37).
          <p className="m-0 min-w-0 flex-1 basis-60 type-meta text-ink-muted">
            {t(`storyline.${view}.hint`)}
          </p>
        )}
      </div>
      {view === 'board' && (
        <AddActForm slug={slug} isOpen={isAddingAct} onClose={onAddActClose} isPart={isPart} />
      )}
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the storyline page, a wait or a plain message
 */
export function StorylinePage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '' } = useParams();
  // A book of poems calls this section "Order of poems" and its acts parts, non-fiction "Outline"
  // (board E38).
  const sectionName = useSectionName(storySlug);
  const isPoetry = useIsPoetryBook(storySlug);
  const { userId, isKnown } = useSession();
  const { storyline, loadFailed } = useStoryline(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);
  // "?view=timeline" (from a search result for an event) wins over the remembered view.
  const [searchParams] = useSearchParams();
  const [view, setView] = useState<StorylineView>(
    () =>
      storylineViews.find((option) => option === searchParams.get('view')) ?? readStorylineView(),
  );
  // "Add act" at the right of the heading opens its form under the view switch (board E28).
  const [isAddingAct, setAddingAct] = useState(false);

  if (!isKnown) return <PagePlaceholder />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="storyline"
      showsChrome={userId !== null}
      aside={timelineAsideFor(view, storySlug, storyline)}
    >
      <title>
        {storyline
          ? t('storyline.documentTitle', { title: storyline.storyTitle })
          : t('homeDocumentTitle')}
      </title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {storyline === null && <Notice tone="error">{t('notFound')}</Notice>}
      {storyline !== undefined && storyline !== null && (
        <>
          <AtlasPageHeading
            title={sectionName('storyline')}
            action={
              view === 'board' ? (
                <AddActButton isPart={isPoetry} onOpen={() => setAddingAct(true)} />
              ) : undefined
            }
          />
          <ViewToggle
            slug={storySlug}
            view={view}
            onChange={(chosen) => {
              setView(chosen);
              rememberStorylineView(chosen);
            }}
            isAddingAct={isAddingAct}
            onAddActClose={() => setAddingAct(false)}
            isPart={isPoetry}
          />
          <StorylineBody slug={storySlug} storyline={storyline} view={view} />
        </>
      )}
    </AtlasFrame>
  );
}
