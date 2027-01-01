/**
 * SeriesAtlasFrame: the layout of a series' Atlas home (story PREMIUM-2a; redrawn to board E40 in
 * NEWLOOK-8b), the same frame as a story's Atlas (AtlasFrame) with the series in it.
 *
 * On the Isabelline ground of the writing pages: a top bar with "Writing › Story Atlas › <series>",
 * Series page and Series settings; a 240 px left column with the story picker (on "<name>
 * (series)"), the series itself as the selected item and, once the database counts them, "Shared
 * by the series" with a link and a count for each shared area; the page's content on the white
 * paper; and from 1440 px a 300 px right column (between 1024 and 1440 px it drops under the
 * paper, as in AtlasFrame).
 * Who uses it: SeriesAtlasPage. What it calls: Breadcrumb, StorySwitcher, useMyStories and the shared
 * counts from series_atlas() (SeriesAtlas.shared).
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { WritingLanguageContext } from '@/lib/writing-language';

import type { SeriesAtlas } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { StorySwitcher } from './StorySwitcher';

/** What the frame needs. */
export interface SeriesAtlasFrameProps {
  atlas: SeriesAtlas;
  /** Opens Series settings under the books. */
  onSettings: () => void;
  /** The right-hand column. */
  aside: ReactNode;
  /** The page's own content, drawn on the paper. */
  children: ReactNode;
}

/** The bar above the columns: where the writer is, then the series' own two buttons. */
function SeriesTopBar({ atlas, onSettings }: Omit<SeriesAtlasFrameProps, 'aside' | 'children'>) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 flex-wrap items-center gap-3 px-4 pt-5 min-[640px]:px-6 min-[1024px]:px-8">
      <div className="min-w-0 flex-1 basis-64">
        <Breadcrumb
          label={t('breadcrumb.label')}
          steps={[
            { label: t('home.writing'), to: '/write' },
            { label: t('eyebrow'), to: '/plan' },
            { label: atlas.series.name },
          ]}
        />
      </div>
      <div className="flex flex-wrap items-center gap-3">
        <Link
          to={`/series/${atlas.series.slug}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('series.atlas.seriesPage')}
        </Link>
        <Button variant="secondary" onClick={onSettings}>
          <ActionIcon name="sliders" />
          {t('series.atlas.settings')}
        </Button>
      </div>
    </div>
  );
}

/**
 * "Shared by the series": one link a shared area, with its count. They open that area in Book 1,
 * where the series' items show beside the book's own, marked "From the series" (PREMIUM-2b).
 */
function SharedAreasNav({ atlas }: { atlas: SeriesAtlas }) {
  const { t } = useAtlasTranslation();
  const [firstBook] = atlas.books;
  if (atlas.shared === undefined || firstBook === undefined) return null;
  const base = `/plan/s/${firstBook.slug}`;
  const areas = [
    { key: 'characters', path: 'characters', count: atlas.shared.characters.count },
    { key: 'relationships', path: 'connections', count: atlas.shared.relationships.count },
    { key: 'world', path: 'world', count: atlas.shared.world.count },
    { key: 'ideas', path: 'ideas', count: atlas.shared.ideas.count },
  ] as const;
  return (
    <nav aria-labelledby="series-shared-nav" className="flex min-w-0 flex-col gap-2">
      <h2 id="series-shared-nav" className="m-0 eyebrow">
        {t('series.atlas.sharedHeading')}
      </h2>
      <ul className="m-0 flex list-none flex-col p-0">
        {areas.map((area) => (
          <li key={area.key}>
            <Link
              to={`${base}/${area.path}`}
              className="flex min-h-12 items-center justify-between gap-3 rounded-field px-3 type-body text-ink-heading no-underline hover:bg-tint"
            >
              {t(`series.atlas.shared.${area.key}`)}
              <span className="type-meta text-ink-muted">{area.count}</span>
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/** The left column: the picker on the series, the series as the selected item, the shared areas. */
function SeriesColumn({ atlas }: { atlas: SeriesAtlas }) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <StorySwitcher id="atlas-story-switcher" currentSlug={`series:${atlas.series.slug}`} />
      <p
        aria-current="page"
        className="m-0 flex min-w-0 items-center gap-3 rounded-field bg-chip-on px-4 py-3 text-chip-on-text"
      >
        <ActionIcon name="books" />
        <span className="flex min-w-0 flex-col">
          <span className="type-meta text-chip-on-text">{t('series.atlas.eyebrow')}</span>
          <span className="type-label font-semibold wrap-anywhere">{atlas.series.name}</span>
        </span>
      </p>
      <SharedAreasNav atlas={atlas} />
    </div>
  );
}

/**
 * Renders the frame.
 *
 * @returns the bar, the left column, the paper and the right column
 */
export function SeriesAtlasFrame({ atlas, onSettings, aside, children }: SeriesAtlasFrameProps) {
  const { t } = useAtlasTranslation();
  // The words the books share are in the language of the first book (S1-E3-29).
  const { stories } = useMyStories();
  const language = stories.find(({ slug }) => slug === atlas.books[0]?.slug)?.languageCode ?? null;
  return (
    // -mb-24 takes the tint down to the footer, over the footer's own 96 px gap (S1-E17-36).
    <div className="tmc-rise -mb-24 min-h-dvh bg-editor-page pb-8">
      <SeriesTopBar atlas={atlas} onSettings={onSettings} />
      <div className="grid min-w-0 items-start gap-6 px-4 pt-5 min-[640px]:px-6 min-[1024px]:grid-cols-[240px_minmax(0,1fr)] min-[1024px]:gap-8 min-[1024px]:px-8 min-[1440px]:grid-cols-[240px_minmax(0,1fr)_300px]">
        <SeriesColumn atlas={atlas} />
        <WritingLanguageContext value={language}>
          <section
            aria-label={t('paper.label')}
            className="flex min-w-0 flex-col gap-8 rounded-card border border-border bg-editor-paper p-5 min-[640px]:p-6 min-[1440px]:px-10 min-[1440px]:pt-8 min-[1440px]:pb-10"
          >
            {children}
          </section>
          <div className="flex min-w-0 flex-col gap-4 min-[1024px]:col-start-2 min-[1440px]:col-start-3">
            {aside}
          </div>
        </WritingLanguageContext>
      </div>
    </div>
  );
}
