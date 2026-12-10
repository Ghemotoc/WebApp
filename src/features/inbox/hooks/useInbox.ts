/**
 * useInbox: every row of the Inbox and the numbers on its filter buttons (NEWLOOK-9a; board E11).
 *
 * It reads what Messages and Notifications already read (the chats list and the notifications
 * list, with their own refresh timings), then merges them in lib/inboxItems.ts. Nothing new is
 * stored or asked of the database.
 * Who calls it: InboxPage. What it calls: useConversations (messages) and useNotifications
 * (notifications).
 */
import { useConversations } from '@/features/messages/hooks/useMessages';
import { useNotifications } from '@/features/notifications/hooks/useNotifications';

import { inboxCounts, inboxItemsFrom, type InboxCounts, type InboxItem } from '../lib/inboxItems';

/** What the Inbox page needs from the two lists. */
export interface InboxState {
  items: InboxItem[];
  counts: InboxCounts;
  /** True once both lists have arrived (or failed), so the page can stop waiting. */
  isLoaded: boolean;
  /** True when either list couldn't be read. */
  loadFailed: boolean;
  /** Older notifications wait behind "Show older notes". */
  hasMoreNotes: boolean;
  isLoadingMoreNotes: boolean;
  loadMoreNotes: () => void;
}

/**
 * Reads and merges the chats and the notifications.
 *
 * @returns the rows, the counts and the loading states
 */
export function useInbox(): InboxState {
  const chats = useConversations();
  const notes = useNotifications();
  // Step 1: merge whatever has arrived; a list still on its way counts as empty for now.
  const items = inboxItemsFrom(chats.data ?? [], notes.notifications);
  // Step 2: the notes button counts every notification, the rest count the rows.
  const notesTotal = notes.counts?.all ?? notes.notifications.length;
  return {
    items,
    counts: inboxCounts(items, notesTotal),
    isLoaded: (chats.isSuccess || chats.isError) && (notes.isLoaded || notes.loadFailed),
    loadFailed: chats.isError || notes.loadFailed,
    hasMoreNotes: notes.hasMore,
    isLoadingMoreNotes: notes.isLoadingMore,
    loadMoreNotes: notes.loadMore,
  };
}
