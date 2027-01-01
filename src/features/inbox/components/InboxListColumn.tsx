/**
 * InboxListColumn: the left column of the Inbox (NEWLOOK-9a; board E11, kit .ixc): the 48 px
 * title with New chat and the Inbox settings button beside it (boards E14 and E15), "Mark
 * everything as read" under it while Notes is pressed (board E12), the four
 * filter buttons, the rules in words while Messages is pressed (board E13), then the rows and,
 * when there are older notes, "Show older notes".
 * Who shows it: InboxPage. What it calls: InboxFilters, InboxRules and InboxList.
 */
import { useEffect, useRef } from 'react';
import { Link, useLocation } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import type { useMarkNotificationsRead } from '@/features/notifications/hooks/useMarkNotificationsRead';

import type { InboxState } from '../hooks/useInbox';
import { itemsForFilter, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxFilters } from './InboxFilters';
import { InboxList } from './InboxList';
import { InboxRules } from './InboxRules';

/** What the column needs. */
export interface InboxListColumnProps {
  inbox: InboxState;
  filter: InboxFilter;
  onChoose: (filter: InboxFilter) => void;
  openKey: string | null;
  ownHandle: string | null;
  onOpenNote: (notificationId: string) => void;
  mark: ReturnType<typeof useMarkNotificationsRead>;
  /** True on phones while something is open, so the panel has the whole width. */
  isHiddenOnPhones: boolean;
  /** Where New chat goes: this Inbox with the New chat dialog open (board E14). */
  newChatHref: string;
  /** Where the settings button goes: this Inbox with Inbox settings in the panel (board E15). */
  settingsHref: string;
}

type TitleRowProps = Pick<InboxListColumnProps, 'filter' | 'mark' | 'newChatHref' | 'settingsHref'>;

/**
 * New chat and the Inbox settings button, beside the title on every Inbox board (E11 to E17).
 *
 * @returns the two links, drawn as a small quiet button and a quiet icon button
 */
function TitleTools({ newChatHref, settingsHref }: Omit<TitleRowProps, 'filter' | 'mark'>) {
  const { t } = useInboxTranslation();
  return (
    <div className="flex items-center gap-2">
      <Link to={newChatHref} className={buttonClassName({ variant: 'secondary', size: 'small' })}>
        <ActionIcon name="plus" size={16} />
        {t('newChat.button')}
      </Link>
      <Link
        to={settingsHref}
        aria-label={t('settings.title')}
        className={buttonClassName({ variant: 'secondary' }, 'size-11 px-0')}
      >
        <ActionIcon name="settings" size={20} />
      </Link>
    </div>
  );
}

/**
 * The title with New chat and Inbox settings beside it, and "Mark everything as read" under it
 * while Notes is pressed (board E12).
 *
 * @returns the title row
 */
function TitleRow({ filter, mark, newChatHref, settingsHref }: TitleRowProps) {
  const { t } = useInboxTranslation();
  const headingRef = useRef<HTMLHeadingElement>(null);
  // A request answered with No thanks leaves the list, so the focus comes back to the title.
  const { key, state } = useLocation();
  const wantsFocus = (state as { focusTitle?: boolean } | null)?.focusTitle === true;
  useEffect(() => {
    if (wantsFocus) headingRef.current?.focus();
  }, [wantsFocus, key]);
  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h1 ref={headingRef} tabIndex={-1} className="m-0 type-display">
          {t('title')}
        </h1>
        <TitleTools newChatHref={newChatHref} settingsHref={settingsHref} />
      </div>
      {filter === 'notes' && (
        <Button
          variant="text"
          size="small"
          className="w-fit"
          disabled={mark.isSaving}
          onClick={mark.markAllRead}
        >
          {t('markAllRead')}
        </Button>
      )}
    </div>
  );
}

/**
 * Renders the column.
 *
 * @returns the list column
 */
export function InboxListColumn(props: InboxListColumnProps) {
  const { t } = useInboxTranslation();
  const { inbox, filter } = props;
  const shown = itemsForFilter(inbox.items, filter);
  const showsNotes = filter === 'everything' || filter === 'notes';
  return (
    <aside
      aria-label={t('listLabel')}
      className={
        props.isHiddenOnPhones
          ? 'hidden min-w-0 flex-col gap-3 lg:flex'
          : 'flex min-w-0 flex-col gap-3'
      }
    >
      <TitleRow
        filter={filter}
        mark={props.mark}
        newChatHref={props.newChatHref}
        settingsHref={props.settingsHref}
      />
      <InboxFilters chosen={filter} counts={inbox.counts} onChoose={props.onChoose} />
      {filter === 'messages' && <InboxRules />}
      {props.mark.saveFailed && <Notice tone="error">{t('markFailed')}</Notice>}
      {inbox.loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {inbox.isLoaded && (
        <InboxList
          items={shown}
          filter={filter}
          openKey={props.openKey}
          ownHandle={props.ownHandle}
          onOpenNote={props.onOpenNote}
        />
      )}
      {showsNotes && inbox.hasMoreNotes && (
        <Button
          variant="secondary"
          className="w-full"
          disabled={inbox.isLoadingMoreNotes}
          onClick={inbox.loadMoreNotes}
        >
          {t('showOlder')}
        </Button>
      )}
    </aside>
  );
}
