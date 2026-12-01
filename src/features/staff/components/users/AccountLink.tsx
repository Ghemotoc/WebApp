/**
 * AccountLink: "@username" as the way into one account from a Users list (story S1-E11-47, the
 * staff list pattern of S1-E11-45). A plain click opens the account in the side panel beside the
 * list and keeps the list where it was; Ctrl, Cmd, Shift or a middle click opens the full account
 * page as an ordinary link, and so does a screen reader's "open link in new tab".
 *
 * Who shows it: UserResults (the search's matches) and AccountListTable (the Members list).
 * What it calls: useOpenRecord (the open account lives in the address as ?open=) and
 * recordRowMark, so closing the panel can put the focus back here.
 */
import type { MouseEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { recordRowMark, useOpenRecord } from '../../hooks/useOpenRecord';
import { wantsNewTab } from '../../lib/wantsNewTab';

/** The record kind of the Users lists, for the address and the row marks. */
export const accountRecordKind = 'account';

/** What the link needs. */
interface AccountLinkProps {
  userId: string;
  handle: string | null;
  className: string;
}

/**
 * Renders the link.
 *
 * @returns the link to the account
 */
export function AccountLink({ userId, handle, className }: AccountLinkProps) {
  const { t } = useTranslation('staff');
  const opening = useOpenRecord();
  const name = handle === null ? t('shell.noHandle') : `@${handle}`;

  /** A plain click opens the side panel; a new-tab click goes on to the full page. */
  function handleClick(event: MouseEvent<HTMLAnchorElement>) {
    if (wantsNewTab(event)) return;
    event.preventDefault();
    opening.openRecord(userId);
  }

  return (
    <Link
      to={`/staff/users/${userId}`}
      onClick={handleClick}
      className={className}
      aria-label={t('users.openAccount', { name })}
      aria-current={opening.openId === userId ? 'true' : undefined}
      {...recordRowMark(accountRecordKind, userId)}
    >
      {name}
    </Link>
  );
}
