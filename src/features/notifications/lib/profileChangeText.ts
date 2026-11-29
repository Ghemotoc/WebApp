/**
 * What a "profile_changed_by_staff" notification says (bundle ADMIN-EDIT; Robert, 28 Nov 2026:
 * staff may change a member's username, pen name, bio, avatar, country and language, each with a
 * reason and a notice to the member).
 *
 * The row says which detail changed and quotes why; like a staff change to a story (S1-E11-08) it
 * never names the staff member. It leads to Settings, where the member can see the detail and,
 * within the usual rules, change it again.
 * Who calls it: notificationText.ts, through its table of kinds with words of their own. The words
 * live in the notifications locale files (CLAUDE.md rule 4).
 */
import type { TFunction } from 'i18next';

import type { AppNotification } from '../api/notifications';

import type { NotificationText } from './notificationText';

/**
 * The words of a profile_changed_by_staff row.
 *
 * @param t - the notifications translation function
 * @param notification - the row, with the change in profileChange
 * @returns the row's words, the reason as its quote and the link to Settings
 */
export function profileChangeText(t: TFunction, notification: AppNotification): NotificationText {
  const change = notification.profileChange;
  // Step 1: the detail's name in the reader's language ("the username"); a row whose change
  // record is gone still says something true.
  const detail =
    change === null
      ? t('profileChangeDetails.account')
      : t(`profileChangeDetails.${change.detail}`);
  return {
    who: t('who.moderationTeam'),
    what: t('what.staffChangedProfile', { detail }),
    // Step 2: the reason staff wrote, word for word (the member is owed the why).
    quote: change?.reason ?? null,
    grouped: null,
    actionLabel: t('actions.openSettings'),
    href: '/settings',
  };
}
