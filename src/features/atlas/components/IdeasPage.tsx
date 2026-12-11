/**
 * IdeasPage: /plan/s/:storySlug/ideas, a story's questions and ideas in Story Atlas (stories
 * S1-E17-27 and S1-E17-28; redrawn by user stories bundle 6, story 6.12, board E31).
 *
 * The Story Atlas top bar and the heading, then "Jot it down" on its Isabelline box and "Notes",
 * 32 px apart (board E31, NEWLOOK-8b). Notes has the Show switch at the right of its heading,
 * Open, Done or Both with each count (Both chosen when the page opens, as the board presses it),
 * then the notes, newest first, as plain rows; on Both the open ones come first and the done ones
 * follow under a "Done" kicker. The right-hand column counts the notes by kind and says where a
 * note also shows (IdeasSide). Ticked notes keep their "Action or outcome", so Done reads as a log of
 * decisions. Only the writer sees any of it. In a book of a series a filter (Everything in this book,
 * From the series, This book only) and its count line come first, and each note says "From the
 * series" or "This book only" (PREMIUM-2b, board E42).
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStoryIdeas → story_ideas() and the changers; IdeaQuickAdd, IdeaItem and IdeasSide; lib/ideaFilters.ts;
 * useScrollToHash for a note opened from a search result; useMyStories for the top bar.
 */
import { useState } from 'react';
import { useParams, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { FreeLimitNotice } from '@/features/premium/components/FreeLimitNotice';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { StoryIdea, StoryIdeas } from '../api/ideas';
import { useScrollToHash } from '../hooks/useScrollToHash';
import { useStoryIdeas } from '../hooks/useStoryIdeas';
import { filterIdeas, ideaFilters, type IdeaFilter } from '../lib/ideaFilters';
import { filterBySeries, type SeriesFilter } from '../lib/seriesFilter';
import { writeAddressFor } from '../lib/writeAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasFrame } from './AtlasFrame';
import { IdeaItem } from './IdeaItem';
import { IdeasSide } from './IdeasSide';
import { SeriesListNote, SeriesListTools } from './SeriesListTools';
import { IdeaQuickAdd } from './IdeaQuickAdd';

/** The list's id, so the focus can land on it once a note is deleted. */
const listId = 'atlas-ideas-list';

/** The filter a link asks for ("?show=open"), or Both, as board E31 opens. */
function useStartingFilter(): IdeaFilter {
  const [searchParams] = useSearchParams();
  const asked = ideaFilters.find((option) => option === searchParams.get('show'));
  return asked ?? 'all';
}

/** The notes the filters keep, as rows. */
function IdeaRows({
  slug,
  ideas,
  shown,
  id,
  label,
}: {
  slug: string;
  ideas: StoryIdeas;
  shown: StoryIdea[];
  id: string;
  label: string;
}) {
  const { save, remove, putBack } = useStoryIdeas(slug);
  return (
    // The list takes the focus once a note is deleted, so it never falls to the page.
    <ul
      id={id}
      tabIndex={-1}
      aria-label={label}
      className="m-0 flex list-none flex-col p-0 outline-none"
    >
      {shown.map((idea) => (
        <IdeaItem
          key={idea.id}
          idea={idea}
          save={async (change) => save(idea.id, change)}
          remove={async () => remove(idea.id)}
          putBack={putBack}
          onRemoved={() => document.getElementById(listId)?.focus()}
          series={ideas.series}
          storySlug={slug}
        />
      ))}
    </ul>
  );
}

/**
 * The notes shown: one list, or on Both the open ones and then the done ones under a "Done"
 * kicker (board E31).
 */
function ShownNotes({
  slug,
  ideas,
  shown,
  filter,
}: {
  slug: string;
  ideas: StoryIdeas;
  shown: StoryIdea[];
  filter: IdeaFilter;
}) {
  const { t } = useAtlasTranslation();
  if (filter !== 'all') {
    return (
      <IdeaRows slug={slug} ideas={ideas} shown={shown} id={listId} label={t('ideas.heading')} />
    );
  }
  const open = shown.filter((idea) => idea.doneAt === null);
  const done = shown.filter((idea) => idea.doneAt !== null);
  return (
    <>
      <IdeaRows slug={slug} ideas={ideas} shown={open} id={listId} label={t('ideas.openLabel')} />
      {done.length > 0 && (
        <div className="flex min-w-0 flex-col gap-2 pt-4">
          <h3 id="atlas-ideas-done-heading" className="m-0 eyebrow pl-3">
            {t('ideas.doneHeading')}
          </h3>
          <IdeaRows
            slug={slug}
            ideas={ideas}
            shown={done}
            id={`${listId}-done`}
            label={t('ideas.doneHeading')}
          />
        </div>
      )}
    </>
  );
}

/** The Show switch, then the notes it shows, or a plain line when there are none. */
function IdeaList({ slug, ideas }: { slug: string; ideas: StoryIdeas }) {
  const { t } = useAtlasTranslation();
  const [filter, setFilter] = useState<IdeaFilter>(useStartingFilter());
  // PREMIUM-2b: in a book of a series a second filter narrows to series or own notes.
  const [seriesFilter, setSeriesFilter] = useState<SeriesFilter>('all');
  const shown = filterIdeas(filterBySeries(ideas.items, seriesFilter), filter);
  // "#atlas-idea-<id>" brings that note into view once the list is drawn.
  useScrollToHash(true);
  return (
    <section aria-labelledby="atlas-ideas-list-heading" className="flex min-w-0 flex-col gap-3">
      {/* Board E31: the Show switch sits at the right of the heading. */}
      <div className="flex min-w-0 flex-wrap items-center justify-between gap-3">
        <h2
          id="atlas-ideas-list-heading"
          className="m-0 font-heading type-heading font-semibold text-ink-heading"
        >
          {t('ideas.listHeading')}
        </h2>
        <SegmentedControl
          legend={t('ideas.filterLabel')}
          isLegendVisible={false}
          name="atlas-ideas-filter"
          columns={3}
          options={ideaFilters.map((option) => ({
            value: option,
            label: t(`ideas.filters.${option}`, {
              count: filterIdeas(ideas.items, option).length,
            }),
          }))}
          value={filter}
          onChange={setFilter}
        />
      </div>
      <div className="flex min-w-0 flex-col gap-3">
        {ideas.series !== null && (
          <SeriesListTools
            kind="ideas"
            seriesName={ideas.series.name}
            items={ideas.items}
            filter={seriesFilter}
            onFilterChange={setSeriesFilter}
          />
        )}
        {shown.length === 0 && (
          <p className="m-0 type-body text-ink-muted">{t(`ideas.empty.${filter}`)}</p>
        )}
        <ShownNotes slug={slug} ideas={ideas} shown={shown} filter={filter} />
        {ideas.series !== null && ideas.items.length > 0 && (
          <SeriesListNote kind="ideas" seriesName={ideas.series.name} />
        )}
      </div>
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the Ideas page, a wait or a plain message
 */
export function IdeasPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '' } = useParams();
  const { userId, isKnown } = useSession();
  const { ideas, loadFailed, add } = useStoryIdeas(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);

  if (!isKnown) return <PagePlaceholder />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="ideas"
      showsChrome={userId !== null}
      aside={ideas ? <IdeasSide items={ideas.items} /> : undefined}
    >
      <title>
        {ideas ? t('ideas.documentTitle', { title: ideas.storyTitle }) : t('homeDocumentTitle')}
      </title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {ideas === null && <Notice tone="error">{t('notFound')}</Notice>}
      {ideas !== undefined && ideas !== null && (
        <>
          <AtlasPageHeading title={t('ideas.heading')} />
          <div className="flex min-w-0 flex-col gap-8">
            {/* Where the notes stand against the free plan's 10 (PREMIUM-1, board E44). */}
            <FreeLimitNotice kind="ideas" count={ideas.items.length} />
            <IdeaQuickAdd onAdd={add} />
            <IdeaList slug={storySlug} ideas={ideas} />
          </div>
        </>
      )}
    </AtlasFrame>
  );
}
