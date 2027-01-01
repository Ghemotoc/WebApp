/**
 * NewestThreads: "Newest threads" on Together while the community is young (story S1-E20-03,
 * design review of 31 Dec 2026): one row per thread, from every forum, newest first.
 *
 * Who shows it: TogetherSmall. What it calls: useNewestThreads, LinkRows and timeAgo.
 */
import { LinkRows, type LinkRow } from '@/components/ui/LinkRows';
import { Notice } from '@/components/ui/Notice';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import type { NewestThread } from '../api/forumNewest';
import { useNewestThreads } from '../hooks/useNewestThreads';
import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * The rows: the title, then "Introductions · inkwolf · 2 hours ago · 3 replies".
 *
 * @returns the rows LinkRows draws
 */
function useThreadRows(threads: NewestThread[]): LinkRow[] {
  const { t, i18n } = useForumsTranslation();
  return threads.map((thread) => {
    const parts = [thread.forumName, thread.writerName, timeAgo(thread.createdAt, i18n.language)];
    // A thread with no reply yet says nothing about replies, rather than "0 replies".
    if (thread.replyCount > 0) parts.push(t('list.replies', { count: thread.replyCount }));
    return {
      to: `/forums/${thread.forumSlug}/${thread.number}`,
      label: thread.title,
      line: parts.join(' · '),
    };
  });
}

/**
 * Renders the section.
 *
 * @returns the heading and the rows, "No conversations yet." or a failure notice
 */
export function NewestThreads() {
  const { t } = useForumsTranslation();
  const { threads, loadFailed } = useNewestThreads();
  const rows = useThreadRows(threads ?? []);
  return (
    <section aria-labelledby="newest-threads-heading" className="flex flex-col gap-3">
      <h2 id="newest-threads-heading" className="m-0 type-heading">
        {t('list.sort.newest')}
      </h2>
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {threads !== null && threads.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('together.noThreads')}</p>
      )}
      <LinkRows rows={rows} />
    </section>
  );
}
