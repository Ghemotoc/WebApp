/**
 * NewThreadLink: "New thread", the page's one main button on Together, or "Log in to post" for a
 * visitor (bundle BOOKS-7, board F01, user story 7.1: "New thread (the one raspberry button) opens
 * New thread with the forum to pick first. Signed out, it reads Log in to post and opens Log in").
 * Since NEWLOOK-9b it is the shared main button with the plus icon of board F01.
 *
 * Who shows it: the headings of ForumsPage and ForumPage (board F03: New thread with the forum
 * already picked). What it calls: useSession; the link opens /forums/new (NewThreadPage), a
 * forum's own new-thread page, or /sign-in.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';

import { useForumsTranslation } from '../registerForumsTranslations';

/** The main button's look, as a link (raspberry, 12 px corners). */
const mainLink = buttonClassName();

/**
 * Renders the link.
 *
 * @param props.to - where New thread goes: the forum picker by default, or one forum's page
 * @returns "New thread", "Log in to post", or nothing while the session is unknown
 */
export function NewThreadLink({ to = '/forums/new' }: { to?: string }) {
  const { t } = useForumsTranslation();
  const { userId, isKnown } = useSession();
  if (!isKnown) return null;
  if (userId === null) {
    return (
      <Link to="/sign-in" className={mainLink}>
        {t('header.getIn')}
      </Link>
    );
  }
  return (
    <Link to={to} className={mainLink}>
      <ActionIcon name="plus" size={20} />
      {t('header.newThread')}
    </Link>
  );
}
