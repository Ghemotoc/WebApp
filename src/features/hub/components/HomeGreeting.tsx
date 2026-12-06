/**
 * HomeGreeting: the page's one h1 on Home for a signed-in member (NEWLOOK-3, board A01 of the
 * website new look: "Evening, Lia. 5 people answered." in Literata 48/52).
 *
 * The greeting follows the hour on this device (morning before noon, afternoon before six, then
 * evening), then the member's pen name, else the username. When people commented on the member's
 * chapters this week, the second sentence says how many answered; a quiet week leaves it out, so
 * the heading never shows a zero.
 * Special days (stories S1-E2-12 and S1-E2-13; Robert, 25 Oct 2026): all through the member's
 * birthday month it says "Happy birthday month, Lia!" and in the month they joined, from the
 * first anniversary on, "Happy <product> anniversary, Lia!" (the birthday month wins). These lived
 * in the Read page's meta line until NEWLOOK-4; board A04 has no greeting, so they moved here, to
 * the one greeting the new look draws (docs/board-fixes.md).
 * Who shows it: MemberHomePage. What it calls: useMyNames (the names), useMyGreeting (today's
 * special greeting), useNotifications and lib/heroActivity.ts (the week's comments),
 * lib/greeting.ts (the part of the day).
 */
import { brand } from '@/config/brand';
import { useMyGreeting } from '@/features/account/hooks/useMyGreeting';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { displayName } from '@/features/account/lib/nameRules';
import { useNotifications } from '@/features/notifications/hooks/useNotifications';

import { partOfDay } from '../lib/greeting';
import { heroActivity } from '../lib/heroActivity';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * The greeting's first sentence: a special day's words when there is one and a name to put in
 * them, else the part of the day.
 *
 * @param now - the page's one "now"
 * @returns the sentence
 */
function useGreetingSentence(now: Date): string {
  const { t } = useHubTranslation();
  const { names } = useMyNames();
  const special = useMyGreeting();
  const name = names === null ? null : displayName(names.handle, names.penName);
  // Step 1: a special day, only with a name (rule 5: the pen name or username, never a real name).
  if (name !== null && special?.kind === 'birthday_month') {
    return t('hub.home.greeting.birthdayMonth', { name });
  }
  if (name !== null && special?.kind === 'anniversary') {
    return t('hub.home.greeting.anniversary', { name, productName: brand.productName });
  }
  // Step 2: an ordinary day: the part of the day, with the name when it is known.
  const part = partOfDay(now);
  if (name === null) return t(`hub.home.greeting.${part}NoName`);
  return t(`hub.home.greeting.${part}`, { name });
}

/**
 * Renders the heading.
 *
 * @param props.now - the page's one "now", so the greeting and the week agree
 * @returns the h1
 */
export function HomeGreeting({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const { notifications } = useNotifications();
  // Step 1: the greeting's words (a special day's, or the part of the day's).
  const greeting = useGreetingSentence(now);
  // Step 2: how many people answered this week; nothing is said about a quiet week.
  const answered = heroActivity(notifications, now).comments;
  return (
    <h1 id="home-heading" className="m-0 type-title break-words text-ink-heading lg:type-display">
      {greeting}
      {answered > 0 && <> {t('hub.home.greeting.answered', { count: answered })}</>}
    </h1>
  );
}
