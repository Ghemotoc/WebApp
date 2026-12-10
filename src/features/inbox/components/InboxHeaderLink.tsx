/**
 * InboxHeaderLink: the quiet "Inbox" button in the member's top bar, with one count for
 * everything new (NEWLOOK-9a part 2; board A01's bar: `a.btn.btn-quiet` "Inbox" with a
 * raspberry `.ct` count after the word). It replaces the two round icon links of CALM-2, the
 * chats link and the bell.
 *
 * The count adds the chats with an unread message and the unread notes, capped at "9+" like every
 * badge (countBadgeText). The link's name says the same in words ("Inbox, 3 new"), so the count
 * itself is hidden from screen readers.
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

/** The link's name, which always says what the count shows ("Inbox, 9+ new"). */
const linkNameKeys = {
  none: 'nav.inbox',
  some: 'nav.inboxUnread',
  many: 'nav.inboxManyUnread',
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
      className={buttonClassName({ variant: 'secondary', size: 'md' }, 'gap-2 no-underline')}
    >
      {t('nav.inbox')}
      {shownCount !== '' && (
        <span
          aria-hidden="true"
          data-count-badge
          className="inline-flex h-5 min-w-5 items-center justify-center rounded-field bg-primary px-1 type-kicker font-semibold text-on-primary tabular-nums"
        >
          {shownCount}
        </span>
      )}
    </NavLink>
  );
}
