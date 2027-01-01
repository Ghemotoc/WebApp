/**
 * ForumsPage: Together, the forum index, screen 5.1 (bundle FORUMS-1, part a; story S1-E8-01;
 * board F01 of the website new look, NEWLOOK-9b).
 *
 * Who shows it: the router, at /forums; the top bar's "Together" link leads here. Anyone can read
 * it, signed out included.
 * What it shows, as board F01 draws it (kit .hm, .ptop, .fosrch):
 * - the shared page header (S1-E20-01, board R2-TogetherSmall): "Together", the line, the search
 *   field (at most 560 px wide; ForumSearchForm, S1-E8-10), and at the right Start a thread (the
 *   page's one main button, with the plus) above Mark as read (quiet, with a tick; signed in only;
 *   S1-E8-04). No label above the title and no counts there;
 * - each category (ForumCategorySection) in the order of Q45, the wide ad after the first
 *   (S1-E12-01), and the line that threads never close on their own (S1-E8-01, third criterion;
 *   not on the board, kept because the story asks for it, docs/board-fixes.md);
 * - from 1200 px a 400 px side column 48 px away: New for you (the lilac box), the prompt of the
 *   week (the yellow box), Spaces, Forum rules in short and the box ad, 20 px apart.
 * Under 1200 px one column, in the board's phone order: search, New for you, the forums, then
 * the prompt, spaces, rules and ad. New for you is drawn in each place and only one shows at a
 * width (the other is display:none, so screen readers meet it once).
 * The dots are gone (Robert, 4 Dec 2026, 13:32 UTC: new things are words), so the legend that
 * explained them is too.
 * What it calls: PageHeader; useForumIndex → forum_index(); lib/forumTree.ts puts it in order;
 * MarkReadButton, NewThreadLink, NewForYou, TogetherPrompt, SpacesCard and ForumRulesCard.
 */
import { Fragment } from 'react';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageHeader } from '@/components/ui/PageHeader';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { SpacesCard } from '@/features/spaces/components/SpacesCard';
import { useSearchTitle } from '@/lib/useSearchTitle';

import { useForumIndex } from '../hooks/useForumIndex';
import { buildForumTree, type ForumCategory } from '../lib/forumTree';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumCategorySection } from './ForumCategorySection';
import { ForumRulesCard } from './ForumRulesCard';
import { ForumSearchForm } from './ForumSearchForm';
import { MarkReadButton } from './MarkReadButton';
import { NewForYou } from './NewForYou';
import { NewThreadLink } from './NewThreadLink';
import { TogetherPrompt } from './TogetherPrompt';

/**
 * The top of the page: the title, the line, the search, and at the right Start a thread (the one
 * main button) with Mark as read under it (S1-E20-01, board R2-TogetherSmall).
 *
 * @returns the header
 */
function ForumsHeader() {
  const { t } = useForumsTranslation();
  const searchTitle = useSearchTitle(t('title'), 'forums');
  return (
    <>
      {/* SEO-FIX-4: the tab's title, as the server writes it for /forums. */}
      <title>{searchTitle}</title>
      <PageHeader
        title={t('title')}
        line={t('intro')}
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
 * Renders the page.
 *
 * @returns Together
 */
export function ForumsPage() {
  const { entries, loadFailed } = useForumIndex();
  const groups = entries === null ? null : buildForumTree(entries);
  return (
    <PageContainer className="flex flex-col gap-10 pt-10 pb-12">
      <ForumsHeader />
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          {/* Phones and tablets: New for you sits between the search and the forums. */}
          <div className="flex flex-col min-[1200px]:hidden">
            <NewForYou />
          </div>
          <ForumCategories groups={groups} loadFailed={loadFailed} />
        </div>
        <aside className="flex min-w-0 flex-col gap-5">
          <div className="hidden flex-col min-[1200px]:flex">
            <NewForYou />
          </div>
          <TogetherPrompt now={new Date()} />
          <SpacesCard />
          <ForumRulesCard />
          <PageAdSlot pageKey="forums" position={2} isSpaceReserved={false} />
        </aside>
      </div>
    </PageContainer>
  );
}
