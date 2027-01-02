/**
 * useThreadDraft: keeps a new thread's title and first post on this device until it is posted
 * (bundle BOOKS-7, board F04, user story 7.4: "A draft is kept on this device until it is
 * posted").
 *
 * The draft lives in the browser's localStorage under one key per person and forum, so it belongs to
 * its writer, who finds the words again after closing the tab. It never leaves the device: nothing is
 * sent to the database until "Post the thread". Storage can be missing or blocked (a private window,
 * cleared site data); every read and write is wrapped, and the form then works without a draft.
 * Who calls it: NewThreadForm. What it calls: useSession and window.localStorage.
 */
import { useEffect, useState } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';

/** What a draft holds. */
export interface ThreadDraft {
  title: string;
  body: string;
}

/** The storage key for one person's draft in one forum. */
function draftKey(userId: string, forumSlug: string): string {
  return `forum-thread-draft:${userId}:${forumSlug}`;
}

/**
 * The stored text of a person's draft. A draft from before drafts had a writer (2 January 2027) is
 * removed, because nobody can know whose it is.
 *
 * @returns the text, or null when there is none
 * Errors: throws when storage is blocked; readThreadDraft() catches it.
 */
function storedDraft(userId: string, forumSlug: string): string | null {
  window.localStorage.removeItem(`forum-thread-draft:${forumSlug}`);
  return window.localStorage.getItem(draftKey(userId, forumSlug));
}

/**
 * Reads a stored draft, or null when there is none or storage can't be read.
 *
 * @param userId - the person who writes
 * @param forumSlug - the forum the thread goes in
 * @returns the draft, or null
 */
export function readThreadDraft(userId: string, forumSlug: string): ThreadDraft | null {
  try {
    const stored = storedDraft(userId, forumSlug);
    if (stored === null) return null;
    const parsed: unknown = JSON.parse(stored);
    if (typeof parsed !== 'object' || parsed === null) return null;
    const draft = parsed as Partial<ThreadDraft>;
    return { title: String(draft.title ?? ''), body: String(draft.body ?? '') };
  } catch {
    // Storage blocked or the value unreadable: start empty.
    return null;
  }
}

/**
 * Stores the draft, or forgets it when both fields are empty.
 *
 * @param userId - the person who writes
 * @param forumSlug - the forum the thread goes in
 * @param draft - what is typed now
 */
export function writeThreadDraft(userId: string, forumSlug: string, draft: ThreadDraft): void {
  try {
    const isEmpty = draft.title.trim() === '' && draft.body.trim() === '';
    if (isEmpty) window.localStorage.removeItem(draftKey(userId, forumSlug));
    else window.localStorage.setItem(draftKey(userId, forumSlug), JSON.stringify(draft));
  } catch {
    // Storage blocked: the words stay in the form for this visit only.
  }
}

/**
 * Holds the title and the post, starting from the stored draft, and stores each change.
 *
 * @param forumSlug - the forum the thread goes in ('' while none is picked: nothing is stored)
 * @param initialBody - words to start the post with when there is no draft (a chapter passage)
 * @returns the title and body with their setters, and forget() for after posting or leaving
 */
export function useThreadDraft(forumSlug: string, initialBody: string) {
  // The writer is the person who opened the form. Its pages draw a new form for another person.
  const session = useSession();
  const [userId] = useState(session.userId);
  // Without a person or a forum there is nowhere to keep it.
  const canKeep = userId !== null && forumSlug !== '';
  const [draft, setDraft] = useState<ThreadDraft>(() => {
    const stored = canKeep ? readThreadDraft(userId, forumSlug) : null;
    return stored ?? { title: '', body: initialBody };
  });
  // Every change is stored under the forum picked now.
  useEffect(() => {
    if (canKeep) writeThreadDraft(userId, forumSlug, draft);
  }, [canKeep, userId, forumSlug, draft]);
  return {
    title: draft.title,
    body: draft.body,
    setTitle: (title: string) => setDraft((current) => ({ ...current, title })),
    setBody: (body: string) => setDraft((current) => ({ ...current, body })),
    forget: () => {
      if (canKeep) writeThreadDraft(userId, forumSlug, { title: '', body: '' });
    },
  };
}
