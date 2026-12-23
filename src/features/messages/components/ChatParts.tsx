/**
 * ChatParts: the two parts of a chat the Inbox's chat panel draws (story S1-E9-01; user story 4.3;
 * new-look board E13-InboxChat, NEWLOOK-9a): the messages, and at the bottom whatever the reader
 * can do now. The old Messages page (and its own chat panel, bar and About column) retired into
 * the Inbox in NEWLOOK-9a.
 *
 * The bottom is one of six things, decided by the database (conversation_with()):
 * - a request to the reader: Accept request, No thanks and Delete request (criterion 2);
 * - the reader may write: the message box (with a first-message hint before the first one);
 * - the reader's own request waits: "Your message is waiting in …'s requests" (criterion 2);
 * - the other person said "No thanks": their fixed reply and when to ask again (IDEAS-2 idea 7);
 * - the reader's own "Let adults message me" switch stops it: a line saying so and Change
 *   (user story 4.3; only the reader whose switch it is ever sees this);
 * - otherwise "<name> isn't taking messages right now", whatever the reason (S1-E9-03).
 * The messages scroll inside their own region, which keeps the newest in view.
 * A story link being sent from a share dialog (GAPS-7a) starts in the message box and leaves the
 * address once the message is sent.
 * Who shows it: InboxChatPanel. What it calls: ChatMessages, MessageComposer, RequestActions and
 * MessageSettingsLink.
 */
import { useEffect, useRef } from 'react';

import { dateLocaleFor } from '@/lib/romania-time';

import type { Conversation } from '../api/messages';
import { useConversation } from '../hooks/useMessages';
import { useSharedLink } from '../hooks/useSharedLink';
import { useMessagesTranslation } from '../registerMessagesTranslations';

import { ChatMessages } from './ChatMessages';
import { MessageComposer } from './MessageComposer';
import { MessageSettingsLink } from './MessageSettingsLink';
import { RequestActions } from './RequestActions';

/** The state useConversation gives. */
type ChatState = ReturnType<typeof useConversation>;

/** A plain line at the bottom of the chat. */
function BottomNote({ text }: { text: string }) {
  return <p className="m-0 type-body text-ink-muted">{text}</p>;
}

/**
 * User story 4.3: when the reader's own "Let adults message me" switch is what stops the chat
 * (a 16 or 17-year-old and an adult), the box gives way to a line saying why and Change. The
 * database says when (conversation_with()'s adults_switch_stops); the adult never sees it.
 *
 * @returns the line and Change
 */
function AdultsSwitchNote({ name }: { name: string }) {
  const { t } = useMessagesTranslation();
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body text-ink-muted">{t('chat.adultsOff', { name })}</p>
      <MessageSettingsLink text={t('settings.change')} label={t('settings.changeAdults')} />
    </div>
  );
}

/**
 * After "No thanks" (IDEAS-2 idea 7): the fixed, polite reply in the other person's name, and the
 * day the reader may send a new request. The words come from the locale files, never from them.
 *
 * @returns the note
 */
function NoThanksNote({ chat }: { chat: Conversation }) {
  const { t, i18n } = useMessagesTranslation();
  const askAgain = chat.askAgainFrom === null ? null : new Date(chat.askAgainFrom);
  const date =
    askAgain === null
      ? ''
      : new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
          day: 'numeric',
          month: 'long',
        }).format(askAgain);
  return (
    <div className="flex flex-col gap-2">
      <p className="m-0 type-body text-ink-muted">
        {t('chat.noThanksReply', { name: chat.displayName })}
      </p>
      <p className="m-0 type-body text-ink-muted">{t('chat.noThanksAgain', { date })}</p>
    </div>
  );
}

/**
 * What the reader can do at the bottom of the chat.
 *
 * @returns the request's buttons, the box, or a note
 */
export function ChatBottom({ chat, state }: { chat: Conversation; state: ChatState }) {
  const { t } = useMessagesTranslation();
  const name = chat.displayName;
  const shared = useSharedLink();

  /** Sends the message, then drops the shared link from the address so it isn't offered again. */
  async function sendAndForgetLink(body: string) {
    const result = await state.send(body);
    if (shared.link !== null) shared.clear();
    return result;
  }

  if (chat.isRequestToMe) {
    return (
      <RequestActions
        otherName={name}
        isAnswering={state.isAnswering}
        failure={state.answerState.failure}
        onAnswer={state.answer}
      />
    );
  }
  if (chat.canSend) {
    return (
      <>
        {chat.status === null && <BottomNote text={t('chat.startHint', { name })} />}
        <MessageComposer
          otherName={name}
          isSending={state.isSending}
          failure={state.sendState.failure}
          waitMinutes={state.sendState.waitMinutes}
          onSend={sendAndForgetLink}
          initialBody={shared.link ?? ''}
        />
      </>
    );
  }
  if (chat.saidNoThanks) return <NoThanksNote chat={chat} />;
  if (chat.adultsSwitchStops) return <AdultsSwitchNote name={name} />;
  return <BottomNote text={t(chat.isWaiting ? 'chat.waiting' : 'chat.notTaking', { name })} />;
}

/**
 * The scrolling messages, kept at the newest one as messages arrive.
 *
 * @returns the scroll region
 */
export function MessagesRegion({ chat }: { chat: Conversation }) {
  const { t } = useMessagesTranslation();
  const regionRef = useRef<HTMLDivElement>(null);
  const newest = chat.messages.at(-1)?.id;
  // Step: whenever a new message arrives, scroll to the bottom.
  useEffect(() => {
    const region = regionRef.current;
    if (region !== null) region.scrollTop = region.scrollHeight;
  }, [newest]);
  return (
    <div
      ref={regionRef}
      tabIndex={0}
      role="region"
      aria-label={t('chat.messagesLabel', { name: chat.displayName })}
      className="max-h-[min(560px,65vh)] overflow-y-auto p-1 focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-(--focus-ring)"
    >
      <ChatMessages messages={chat.messages} otherName={chat.displayName} />
    </div>
  );
}
