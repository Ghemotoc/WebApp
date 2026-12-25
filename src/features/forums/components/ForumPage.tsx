/**
 * ForumPage: one forum or subforum, at /forums/:forumSlug (bundle FORUMS-1, part a; S1-E8-01;
 * board F03 of the website new look, NEWLOOK-9b).
 *
 * Who shows it: the router; the forum names on Together link here. Anyone can read it.
 * What it shows, as board F03 draws it (kit .hm, .ptop-l, .fogrp):
 * - the breadcrumb (Together › category › forum), the small capital line "Writing craft · 312
 *   threads · 4.1k posts", the name in 48/52, the forum's line as the lead, then New thread (the
 *   one main button, the forum already picked; Log in to post signed out) and Mark as read
 *   (quiet, with a tick; signed in only; S1-E8-04);
 * - "Subforums 2" with the same rows as Together (ForumRow);
 * - the threads (ThreadList, S1-E8-02), pinned first;
 * - from 1200 px a 400 px side column with "Before posting here" (the forum's posting hint, or
 *   the general reminder) and the box ad; under 1200 px a banner after the threads.
 * A category's address shows its forums the same way, with no threads: they live in the forums.
 * A space's forum (FORUMS-2a, S1-E8-06) moves to the space's page, /spaces/<name>.
 * What it calls: useForumIndex (the same read as Together, so moving between them is instant);
 * lib/forumTree.ts finds the forum, its path and its children; useForumPostingRules for the hint;
 * ForumBreadcrumb, ForumRow, ThreadList, NewThreadLink, MarkReadButton and PageAdSlot.
 */
import { Link, Navigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import type { ForumEntry } from '../api/forumIndex';
import { useForumIndex } from '../hooks/useForumIndex';
import { useForumPostingRules } from '../hooks/useForumPostingRules';
import { childrenOf, forumPath } from '../lib/forumTree';
import { spaceSlugOfForum } from '../lib/spaceForums';
import { useForumsTranslation } from '../registerForumsTranslations';

import { ForumBreadcrumb } from './ForumBreadcrumb';
import { ForumRow } from './ForumRow';
import { MarkReadButton } from './MarkReadButton';
import { NewThreadLink } from './NewThreadLink';
import { ThreadList } from './ThreadList';

/**
 * The small capital line: the category, then the forum's threads and posts.
 *
 * @returns "Writing craft · 312 threads · 4.1k posts"
 */
function useForumCountLine(forum: ForumEntry, category: ForumEntry | undefined): string {
  const { t, i18n } = useForumsTranslation();
  // Locale-aware short numbers, as on Together's rows (DoD: locale-aware numbers).
  const format = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  const threads = t('threadCount', {
    count: forum.threadCount,
    formatted: format.format(forum.threadCount),
  });
  const posts = t('postCount', {
    count: forum.postCount,
    formatted: format.format(forum.postCount),
  });
  return [category?.name, threads, posts].filter((part) => part !== undefined).join(' · ');
}

/** The heading block: the breadcrumb, the count line, the name, the lead and the two buttons. */
function ForumHeader({ path, forum }: { path: ForumEntry[]; forum: ForumEntry }) {
  // A forum's line names its category; a category's own page has none.
  const category = path.length > 1 ? path[0] : undefined;
  const countLine = useForumCountLine(forum, category);
  // A category holds forums, not threads, so New thread opens the forum picker there.
  const newThreadAddress = forum.level > 0 ? `/forums/${forum.slug}/new` : '/forums/new';
  return (
    <header className="flex flex-col items-start gap-3">
      <ForumBreadcrumb path={path} />
      <p className="eyebrow m-0">{countLine}</p>
      {/* 34 px under 1024 px, and a long word may break: "Schreibhandwerk" (S1-E18-37). */}
      <h1 className="m-0 max-w-full type-title wrap-break-word min-[1024px]:type-display">
        {forum.name}
      </h1>
      {forum.description !== '' && <p className="m-0 type-lead">{forum.description}</p>}
      <div className="mt-1 flex flex-wrap items-center gap-3">
        <NewThreadLink to={newThreadAddress} />
        <MarkReadButton forumSlug={forum.slug} forumName={forum.name} />
      </div>
    </header>
  );
}

/**
 * "Subforums 2" and their rows, as Together draws a category (kit .fogrp).
 *
 * @returns the section, or nothing when there are none
 */
function ForumChildren({ entries, forum }: { entries: ForumEntry[]; forum: ForumEntry }) {
  const { t } = useForumsTranslation();
  const children = childrenOf(entries, forum.id);
  if (children.length === 0) return null;
  return (
    <section aria-labelledby="forum-children-heading" className="flex flex-col gap-3">
      <h2 id="forum-children-heading" className="m-0 type-heading">
        {t('forum.inside')}
        <span className="ml-3 type-meta">{children.length}</span>
      </h2>
      <ul className="m-0 list-none border-t border-hairline p-0">
        {children.map((child) => (
          <ForumRow key={child.id} forum={child} subforums={childrenOf(entries, child.id)} />
        ))}
      </ul>
    </section>
  );
}

/**
 * "Before posting here": the forum's own hint when staff wrote one, or the general reminder, and
 * the link to the community guidelines (kit .lbox).
 *
 * @returns the box
 */
function BeforePostingHere({ forumSlug }: { forumSlug: string }) {
  const { t } = useForumsTranslation();
  const rules = useForumPostingRules(forumSlug);
  return (
    <section
      aria-labelledby="forum-before-posting-heading"
      className="flex flex-col rounded-card border border-hairline p-6"
    >
      <h2 id="forum-before-posting-heading" className="m-0 type-subheading">
        {t('forum.beforePosting')}
      </h2>
      <p className="m-0 mt-3 type-body">{rules.hint !== '' ? rules.hint : t('beforePost.text')}</p>
      <p className="m-0 mt-3">
        <Link to="/legal/guidelines" className="type-label text-link underline">
          {t('rules.guidelines')}
        </Link>
      </p>
    </section>
  );
}

/**
 * One forum, once the index has loaded and the address names a live forum.
 *
 * @returns the heading, the subforums, the threads and the side column
 */
function ForumContent({ entries, path }: { entries: ForumEntry[]; path: ForumEntry[] }) {
  const { t } = useForumsTranslation();
  const forum = path.at(-1);
  if (forum === undefined) return <PagePlaceholder shape="people" isInsidePage />;
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">
        <ForumHeader path={path} forum={forum} />
        <ForumChildren entries={entries} forum={forum} />
        {forum.level > 0 && <ThreadList forumSlug={forum.slug} canStart={false} />}
        {forum.level === 0 && (
          <p className="m-0 type-body text-ink-muted">{t('list.categoryNote')}</p>
        )}
        {/* Tablets and phones: a banner after the threads (board F03). */}
        <PageAdSlot
          pageKey="forum"
          position={2}
          isSpaceReserved={false}
          className="flex justify-center min-[1200px]:hidden"
        />
      </div>
      <aside className="flex min-w-0 flex-col gap-5">
        {forum.level > 0 && <BeforePostingHere forumSlug={forum.slug} />}
        {/* Computers: the box ad at the foot of the side column (board F03). */}
        <PageAdSlot
          pageKey="forum"
          position={1}
          isSpaceReserved={false}
          className="hidden min-[1200px]:block"
        />
      </aside>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the forum, a "not found" note with the way back, or a load error
 */
export function ForumPage() {
  const { t } = useForumsTranslation();
  const { forumSlug = '' } = useParams();
  const { entries, loadFailed } = useForumIndex();
  const path = entries === null ? [] : forumPath(entries, forumSlug);
  // A space's forum has no page of its own: its threads show on the space's page (S1-E8-06).
  const spaceSlug = spaceSlugOfForum(forumSlug);
  if (spaceSlug !== null) return <Navigate to={`/spaces/${spaceSlug}`} replace />;
  return (
    <PageContainer className="flex flex-col gap-6 pt-10 pb-12">
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {entries !== null && path.length === 0 && (
        <div className="flex flex-col items-start gap-3">
          <h1 className="m-0 type-title font-bold">{t('forum.notFound')}</h1>
          <Link to="/forums" className="inline-flex min-h-6 items-center text-link underline">
            {t('forum.back')}
          </Link>
        </div>
      )}
      {entries !== null && path.length > 0 && <ForumContent entries={entries} path={path} />}
    </PageContainer>
  );
}
