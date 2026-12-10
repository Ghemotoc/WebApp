/**
 * SeriesAtlasPage: /plan/series/:seriesSlug, a series' Atlas home for its writer (story
 * PREMIUM-2a, board E40).
 *
 * "Story Atlas / The Salt Mine books" above the eyebrow "Series" and the series' name, the lead
 * line, then Add a story (the page's one main button), Series page (the reader's page) and Series
 * settings, the private note and the "Free while we test" notice. Then "Books, in order": one card
 * per book with Earlier and Later. Series settings opens the settings box under the books.
 * (The series' shared characters, places and ideas come with PREMIUM-2b.)
 * Add a story then opens "What <book> brings" for that story (PREMIUM-2c, board E41).
 * Who calls it: src/app/router.tsx. What it calls: useSeriesAtlas → series_atlas() and the series
 * changes, useMyStories for the covers, SeriesBookRow, SeriesAddStoryDialog, SeriesSettings.
 */
import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Eyebrow } from '@/components/ui/Eyebrow';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { SeriesAtlas } from '../api/series';
import { useSeriesAtlas } from '../hooks/useSeries';
import { joinAddress } from '../lib/seriesJoin';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesAddStoryDialog } from './SeriesAddStoryDialog';
import { SeriesBookRow } from './SeriesBookRow';
import { SeriesSettings } from './SeriesSettings';

/** The page's header: breadcrumb, eyebrow, name, lead line, buttons and notes. */
function SeriesHeader({
  atlas,
  onAdd,
  onSettings,
}: {
  atlas: SeriesAtlas;
  onAdd: () => void;
  onSettings: () => void;
}) {
  const { t } = useAtlasTranslation();
  return (
    <header className="flex flex-col gap-4">
      <Breadcrumb
        label={t('breadcrumb.label')}
        steps={[{ label: t('home.heading'), to: '/plan' }, { label: atlas.series.name }]}
      />
      <div>
        <Eyebrow>{t('series.atlas.eyebrow')}</Eyebrow>
        <h1 className="m-0 mt-2 type-title break-words text-ink-heading lg:type-display">
          {atlas.series.name}
        </h1>
        <p className="m-0 mt-2 type-body text-ink-muted">{t('series.atlas.lead')}</p>
      </div>
      <div className="flex flex-wrap items-center gap-3">
        <Button className="rounded-full px-6" onClick={onAdd}>
          <ActionIcon name="plus" />
          {t('series.atlas.addStory')}
        </Button>
        <Link
          to={`/series/${atlas.series.slug}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('series.atlas.seriesPage')}
        </Link>
        <Button variant="text" onClick={onSettings}>
          {t('series.atlas.settings')}
        </Button>
      </div>
      <p className="m-0 inline-flex items-center gap-2 type-meta">
        <ActionIcon name="lock" size={14} />
        {t('home.privateNote')}
      </p>
      <PremiumTestNotice sentence={t('series.premiumSentence')} />
    </header>
  );
}

/** "Books, in order" and one card per book. */
function SeriesBooks({
  atlas,
  onMove,
}: {
  atlas: SeriesAtlas;
  onMove: (storyId: string, direction: 'earlier' | 'later') => void;
}) {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  return (
    <section aria-labelledby="series-books-heading" className="flex max-w-3xl flex-col gap-4">
      <h2 id="series-books-heading" className="m-0 type-heading text-ink-heading">
        {t('series.atlas.books')}
      </h2>
      <ol className="m-0 flex list-none flex-col gap-4 p-0">
        {atlas.books.map((book, index) => (
          <SeriesBookRow
            key={book.storyId}
            book={book}
            story={stories.find((story) => story.id === book.storyId)}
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
    <>
      <title>{t('series.atlas.documentTitle', { name: atlas.series.name })}</title>
      <SeriesHeader
        atlas={atlas}
        onAdd={() => setIsAdding(true)}
        onSettings={() => setShowsSettings(true)}
      />
      <div aria-live="polite">
        {failed && <Notice tone="error">{t('series.changeFailed')}</Notice>}
      </div>
      <SeriesBooks
        atlas={atlas}
        onMove={(storyId, direction) => run((changers) => changers.move(storyId, direction))}
      />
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
    </>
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
  return (
    <PageContainer className="tmc-rise flex flex-col gap-12 pt-8 pb-12">
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {atlas === null && <Notice tone="error">{t('series.atlas.notFound')}</Notice>}
      {atlas !== undefined && atlas !== null && <SeriesAtlasBody atlas={atlas} change={change} />}
    </PageContainer>
  );
}
