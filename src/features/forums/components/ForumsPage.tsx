/**
 * ForumsPage: Together, the forum index, screen 5.1 (bundle FORUMS-1, part a; story S1-E8-01;
 * board F01 of the website new look, NEWLOOK-9b).
 *
 * Who shows it: the router, at /forums; the top bar's "Together" link leads here. Anyone can read
 * it, signed out included.
 * What it shows, as board F01 draws it (kit .hm, .ptop, .fosrch):
 * - the small capital line "1,762 threads · 11 forums", "Together" in 48/52, the lead, then New
 *   thread (the page's one main button, with the plus) and Mark all as read (quiet, with a tick;
 *   signed in only; S1-E8-04);
 * - the search field (at most 720 px wide; ForumSearchForm, S1-E8-10);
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
 * What it calls: useForumIndex → forum_index(); lib/forumTree.ts puts it in order;
 * MarkReadButton, NewThreadLink, NewForYou, TogetherPrompt, SpacesCard and ForumRulesCard.
 */
import { Fragment } from 'react';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { SpacesCard } from '@/features/spaces/components/SpacesCard';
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
import { NewThreadLink } from './NewThreadLink';
import { TogetherPrompt } from './TogetherPrompt';

/**
 * The small capital line: every thread, then the forums (not categories, not subforums).
 *
 * @returns "1,762 threads · 11 forums"
 */
function useCountLine(entries: ForumEntry[] | null): string {
  const { t } = useForumsTranslation();
  const forums = entries ?? [];
  // Categories hold no threads, so the sum counts every forum and subforum once.
  const threadCount = forums.reduce((total, entry) => total + entry.threadCount, 0);
  const forumCount = forums.filter((entry) => entry.level === 1).length;
  return `${t('eyebrow', { count: threadCount })} · ${t('forumCount', { count: forumCount })}`;
}

/** The heading block: the count line, the title, the lead and the two buttons (kit .ptop-l). */
function ForumsHeader({ entries }: { entries: ForumEntry[] | null }) {
  const { t } = useForumsTranslation();
  const countLine = useCountLine(entries);
  const searchTitle = useSearchTitle(t('title'), 'forums');
  return (
    <header className="flex flex-col items-start gap-3">
      {/* The line waits for the index, so it never reads "0 threads" for a moment. Its room is
          kept meanwhile, so the title below doesn't move down when it comes (SPEED-2). */}
      {entries === null ? (
        <div aria-hidden="true" className="h-4" />
      ) : (
        <p className="eyebrow m-0">{countLine}</p>
      )}
      {/* SEO-FIX-4: the tab's title, as the server writes it for /forums. */}
      <title>{searchTitle}</title>
      {/* One step smaller on the smallest phones, where the Swedish word is wider than the screen. */}
      <h1 className="m-0 type-display max-[340px]:type-title">{t('title')}</h1>
      <p className="m-0 type-lead">{t('intro')}</p>
      <div className="mt-1 flex flex-wrap items-center gap-3">
        <NewThreadLink />
        <MarkReadButton forumSlug={null} />
      </div>
    </header>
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
    <PageContainer className="pt-10 pb-12">
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          <ForumsHeader entries={entries} />
          <div className="max-w-[720px]">
            <ForumSearchForm />
          </div>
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
