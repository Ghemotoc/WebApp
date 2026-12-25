/**
 * InboxHeaderLink: the quiet "Inbox" button in the member's top bar, with one count for
 * everything new (NEWLOOK-9a part 2; board A01's bar: `a.btn.btn-quiet` "Inbox" with a
 * raspberry `.ct` count after the word). It replaces the two round icon links of CALM-2, the
 * chats link and the bell.
 *
 * The count adds the chats with an unread message and the unread notes, capped at "9+" like every
 * badge (countBadgeText). The link's name says the exact number in words ("Inbox, 23 new"), so
 * the count itself is hidden from screen readers and drawn from a data attribute.
 * Who shows it: AppLayout's wide top bar and PhoneHeader, only while signed in.
 * Where it goes: /inbox. What it calls: useUnreadMessageCount and useUnreadNotificationCount
 * (each refreshes every minute and on focus).
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { badgeLinkName, formatBadgeCount } from '@/components/ui/countBadgeText';
import { useUnreadMessageCount } from '@/features/messages/hooks/useUnreadMessageCount';
import { useUnreadNotificationCount } from '@/features/notifications/hooks/useUnreadNotificationCount';

/** The link's name, which always says how many are new ("Inbox, 23 new"). */
const linkNameKeys = {
  none: 'nav.inbox',
  some: 'nav.inboxUnread',
};

/**
 * Renders the button.
 *
 * @returns the quiet Inbox link with its count, or nothing while signed out
 */
export function InboxHeaderLink() {
  const { t } = useTranslation();
  const messages = useUnreadMessageCount();
  const notes = useUnreadNotificationCount();
  // Step 1: visitors have no Inbox.
  if (!messages.isSignedIn) return null;
  // Step 2: one count for chats and notes together, as the board's single "3".
  const unreadCount = messages.unreadCount + notes.unreadCount;
  const shownCount = formatBadgeCount(unreadCount);
  return (
    <NavLink
      to="/inbox"
      aria-label={badgeLinkName(t, linkNameKeys, unreadCount)}
      // On a phone the word sits closer to the edges, so "Réception" and its number stay beside
      // the account button (S1-E18-37).
      className={buttonClassName(
        { variant: 'secondary', size: 'md' },
        'gap-2 no-underline max-[599px]:gap-1 max-[599px]:px-3',
      )}
    >
      {t('nav.inbox')}
      {/* The count is drawn by CSS from data-glyph, so it is no text node: axe's
          label-content-name-mismatch reads only "Inbox" as the visible words, and the name
          ("Inbox, 3 new") starts with them (WCAG 2.5.3). tracking-normal: the kicker style's wide
          letter-spacing also follows the last figure, which pushed the number left of centre. */}
      {shownCount !== '' && (
        <span
          aria-hidden="true"
          data-count-badge
          data-glyph={shownCount}
          className="inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-plum-to px-1 type-kicker tracking-normal text-on-plum before:content-[attr(data-glyph)]"
        />
      )}
    </NavLink>
  );
}
