/**
 * HomeSinceLastVisit: "Since the last visit" on Home (NEWLOOK-3, board A01 of the website new
 * look, kit .since: rows with a line between them, each a round icon, the words with the count in
 * bold and a chevron, and "Notifications" at the right of the heading).
 *
 * Up to three rows about the last seven days: new comments on the member's chapters, new
 * followers and the newest chapter from someone the member follows. Each row shows only when it
 * has something to say, and the section hides when the week was quiet or the notifications can't
 * be read (the bell already says when they fail). Each row opens the notifications page.
 * Replaces HubHeroActivity, the short lines under the old Home hero.
 * Who shows it: MemberHomePage. What it calls: useNotifications (my_notifications()),
 * lib/heroActivity.ts and the line icons.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { NavIcon } from '@/components/icons/NavIcon';
import { useNotifications } from '@/features/notifications/hooks/useNotifications';

import { heroActivity, type HeroActivity } from '../lib/heroActivity';
import { useHubTranslation } from '../registerHubTranslations';

import { HomeSectionHead } from './HomeSectionHead';

/** One row: its icon, the bold part and the rest of the sentence. */
interface SinceRow {
  key: string;
  icon: ReactNode;
  bold: string;
  rest: string;
}

type Translate = ReturnType<typeof useHubTranslation>['t'];

/**
 * The rows for the week, in the board's order, leaving out what didn't happen.
 *
 * @param activity - the week's counts
 * @param t - the hub namespace's translate function
 * @returns zero to three rows
 */
function sinceRows(activity: HeroActivity, t: Translate): SinceRow[] {
  const rows: SinceRow[] = [];
  if (activity.comments > 0) {
    rows.push({
      key: 'comments',
      icon: <NavIcon name="messages" size={18} />,
      bold: t('hub.home.since.comments', { count: activity.comments }),
      rest: t('hub.home.since.commentsRest'),
    });
  }
  if (activity.followers > 0) {
    rows.push({
      key: 'followers',
      icon: <ActionIcon name="people" size={18} />,
      bold: t('hub.home.since.followers', { count: activity.followers }),
      rest: t('hub.home.since.followersRest'),
    });
  }
  if (activity.latestChapterWriter !== null) {
    rows.push({
      key: 'chapter',
      icon: <ActionIcon name="book" size={18} />,
      bold: activity.latestChapterWriter,
      rest: t('hub.home.since.newChapterRest'),
    });
  }
  return rows;
}

/**
 * Renders the section, or nothing after a quiet week.
 *
 * @param props.now - the page's one "now", so the greeting and the week agree
 * @returns the section or null
 */
export function HomeSinceLastVisit({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const { notifications } = useNotifications();
  const rows = sinceRows(heroActivity(notifications, now), t);
  if (rows.length === 0) return null;
  return (
    <section aria-labelledby="home-since" className="flex flex-col gap-4">
      <HomeSectionHead
        headingId="home-since"
        heading={t('hub.home.since.heading')}
        linkTo="/inbox?show=notes"
        linkWords={t('hub.home.since.notifications')}
      />
      <ul className="m-0 list-none border-t border-hairline p-0">
        {rows.map((row) => (
          <li key={row.key} className="border-b border-hairline">
            <Link
              to="/inbox?show=notes"
              className="flex min-h-11 items-center gap-4 px-1 py-3 text-ink no-underline hover:underline"
            >
              {/* The round icon is decoration: the words say everything. */}
              <span
                aria-hidden="true"
                className="inline-flex size-10 shrink-0 items-center justify-center rounded-full bg-panel text-ink-heading"
              >
                {row.icon}
              </span>
              <span className="min-w-0 flex-1 break-words">
                <b className="font-semibold text-ink-heading">{row.bold}</b> {row.rest}
              </span>
              <span aria-hidden="true" className="text-ink-muted">
                <ChevronRightIcon size={16} />
              </span>
            </Link>
          </li>
        ))}
      </ul>
    </section>
  );
}
