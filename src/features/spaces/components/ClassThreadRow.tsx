/**
 * ClassThreadRow: one thread in a class page's list (bundle BOOKS-8; board G03-Class, user
 * story 8.3: "Threads: pinned first; homework shows when it is due in bold").
 *
 * Who shows it: ClassThreads.
 * What it shows (NEWLOOK-10): the forum's own row (board F03, kit .thrw): the starter's circle,
 * the title, the meta line with Pinned and Locked in bold, then the homework's due moment in bold
 * ("Due today, 18:00", board G03), and the replies over how many are new at the right.
 * What it calls: ThreadRow, with the due moment as an extra state.
 */
import type { MetaFact } from '@/components/ui/MetaLine';
import type { ForumThreadSummary } from '@/features/forums/api/forumThreads';
import { ThreadRow } from '@/features/forums/components/ThreadRow';

import { dueMomentText } from '../lib/assignmentDue';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/** What one row needs. */
export interface ClassThreadRowProps {
  forumSlug: string;
  thread: ForumThreadSummary;
  /** The homework's due moment (ISO) while it is open, otherwise null. */
  dueAt: string | null;
}

/**
 * Renders the row.
 *
 * @returns one list item
 */
export function ClassThreadRow({ forumSlug, thread, dueAt }: ClassThreadRowProps) {
  const { t, i18n } = useSpacesTranslation();
  // The due moment is bold, after Pinned and Locked (MUST-1d, board G03).
  const dueStates: MetaFact[] =
    dueAt === null
      ? []
      : [{ text: t('classPage.due', { day: dueMomentText(dueAt, i18n.language) }), kind: 'state' }];
  return <ThreadRow forumSlug={forumSlug} thread={thread} extraStates={dueStates} />;
}
