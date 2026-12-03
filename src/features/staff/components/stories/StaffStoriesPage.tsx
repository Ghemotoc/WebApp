/**
 * StaffStoriesPage: /staff/stories, every story on the platform (bundle ADMIN-2, part a; story
 * S1-E11-07; board AdminStories 8.10; architecture 1.8.2 and 1.8.4).
 *
 * Staff search by title, by the writer's current or earlier username, or by user ID, and filter
 * by status, category, language, rating, where it can be read, open reports and writers under 18.
 * A row opens in a side panel (the list pattern, S1-E11-45), with "Open full page" to the story's
 * own page; there are no bulk actions. Grey rows stand in while the first page loads. Plain
 * components, no doodles (DoD: staff screens).
 * Who shows it: the router, inside StaffLayout. The database refuses anyone but owner, admin,
 * moderator and support (admin_search_stories()), and the page says so.
 * What it calls: useStaffStories → api/staffStories.ts, and useOpenRecord for the open row.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Eyebrow } from '@/components/ui/Eyebrow';
import { InfoPill } from '@/components/ui/InfoPill';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';

import { focusRecordRow, useOpenRecord } from '../../hooks/useOpenRecord';
import { useStaffStories } from '../../hooks/useStaffStories';
import { PlaceholderRows } from '../list/PlaceholderRows';

import { StaffStoryFiltersBar } from './StaffStoryFiltersBar';
import { StaffStoryPanel } from './StaffStoryPanel';
import { StaffStoryResults } from './StaffStoryResults';

/** useStaffStories's result, passed down once. */
type StoryList = ReturnType<typeof useStaffStories>;

/**
 * Previous and Next, with "Page 2 of 3" between them; hidden when everything fits on one page.
 *
 * @returns the page buttons, or nothing
 */
function PageButtons({ list }: { list: StoryList }) {
  const { t } = useTranslation('staff');
  if (list.page === null) return null;
  const pageCount = Math.ceil(list.page.total / list.page.pageSize);
  if (pageCount <= 1) return null;
  return (
    <nav aria-label={t('stories.pagesLabel')} className="flex flex-wrap items-center gap-3">
      <Button
        variant="secondary"
        disabled={list.pageNumber === 0}
        onClick={() => list.goToPage(list.pageNumber - 1)}
      >
        {t('stories.previousPage')}
      </Button>
      <span className="type-body text-ink-muted">
        {t('stories.pageOf', { page: list.pageNumber + 1, count: pageCount })}
      </span>
      <Button
        variant="secondary"
        disabled={list.pageNumber + 1 >= pageCount}
        onClick={() => list.goToPage(list.pageNumber + 1)}
      >
        {t('stories.nextPage')}
      </Button>
    </nav>
  );
}

/** useOpenRecord's result, passed down once. */
type RowOpening = ReturnType<typeof useOpenRecord>;

/**
 * What goes under the filters: a refusal, an error, grey rows while the first page loads, the
 * results or "no stories match".
 *
 * @returns the results part
 */
function StoryListResults({ list, opening }: { list: StoryList; opening: RowOpening }) {
  const { t } = useTranslation('staff');
  if (list.failure === 'not_allowed')
    return <p className="m-0 text-ink-muted">{t('stories.notAllowed')}</p>;
  if (list.failure !== null) return <Notice tone="error">{t('stories.loadFailed')}</Notice>;
  if (list.page === null) return <PlaceholderRows />;
  return (
    <section aria-labelledby="stories-results-heading" className="flex flex-col gap-3">
      <h2 id="stories-results-heading" className="sr-only">
        {t('stories.resultsHeading')}
      </h2>
      <p role="status" className="m-0 type-body text-ink-muted">
        {t('stories.found', { count: list.page.total })}
      </p>
      {list.page.stories.length === 0 ? (
        <p className="m-0 text-ink-muted">{t('stories.noneMatch')}</p>
      ) : (
        <StaffStoryResults
          stories={list.page.stories}
          openId={opening.openId}
          onOpen={opening.openRecord}
        />
      )}
      <PageButtons list={list} />
      <p className="m-0 type-body text-ink-muted">{t('stories.listNote')}</p>
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the Stories screen
 */
export function StaffStoriesPage() {
  const { t } = useTranslation('staff');
  const list = useStaffStories();
  const opening = useOpenRecord();
  // The open story, if it is on this page of the list; a stale ID in the address shows no panel.
  const openStory = list.page?.stories.find((story) => story.id === opening.openId) ?? null;

  /** Closes the panel and puts the focus back on the row it came from. */
  function closePanel() {
    if (openStory !== null) focusRecordRow('story', openStory.id);
    opening.closeRecord();
  }

  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-8">
      <title>{t('stories.documentTitle')}</title>
      <div className="flex max-w-[760px] flex-col gap-2">
        <Eyebrow>{t('stories.eyebrow')}</Eyebrow>
        <h1 className="m-0 type-title text-ink-heading">{t('stories.heading')}</h1>
        <p className="m-0 text-ink-muted">{t('stories.intro')}</p>
        <div className="flex flex-wrap gap-2">
          <InfoPill tone="plum">{t('stories.oneOwnerPill')}</InfoPill>
          <InfoPill tone="neutral">{t('stories.auditPill')}</InfoPill>
        </div>
      </div>
      <StaffStoryFiltersBar filters={list.filters} setFilters={list.setFilters} />
      <div className="flex flex-col gap-6 xl:flex-row xl:items-start">
        <div className="min-w-0 flex-1">
          <StoryListResults list={list} opening={opening} />
        </div>
        {openStory !== null && <StaffStoryPanel story={openStory} onClose={closePanel} />}
      </div>
    </PageContainer>
  );
}
