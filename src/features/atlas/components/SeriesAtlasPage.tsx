/**
 * SeriesAtlasPage: /plan/series/:seriesSlug, a series' Atlas home for its writer (story
 * PREMIUM-2a, board E40).
 *
 * In the Atlas frame (SeriesAtlasFrame, board E40 in NEWLOOK-8b): on the paper the series' name
 * with Add a story (the page's one main button) beside it, the lead line and the "Free while we
 * test" notice; then "Books, in order": one card per book with Earlier and Later; then "Shared by
 * the series" once the database counts it. Series page and Series settings sit in the frame's top
 * bar; Series settings opens the settings box under the books. The right column says what readers
 * see on the series page and how a series works (SeriesAtlasSide).
 * Add a story then opens "What <book> brings" for that story (PREMIUM-2c, board E41).
 * Who calls it: src/app/router.tsx. What it calls: useSeriesAtlas → series_atlas() and the series
 * changes, useMyStories for the covers, useMyStoryPlans for the writing status, SeriesAtlasFrame,
 * SeriesAtlasSide, SeriesBookRow, SeriesSharedCards, SeriesAddStoryDialog, SeriesSettings.
 */
import { useState } from 'react';
import { useNavigate, useParams } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { SeriesAtlas } from '../api/series';
import { useMyStoryPlans } from '../hooks/useMyStoryPlans';
import { useSeriesAtlas } from '../hooks/useSeries';
import { joinAddress } from '../lib/seriesJoin';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesAddStoryDialog } from './SeriesAddStoryDialog';
import { SeriesAtlasFrame } from './SeriesAtlasFrame';
import { SeriesAtlasSide } from './SeriesAtlasSide';
import { SeriesBookRow } from './SeriesBookRow';
import { SeriesSettings } from './SeriesSettings';
import { SeriesSharedCards } from './SeriesSharedCards';

/** The paper's head: the series' name with Add a story beside it, the lead line, the notice. */
function SeriesHeader({ atlas, onAdd }: { atlas: SeriesAtlas; onAdd: () => void }) {
  const { t } = useAtlasTranslation();
  return (
    <header className="flex flex-col gap-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex min-w-0 flex-1 basis-80 flex-col gap-2">
          <h1 className="m-0 font-heading type-title font-semibold break-words text-ink-heading">
            {atlas.series.name}
          </h1>
          <p className="m-0 type-meta text-ink-muted">{t('series.atlas.lead')}</p>
        </div>
        <Button onClick={onAdd}>
          <ActionIcon name="plus" />
          {t('series.atlas.addStory')}
        </Button>
      </div>
      <PremiumTestNotice sentence={t('series.premiumSentence')} />
    </header>
  );
}

/** "Books, in order" with its count, and one card per book. */
function SeriesBooks({
  atlas,
  onMove,
}: {
  atlas: SeriesAtlas;
  onMove: (storyId: string, direction: 'earlier' | 'later') => void;
}) {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  const { plans } = useMyStoryPlans();
  return (
    <section aria-labelledby="series-books-heading" className="flex min-w-0 flex-col gap-4">
      <h2
        id="series-books-heading"
        className="m-0 font-heading type-heading font-semibold text-ink-heading"
      >
        {t('series.atlas.books')}{' '}
        <span className="font-body type-meta font-normal text-ink-muted">{atlas.books.length}</span>
      </h2>
      <ol className="m-0 flex list-none flex-col gap-3 p-0">
        {atlas.books.map((book, index) => (
          <SeriesBookRow
            key={book.storyId}
            book={book}
            story={stories.find((story) => story.id === book.storyId)}
            plan={plans?.find((plan) => plan.slug === book.slug)}
            isFirst={index === 0}
            isLast={index === atlas.books.length - 1}
            onMove={(direction) => onMove(book.storyId, direction)}
          />
        ))}
      </ol>
    </section>
  );
}

/** The loaded page: header, books, the Add a story dialog and the settings. */
function SeriesAtlasBody({
  atlas,
  change,
}: {
  atlas: SeriesAtlas;
  change: ReturnType<typeof useSeriesAtlas>['change'];
}) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const { stories } = useMyStories();
  const [isAdding, setIsAdding] = useState(false);
  const [showsSettings, setShowsSettings] = useState(false);
  const [failed, setFailed] = useState(false);

  /** Runs a change, saying so plainly when it fails. */
  function run(apply: Parameters<typeof change>[0]) {
    setFailed(false);
    change(apply).catch(() => setFailed(true));
  }

  return (
    <SeriesAtlasFrame
      atlas={atlas}
      onSettings={() => setShowsSettings(true)}
      aside={<SeriesAtlasSide atlas={atlas} />}
    >
      <title>{t('series.atlas.documentTitle', { name: atlas.series.name })}</title>
      <SeriesHeader atlas={atlas} onAdd={() => setIsAdding(true)} />
      <div aria-live="polite">
        {failed && <Notice tone="error">{t('series.changeFailed')}</Notice>}
      </div>
      <SeriesBooks
        atlas={atlas}
        onMove={(storyId, direction) => run((changers) => changers.move(storyId, direction))}
      />
      <SeriesSharedCards atlas={atlas} />
      {showsSettings && <SeriesSettings atlas={atlas} change={change} />}
      <SeriesAddStoryDialog
        isOpen={isAdding}
        onClose={() => setIsAdding(false)}
        addStory={async (storyId) => {
          // The story joins at the end, then "What it brings" lets the writer choose (E41).
          await change((changers) => changers.addStory(storyId));
          const added = stories.find((story) => story.id === storyId);
          if (added !== undefined) await navigate(joinAddress(atlas.series.slug, added.slug));
        }}
      />
    </SeriesAtlasFrame>
  );
}

/**
 * Renders the page.
 *
 * @returns the series Atlas, a wait or a plain message
 */
export function SeriesAtlasPage() {
  const { t } = useAtlasTranslation();
  const { seriesSlug = '' } = useParams();
  const { userId, isKnown } = useSession();
  const { atlas, loadFailed, change } = useSeriesAtlas(seriesSlug);
  if (!isKnown) return <PagePlaceholder />;
  // Loaded: the series in the Atlas frame (board E40); otherwise a plain message on the page.
  if (atlas !== undefined && atlas !== null)
    return <SeriesAtlasBody atlas={atlas} change={change} />;
  return (
    <PageContainer className="tmc-rise flex flex-col gap-12 pt-8 pb-12">
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {atlas === null && <Notice tone="error">{t('series.atlas.notFound')}</Notice>}
    </PageContainer>
  );
}
