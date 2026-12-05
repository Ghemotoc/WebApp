/**
 * HomeGreeting: the page's one h1 on Home for a signed-in member (NEWLOOK-3, board A01 of the
 * website new look: "Evening, Lia. 5 people answered." in Literata 48/52).
 *
 * The greeting follows the hour on this device (morning before noon, afternoon before six, then
 * evening), then the member's pen name, else the username. When people commented on the member's
 * chapters this week, the second sentence says how many answered; a quiet week leaves it out, so
 * the heading never shows a zero.
 * Who shows it: MemberHomePage. What it calls: useMyNames (the names), useNotifications and
 * lib/heroActivity.ts (the week's comments), lib/greeting.ts (the part of the day).
 */
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { displayName } from '@/features/account/lib/nameRules';
import { useNotifications } from '@/features/notifications/hooks/useNotifications';

import { partOfDay } from '../lib/greeting';
import { heroActivity } from '../lib/heroActivity';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the heading.
 *
 * @param props.now - the page's one "now", so the greeting and the week agree
 * @returns the h1
 */
export function HomeGreeting({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const { names } = useMyNames();
  const { notifications } = useNotifications();
  // Step 1: the part of the day picks the greeting's words.
  const part = partOfDay(now);
  const name = names === null ? null : displayName(names.handle, names.penName);
  const greeting =
    name === null ? t(`hub.home.greeting.${part}NoName`) : t(`hub.home.greeting.${part}`, { name });
  // Step 2: how many people answered this week; nothing is said about a quiet week.
  const answered = heroActivity(notifications, now).comments;
  return (
    <h1 id="home-heading" className="m-0 type-title break-words text-ink-heading lg:type-display">
      {greeting}
      {answered > 0 && <> {t('hub.home.greeting.answered', { count: answered })}</>}
    </h1>
  );
}
