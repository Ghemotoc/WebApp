/**
 * InboxChatRow: one chat in the Inbox list (NEWLOOK-9a; board E11's bookfox row).
 *
 * The first line says "· message · 2 min", the second the last message's first words ("You: …"
 * for the reader's own). The open chat sits on the lilac tint with aria-current; the whole row is
 * one link that opens the chat in the panel beside the list (and full width on phones).
 * Who shows it: InboxList. What it calls: PersonAvatar and the shared row parts.
 */
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { ConversationSummary } from '@/features/messages/api/messages';
import { useSharedLink } from '@/features/messages/hooks/useSharedLink';
import { cn } from '@/lib/utils';

import { inboxHref, type InboxFilter, type InboxMessageItem } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { RowFirstLine, RowTextLine, rowBoxClasses } from './InboxRowParts';

/**
 * The second line of a chat row.
 *
 * @param chat - the chat
 * @returns the preview words
 */
function usePreview(chat: ConversationSummary): string {
  const { t } = useInboxTranslation();
  if (chat.saidNoThanks) return t('row.saidNoThanks');
  if (chat.status !== 'accepted') return t('row.waiting');
  if (chat.lastMessagePreview === null) return t('row.removed');
  return chat.lastMessageFromMe
    ? t('row.you', { text: chat.lastMessagePreview })
    : chat.lastMessagePreview;
}

/**
 * Renders the row.
 *
 * @param props.item - the chat's row
 * @param props.filter - the filter pressed, kept in the link
 * @param props.isOpen - true while this chat is open in the panel
 * @returns the list item
 */
export function InboxChatRow(props: {
  item: InboxMessageItem;
  filter: InboxFilter;
  isOpen: boolean;
}) {
  const { t } = useInboxTranslation();
  const { chat } = props.item;
  const preview = usePreview(chat);
  // A story link being sent rides along while a chat is picked (GAPS-7a).
  const shared = useSharedLink();
  return (
    <li>
      <Link
        to={inboxHref({ filter: props.filter, chat: chat.otherHandle, share: shared.path })}
        aria-current={props.isOpen ? 'true' : undefined}
        className={cn(rowBoxClasses, props.isOpen ? 'bg-hero' : 'hover:bg-tint')}
      >
        <PersonAvatar name={chat.otherDisplayName} handle={chat.otherHandle} size="card" />
        <span className="grid min-w-0 flex-1 gap-1">
          <RowFirstLine
            name={chat.otherDisplayName}
            what={t('row.message')}
            at={chat.lastMessageAt}
            isUnread={props.item.isUnread}
          />
          <RowTextLine text={preview} />
        </span>
      </Link>
    </li>
  );
}
