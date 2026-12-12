/**
 * ThreadSidePanel: "This thread" with its numbers and how votes work, then "Something wrong?"
 * (bundle FORUMS-1, part b; S1-E8-02; NEWLOOK-9b, board F05's side column).
 *
 * The numbers are Replies, Views, Writers taking part and Last reply, as label and value rows with
 * a fine line between them (DoD). Views is a total only, never who opened the thread (GAPS-16d).
 * Board F05 puts how votes work under the numbers in the meta type (GAPS-16c: downvotes are
 * private, Q22); Follow thread moved under the title (ThreadHeader). Both boxes are the outlined
 * boxes of the side column.
 * Who uses it: ThreadPage.
 */
import { LabelRows } from '@/components/ui/LabelRows';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import type { ForumThreadHeader } from '../api/forumThreads';
import { useForumsTranslation } from '../registerForumsTranslations';

/** The outlined box both sections share (the kit's `lbox`). */
const box = 'flex flex-col gap-3 rounded-card border border-hairline p-6';

/**
 * Renders the column.
 *
 * @param props.thread - the thread's heading and numbers
 * @returns the two boxes
 */
export function ThreadSidePanel({ thread }: { thread: ForumThreadHeader }) {
  const { t, i18n } = useForumsTranslation();
  const format = new Intl.NumberFormat(i18n.language);
  return (
    <aside aria-label={t('thread.facts.title')} className="flex flex-col gap-5">
      <section className={box}>
        <h2 className="m-0 type-subheading">{t('thread.facts.title')}</h2>
        <LabelRows
          rows={[
            { label: t('thread.facts.replies'), value: format.format(thread.replyCount) },
            { label: t('thread.facts.views'), value: format.format(thread.viewCount) },
            { label: t('thread.facts.writers'), value: format.format(thread.writerCount) },
            {
              label: t('thread.facts.lastReply'),
              value: timeAgo(thread.lastPostAt, i18n.language),
            },
          ]}
        />
        <p className="m-0 type-meta text-ink-muted">{t('votes.help.text')}</p>
      </section>
      <section className={box}>
        <h2 className="m-0 type-subheading">{t('thread.help.title')}</h2>
        <p className="m-0 type-body">{t('thread.help.text')}</p>
      </section>
    </aside>
  );
}
