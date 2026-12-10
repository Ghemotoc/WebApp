/**
 * InboxListColumn: the left column of the Inbox (NEWLOOK-9a; board E11, kit .ixc): the 48 px
 * title (with "Mark everything as read" beside it while Notes is pressed, board E12), the four
 * filter buttons, the rules in words while Messages is pressed (board E13), then the rows and,
 * when there are older notes, "Show older notes".
 * Who shows it: InboxPage. What it calls: InboxFilters, InboxRules and InboxList.
 */
import { Button } from '@/components/ui/Button';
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
}

/**
 * The title, and "Mark everything as read" beside it while Notes is pressed (board E12).
 *
 * @returns the title row
 */
function TitleRow({ filter, mark }: Pick<InboxListColumnProps, 'filter' | 'mark'>) {
  const { t } = useInboxTranslation();
  return (
    <div className="flex flex-wrap items-baseline justify-between gap-4">
      <h1 className="m-0 type-display">{t('title')}</h1>
      {filter === 'notes' && (
        <Button variant="text" size="small" disabled={mark.isSaving} onClick={mark.markAllRead}>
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
      <TitleRow filter={filter} mark={props.mark} />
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
