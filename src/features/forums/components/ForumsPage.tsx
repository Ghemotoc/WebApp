/**
 * ForumsPage: Together, the forum index (stories S1-E8-01 and S1-E20-03; board F01 of the website
 * new look and board 22 of the design review of 31 Dec 2026).
 *
 * Who shows it: the router, at /forums; the top bar's "Together" link leads here. Anyone can read
 * it, signed out included.
 * What it shows:
 * - the shared page header: "Together", the line, the search field, and Start a thread with Mark
 *   as read under it (signed in only); busy only, also "1,762 threads in 11 forums";
 * - three ways to start (TogetherStarters), in every state;
 * - while young (no forum has five threads yet): Newest threads and the forum groups as short rows
 *   with their icons; the side column holds Spaces and Forum rules;
 * - in both: what is new since the last visit, when something is;
 * - once busy: the categories with counts and latest threads
 *   (ForumCategorySection), the wide ad after the first, and the side column with the prompt of the
 *   week, Spaces and Forum rules.
 * Under 1200 px one column: the cards, what is new, the forums, then the side boxes.
 * What it calls: useForumIndex → forum_index(), lib/forumTree.ts, and the parts named above.
 */
import { Fragment } from 'react';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageHeader } from '@/components/ui/PageHeader';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { SpacesCard } from '@/features/spaces/components/SpacesCard';
import { forumShowsCounts } from '@/lib/publicCounts';
import { useSearchTitle } from '@/lib/useSearchTitle';

import type { ForumEntry } from '../api/forumIndex';
import { useForumIndex } from '../hooks/useForumIndex';
import { buildForumTree, type ForumCategory } from '../lib/forumTree';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumCategorySection } from './ForumCategorySection';
import { ForumRulesCard } from './ForumRulesCard';
import { ForumSearchForm } from './ForumSearchForm';
import { MarkReadButton } from './MarkReadButton';
import { NewForYou } from './NewForYou';
import { NewestThreads } from './NewestThreads';
import { NewThreadLink } from './NewThreadLink';
import { SmallForumGroups } from './SmallForumGroups';
import { TogetherPrompt } from './TogetherPrompt';
import { TogetherStarters } from './TogetherStarters';

/**
 * The top of the page: the title, the line, the search, and at the right Start a thread (the one
 * main button) with Mark as read under it (S1-E20-01, board R2-TogetherSmall).
 *
 * @returns the header
 */
function ForumsHeader({ counts }: { counts: string | undefined }) {
  const { t } = useForumsTranslation();
  const searchTitle = useSearchTitle(t('title'), 'forums');
  return (
    <>
      {/* SEO-FIX-4: the tab's title, as the server writes it for /forums. */}
      <title>{searchTitle}</title>
      <PageHeader
        title={t('title')}
        line={t('intro')}
        facts={counts}
        action={
          <>
            <NewThreadLink />
            <MarkReadButton forumSlug={null} />
          </>
        }
      >
        <div className="max-w-[560px]">
          <ForumSearchForm />
        </div>
      </PageHeader>
    </>
  );
}

/**
 * The categories, or a note when there are none or they didn't load. While they load, grey rows as
 * tall as the window hold their place, so the cards and the footer below never show first and then
 * jump down (SPEED-2).
 */
function ForumCategories({
  groups,
  loadFailed,
}: {
  groups: ForumCategory[] | null;
  loadFailed: boolean;
}) {
  const { t } = useForumsTranslation();
  if (loadFailed) return <Notice tone="error">{t('loadFailed')}</Notice>;
  if (groups === null) {
    return (
      <div className="min-h-dvh">
        <PagePlaceholder shape="people" isInsidePage />
      </div>
    );
  }
  if (groups.length === 0) return <p className="m-0 type-body text-ink-muted">{t('empty')}</p>;
  return (
    <>
      {groups.map((group, index) => (
        <Fragment key={group.category.id}>
          <ForumCategorySection group={group} />
          {/* The wide ad sits after the first category, as on the board (S1-E12-01). */}
          {index === 0 && <PageAdSlot pageKey="forums" position={1} />}
        </Fragment>
      ))}
      <p className="m-0 type-meta">{t('neverClose')}</p>
    </>
  );
}

/**
 * The community's size, worked out from the index.
 *
 * @param entries - every category, forum and subforum, or null while loading
 * @returns whether any forum shows counts yet, and the totals the header says
 */
function communityOf(entries: ForumEntry[] | null) {
  const forums = (entries ?? []).filter((entry) => entry.level === 1);
  const threads = (entries ?? []).reduce((sum, entry) => sum + entry.threadCount, 0);
  // Busy once any forum has reached the five threads from which counts show (S1-E20-02).
  const isBusy = (entries ?? []).some((entry) => forumShowsCounts(entry.threadCount));
  return { isBusy, threads, forumCount: forums.length };
}

/**
 * The side column: what is new (when there is something), the prompt while busy, the spaces and the
 * rules (S1-E20-03).
 *
 * @returns the aside
 */
function ForumsSide({ isBusy }: { isBusy: boolean }) {
  return (
    <aside className="flex min-w-0 flex-col gap-5">
      {/* New posts since the last visit show in either state; with none, there is no box. */}
      <div className="hidden flex-col empty:hidden min-[1200px]:flex">
        <NewForYou />
      </div>
      {isBusy && <TogetherPrompt now={new Date()} />}
      <SpacesCard />
      <ForumRulesCard />
      <PageAdSlot pageKey="forums" position={2} isSpaceReserved={false} />
    </aside>
  );
}

/**
 * The main column: the three ways to start, then the forums the way the community's size asks.
 *
 * @returns the column
 */
function ForumsMain({
  entries,
  loadFailed,
  isBusy,
  threadCount,
}: {
  entries: ForumEntry[] | null;
  loadFailed: boolean;
  isBusy: boolean;
  threadCount: number;
}) {
  const groups = entries === null ? null : buildForumTree(entries);
  return (
    <div className="flex min-w-0 flex-col gap-10">
      {entries !== null && <TogetherStarters isFirst={threadCount === 0} />}
      {/* Phones and tablets: what is new sits between the cards and the forums. */}
      <div className="flex flex-col empty:hidden min-[1200px]:hidden">
        <NewForYou />
      </div>
      {!isBusy && groups !== null && !loadFailed && (
        <>
          <NewestThreads />
          <SmallForumGroups groups={groups} />
        </>
      )}
      {(isBusy || groups === null || loadFailed) && (
        <ForumCategories groups={groups} loadFailed={loadFailed} />
      )}
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns Together
 */
export function ForumsPage() {
  const { t, i18n } = useForumsTranslation();
  const { entries, loadFailed } = useForumIndex();
  const { isBusy, threads, forumCount } = communityOf(entries);
  const format = new Intl.NumberFormat(i18n.language);
  const counts = isBusy
    ? t('together.counts', {
        count: threads,
        threads: format.format(threads),
        forums: format.format(forumCount),
      })
    : undefined;
  return (
    <PageContainer className="flex flex-col gap-10 pt-10 pb-12">
      <ForumsHeader counts={counts} />
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <ForumsMain
          entries={entries}
          loadFailed={loadFailed}
          isBusy={isBusy}
          threadCount={threads}
        />
        <ForumsSide isBusy={isBusy} />
      </div>
    </PageContainer>
  );
}
