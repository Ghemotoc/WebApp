/**
 * InboxList: the rows the pressed filter shows, newest first, or a line when there are none
 * (NEWLOOK-9a; board E11, kit .ixl: rows 4 px apart, 16 px corners, no lines between them and no
 * left bars).
 * Who shows it: InboxListColumn. What it calls: the four row components.
 */
import type { InboxFilter, InboxItem } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxChatRow } from './InboxChatRow';
import { InboxFirstReaderRow } from './InboxFirstReaderRow';
import { InboxNoteRow } from './InboxNoteRow';
import { InboxRequestRow } from './InboxRequestRow';

/** What the list needs. */
export interface InboxListProps {
  items: InboxItem[];
  filter: InboxFilter;
  /** The key of the row open in the panel ("chat:bookfox", "note:<id>"), or null. */
  openKey: string | null;
  ownHandle: string | null;
  onOpenNote: (notificationId: string) => void;
}

/**
 * One row, drawn by the component for its kind.
 *
 * @returns the list item
 */
function InboxRow({ item, ...props }: Omit<InboxListProps, 'items'> & { item: InboxItem }) {
  const isOpen = item.key === props.openKey;
  if (item.kind === 'message') {
    return <InboxChatRow item={item} filter={props.filter} isOpen={isOpen} />;
  }
  if (item.kind === 'request') {
    return <InboxRequestRow item={item} filter={props.filter} isOpen={isOpen} />;
  }
  if (item.notification.firstReader != null) {
    return (
      <InboxFirstReaderRow
        item={item}
        filter={props.filter}
        isOpen={isOpen}
        onOpen={props.onOpenNote}
      />
    );
  }
  return (
    <InboxNoteRow
      item={item}
      filter={props.filter}
      isOpen={isOpen}
      ownHandle={props.ownHandle}
      onOpen={props.onOpenNote}
    />
  );
}

/**
 * Renders the list.
 *
 * @returns the list, or the empty line
 */
export function InboxList({ items, ...props }: InboxListProps) {
  const { t } = useInboxTranslation();
  if (items.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t(`empty.${props.filter}`)}</p>;
  }
  return (
    <ul className="m-0 grid list-none gap-1 p-0" aria-label={t(`filters.${props.filter}`)}>
      {items.map((item) => (
        <InboxRow key={item.key} item={item} {...props} />
      ))}
    </ul>
  );
}
