/**
 * HomeTalk: "Talk this week" in Home's side column (NEWLOOK-3, board A01 of the website new look:
 * a bordered card, "Together" at the top right, then four threads as a list, each its title in
 * bold and "Writing help · 48 replies" under it, with a line between rows). It replaces the full-width
 * "Talk about stories" band of CALM-7c (HubTalk).
 *
 * The threads with posts new to the member, as Together's "New for you" lists them, at most four;
 * each opens the thread at the first new post. With nothing new it says so in one line.
 * Who shows it: MemberHomePage. What it calls: useNewForYou → forum_new_for_you() and
 * postAddress.
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { useNewForYou } from '@/features/forums/hooks/useForumReads';
import { postAddress } from '@/features/forums/lib/forumAddresses';

import { useHubTranslation } from '../registerHubTranslations';

import { HomeSectionHead } from './HomeSectionHead';

/** How many threads the card lists (board A01: four). */
const threadLimit = 4;

/**
 * Renders the card.
 *
 * @returns the card, or nothing while the threads load
 */
export function HomeTalk() {
  const { t } = useHubTranslation();
  const { threads, loadFailed } = useNewForYou();
  if (threads === null && !loadFailed) return null;
  const shown = (threads ?? []).slice(0, threadLimit);
  return (
    <section
      aria-labelledby="home-talk"
      className="flex flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <HomeSectionHead
        headingId="home-talk"
        heading={t('hub.talk.heading')}
        linkTo="/forums"
        linkWords={t('hub.talk.together')}
        size="side"
      />
      {loadFailed && <Notice tone="error">{t('hub.talk.loadFailed')}</Notice>}
      {!loadFailed && shown.length === 0 && (
        <p className="m-0 text-ink-muted">{t('hub.talk.empty')}</p>
      )}
      {shown.length > 0 && (
        <ul className="m-0 list-none border-t border-hairline p-0">
          {shown.map((thread) => (
            <li key={`${thread.forumSlug}-${thread.number}`} className="border-b border-hairline">
              <Link
                to={postAddress(thread.forumSlug, thread.number, thread.firstUnreadPost)}
                className="flex min-w-0 flex-col gap-1 py-3 text-ink no-underline hover:underline"
              >
                <span className="font-semibold break-words text-ink-heading">{thread.title}</span>
                <span className="type-meta text-ink-muted">
                  {t('hub.talk.meta', { forum: thread.forumName, count: thread.newCount })}
                </span>
              </Link>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
