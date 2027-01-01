/**
 * TeamMessagePanel: a message from the team, open beside the Inbox list (story S1-E10-41).
 *
 * The heading says only "Message from the team": the list, the email and the page title never hold
 * the words, because somebody else may see the screen (PRIVACY, 1 January 2027). Under the words
 * stands how long they are kept, and a button that deletes them at once. It asks first, because a
 * deleted message can't come back. Nothing here says who reported, or that anybody did.
 * Opening an unread message marks it read.
 * Who shows it: InboxPanel. What it calls: useTeamMessage.
 */
import { useEffect, useEffectEvent, useRef, useState } from 'react';
import { useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { formatLocalDate } from '@/lib/local-time';

import type { TeamMessage } from '../api/teamMessage';
import { useTeamMessage } from '../hooks/useTeamMessage';
import { splitLinks } from '../lib/splitLinks';
import { useTeamMessageTranslation } from '../registerTeamMessageTranslations';

/** What the panel needs. */
export interface TeamMessagePanelProps {
  /** A team_message note. */
  notification: AppNotification;
  /** Marks the note read. */
  onOpen: (notificationId: string) => void;
  /** Where the reader goes once the message is deleted: the Inbox list. */
  afterDeleteTo: string;
}

/**
 * The words as staff wrote them, with their line breaks; a web address in them is a link.
 *
 * @returns the paragraph
 */
function MessageWords({ words }: { words: string }) {
  return (
    <p className="member-words m-0 type-long wrap-anywhere whitespace-pre-line text-ink">
      {splitLinks(words).map((part) =>
        part.isLink ? (
          <a
            key={part.start}
            href={part.text}
            target="_blank"
            rel="noreferrer"
            className="text-link underline"
          >
            {part.text}
          </a>
        ) : (
          part.text
        ),
      )}
    </p>
  );
}

/**
 * "Delete message", which asks once in place before it deletes.
 *
 * @returns the button, or the question with its two answers
 */
function DeleteMessage({
  state,
  onDeleted,
}: {
  state: ReturnType<typeof useTeamMessage>;
  onDeleted: () => void;
}) {
  const { t } = useTeamMessageTranslation();
  const [isAsking, setIsAsking] = useState(false);
  const questionRef = useRef<HTMLParagraphElement>(null);
  // The focus goes to the question, so a screen reader says it and Enter never deletes by accident.
  useEffect(() => {
    if (isAsking) questionRef.current?.focus();
  }, [isAsking]);
  if (!isAsking) {
    return (
      <div>
        <Button variant="secondary" onClick={() => setIsAsking(true)}>
          {t('delete')}
        </Button>
      </div>
    );
  }
  /** Deletes the message; a failure stays here with its line. */
  const confirm = async () => {
    if (await state.remove()) onDeleted();
  };
  return (
    <div role="group" aria-labelledby="team-message-question" className="flex flex-col gap-3">
      <p
        id="team-message-question"
        ref={questionRef}
        tabIndex={-1}
        className="m-0 type-label text-ink-heading outline-none"
      >
        {t('question')}
      </p>
      {state.removeFailed && <Notice tone="error">{t('deleteFailed')}</Notice>}
      <ButtonRow>
        <Button variant="destructive" disabled={state.isRemoving} onClick={() => void confirm()}>
          {t('confirm')}
        </Button>
        <Button variant="secondary" onClick={() => setIsAsking(false)}>
          {t('keep')}
        </Button>
      </ButtonRow>
    </div>
  );
}

/**
 * The header on the box color: the shield, the heading and the day it was sent.
 *
 * @returns the header
 */
function MessageHeader({ message }: { message: TeamMessage | null }) {
  const { t, i18n } = useTeamMessageTranslation();
  return (
    <header className="flex min-h-20 items-center gap-3 bg-surface px-6 py-3">
      <span className="text-ink-heading">
        <ActionIcon name="shield" size={22} />
      </span>
      <div className="flex min-w-0 flex-1 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 type-label text-ink-heading">
          {t('heading')}
        </h2>
        {message !== null && (
          <p className="m-0 type-meta">
            {t('sent', { date: formatLocalDate(new Date(message.sentAt), i18n.language) })}
          </p>
        )}
      </div>
    </header>
  );
}

/**
 * Renders the message.
 *
 * @returns the header and the message, or a line when it can't be shown
 */
export function TeamMessagePanel({ notification, onOpen, afterDeleteTo }: TeamMessagePanelProps) {
  const { t } = useTeamMessageTranslation();
  const state = useTeamMessage(notification.id);
  const navigate = useNavigate();
  // Opening an unread message marks it read, once (an effect event, as in the note panel).
  const markOnce = useEffectEvent(() => {
    if (!notification.isRead) onOpen(notification.id);
  });
  useEffect(() => {
    markOnce();
  }, [notification.id]);
  const goToList = () => void navigate(afterDeleteTo, { state: { focusTitle: true } });
  const { message, isLoading, loadFailed } = state;
  return (
    <>
      <MessageHeader message={message} />
      <div className="flex flex-1 flex-col gap-6 p-6">
        {isLoading && <PagePlaceholder shape="text" isInsidePage />}
        {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
        {!isLoading && !loadFailed && message === null && (
          <p className="m-0 type-body text-ink">{t('gone')}</p>
        )}
        {message !== null && (
          <>
            <MessageWords words={message.words} />
            <p className="m-0 type-body text-ink-muted">{t('kept')}</p>
            <DeleteMessage state={state} onDeleted={goToList} />
          </>
        )}
      </div>
    </>
  );
}
