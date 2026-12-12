/**
 * ForwardToInbox: the old Messages and Notifications addresses, forwarded into the Inbox
 * (NEWLOOK-9a; boards E11 to E17, approved by Robert, 10 Dec 2026, 22:07 UTC: "combine the inbox
 * and notifications as one").
 *
 * /messages opens the Inbox on Messages, /messages/:handle opens that chat in the panel and
 * /notifications opens the Inbox on Notes. Emails, the database's links (notify() and the
 * message emails) and old bookmarks keep working that way. A story link being sent (?share=,
 * GAPS-7a) rides along. The forward replaces the old address in the history, so Back doesn't
 * bounce.
 * Who shows it: the router, at /messages, /messages/:handle and /notifications. What it calls:
 * inboxHref and React Router's Navigate.
 */
import { Navigate, useParams, useSearchParams } from 'react-router';

import { sharedPathFrom, shareParameter } from '@/lib/storyLinks';

import { inboxHref } from '../lib/inboxItems';

/**
 * Renders the forward.
 *
 * @param props.to - which part of the Inbox the old address was: messages or notes
 * @returns a Navigate to the Inbox address
 */
export function ForwardToInbox({ to }: { to: 'messages' | 'notes' }) {
  const { handle } = useParams();
  const [query] = useSearchParams();
  const share = sharedPathFrom(query.get(shareParameter));
  const href = inboxHref({ filter: to, chat: handle ?? null, share });
  return <Navigate to={href} replace />;
}
