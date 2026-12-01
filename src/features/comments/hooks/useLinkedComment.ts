/**
 * useLinkedComment: opens the comment a link asked for, such as a notification's
 * "#comment-<id>" (E11, board E11-Notifications, user story 4.1).
 *
 * The address is read once, when the comments open. While the comment isn't among those shown,
 * "Show more comments" is asked for again, up to ten pages; once its element is on the page, it
 * is brought to the middle of the screen and takes the focus, so a screen reader starts reading
 * there. When the comment can't be found (it was deleted, or is further than ten pages), the
 * comments heading is brought into view instead. Nothing happens for any other address.
 * Who calls it: components/CommentsSection.tsx. What it calls: src/lib/comment-link.ts.
 */
import { useEffect, useRef, useState } from 'react';

import { commentElementId, commentIdFromHash } from '@/lib/comment-link';

/** How many more pages of 20 to ask for before giving up. */
const mostPagesToLoad = 10;

/** What the hook needs from the list of comments. */
export interface LinkedCommentList {
  /** True once the first page has arrived. */
  isLoaded: boolean;
  /** How many comments are shown, so the hook looks again after each page. */
  shownCount: number;
  hasMore: boolean;
  isLoadingMore: boolean;
  showMore: () => void;
}

/**
 * Brings an element to the middle of the screen and gives it the focus.
 *
 * @param element - the comment, or the heading
 */
function bringIntoView(element: HTMLElement) {
  element.scrollIntoView({ block: 'center' });
  element.focus({ preventScroll: true });
}

/**
 * Reads the link and, once the comment is shown, takes the reader to it.
 *
 * @param list - the comments as CommentsSection has them
 * @returns the comment the address asked for, or null
 */
export function useLinkedComment(list: LinkedCommentList): string | null {
  // Step 1: the comment the address asked for, read once.
  const [linkedId] = useState(() => commentIdFromHash(window.location.hash));
  const isDone = useRef(false);
  const pagesLoaded = useRef(0);
  const { isLoaded, shownCount, hasMore, isLoadingMore, showMore } = list;
  useEffect(() => {
    if (linkedId === null || isDone.current || !isLoaded || isLoadingMore) return;
    // Step 2: the comment (or reply) is on the page: go to it, one time only.
    const comment = document.getElementById(commentElementId(linkedId));
    if (comment !== null) {
      isDone.current = true;
      bringIntoView(comment);
      return;
    }
    // Step 3: it may be on a later page; ask for the next one, for a while.
    if (hasMore && pagesLoaded.current < mostPagesToLoad) {
      pagesLoaded.current += 1;
      showMore();
      return;
    }
    // Step 4: not found: the comments heading is the nearest place.
    isDone.current = true;
    const heading = document.getElementById('comments-heading');
    if (heading !== null) heading.scrollIntoView({ block: 'start' });
  }, [linkedId, isLoaded, shownCount, hasMore, isLoadingMore, showMore]);
  return linkedId;
}
