/**
 * InboxRequestRow: a message request in the Inbox list, answered on the spot (NEWLOOK-9a; board
 * E11's teo_ink row).
 *
 * As the board draws it: the row on the box colour, "· message request · 5 h", the line "Not
 * followed yet." with the first words, then Accept (plum, so Send stays the one raspberry button
 * in the panel), Decline and Block (quiet). Decline removes the request and Block opens the same
 * "Block <name>?" dialog as a chat; neither tells the other person (S1-E9-01, S1-E9-02). Accept
 * moves the person to Messages, and the line says so. The name opens the request in the panel,
 * where the whole first message and Report sit.
 * Who shows it: InboxList. What it calls: useRequestAnswer and ChatBlockDialog.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { ChatBlockDialog } from '@/features/messages/components/ChatBlockDialog';
import { cn } from '@/lib/utils';

import { useRequestAnswer, type RowAnswer } from '../hooks/useRequestAnswer';
import { inboxHref, type InboxFilter, type InboxRequestItem } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

import { RowFirstLine, RowTextLine, rowBoxClasses } from './InboxRowParts';

/**
 * What happened once answered: "Accepted · teo_ink is in Messages now" (board E11), or that the
 * request was declined and the sender isn't told.
 *
 * @returns the line
 */
function AnsweredLine({ answer, name }: { answer: RowAnswer; name: string }) {
  const { t } = useInboxTranslation();
  if (answer === 'decline') {
    return (
      <p className="m-0 type-meta" role="status">
        {t('request.declined', { name })}
      </p>
    );
  }
  return (
    <p className="m-0 type-meta" role="status">
      <b className="text-ink-heading">{t('request.accepted')}</b> ·{' '}
      {t('request.inMessages', { name })}
    </p>
  );
}

/**
 * Accept, Decline and Block, or what happened once answered.
 *
 * @param props.handle - the sender's username
 * @param props.name - their pen name or username
 * @param props.filter - the filter pressed, for where Block returns to
 * @returns the buttons or the answer's line
 */
function RequestButtons(props: { handle: string; name: string; filter: InboxFilter }) {
  const { t } = useInboxTranslation();
  const request = useRequestAnswer(props.handle);
  const [isBlockOpen, setIsBlockOpen] = useState(false);
  if (request.answered !== null)
    return <AnsweredLine answer={request.answered} name={props.name} />;
  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap gap-2">
        <Button
          variant="plum"
          size="small"
          disabled={request.isAnswering}
          aria-label={t('request.acceptName', { name: props.name })}
          onClick={() => request.answer('accept')}
        >
          {t('request.accept')}
        </Button>
        <Button
          variant="secondary"
          size="small"
          disabled={request.isAnswering}
          aria-label={t('request.declineName', { name: props.name })}
          onClick={() => request.answer('decline')}
        >
          {t('request.decline')}
        </Button>
        <Button
          variant="secondary"
          size="small"
          aria-haspopup="dialog"
          aria-label={t('request.blockName', { name: props.name })}
          onClick={() => setIsBlockOpen(true)}
        >
          {t('request.block')}
        </Button>
      </div>
      {request.isFailed && <Notice tone="error">{t('request.failed')}</Notice>}
      <ChatBlockDialog
        isOpen={isBlockOpen}
        onClose={() => setIsBlockOpen(false)}
        handle={props.handle}
        name={props.name}
        afterBlockTo={inboxHref({ filter: props.filter })}
      />
    </div>
  );
}

/**
 * Renders the row.
 *
 * @param props.item - the request's row
 * @param props.filter - the filter pressed, kept in the link
 * @param props.isOpen - true while this request is open in the panel
 * @returns the list item
 */
export function InboxRequestRow(props: {
  item: InboxRequestItem;
  filter: InboxFilter;
  isOpen: boolean;
}) {
  const { t } = useInboxTranslation();
  const { chat } = props.item;
  const preview =
    chat.lastMessagePreview === null
      ? t('row.notFollowedOnly')
      : t('row.notFollowed', { text: chat.lastMessagePreview });
  return (
    <li className={cn(rowBoxClasses, props.isOpen ? 'bg-hero' : 'bg-surface')}>
      <PersonAvatar name={chat.otherDisplayName} handle={chat.otherHandle} size="card" />
      <span className="grid min-w-0 flex-1 gap-2">
        <Link
          to={inboxHref({ filter: props.filter, chat: chat.otherHandle })}
          aria-current={props.isOpen ? 'true' : undefined}
          className="grid min-w-0 gap-1 text-ink no-underline hover:[&_b]:underline"
        >
          <RowFirstLine
            name={chat.otherDisplayName}
            what={t('row.request')}
            at={chat.lastMessageAt}
            isUnread={props.item.isUnread}
          />
          <RowTextLine text={preview} />
        </Link>
        <RequestButtons
          handle={chat.otherHandle}
          name={chat.otherDisplayName}
          filter={props.filter}
        />
      </span>
    </li>
  );
}
