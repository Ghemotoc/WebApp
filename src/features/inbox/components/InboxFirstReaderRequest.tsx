/**
 * InboxFirstReaderRequest: a request to read a chapter before it is published, open in the panel
 * beside the Inbox's list (story S1-E3-24, board D21c). Read opens the chapter; after No thanks
 * or a report the row goes and the focus returns to the Inbox's title.
 *
 * Who shows it: InboxPanel. What it calls: useFirstReading, FirstReaderRequest and
 * ReportSharedDraft.
 */
import { useEffect, useEffectEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { FirstReaderRequest } from '@/features/first-readers/components/FirstReaderRequest';
import { ReportSharedDraft } from '@/features/first-readers/components/ReportSharedDraft';
import {
  leaveIfReported,
  useFirstReading,
  type FirstReadingState,
} from '@/features/first-readers/hooks/useFirstReading';
import { useFirstReadingTranslation } from '@/features/first-readers/registerFirstReadingTranslations';
import type { AppNotification } from '@/features/notifications/api/notifications';
import { firstReadingAddress } from '@/lib/first-readers-addresses';

import { InboxPersonHeader } from './InboxPersonHeader';

/** The request itself, or why there is nothing to answer any more. */
function RequestInside(props: { itemId: string; state: FirstReadingState; onGone: () => void }) {
  const { itemId, state, onGone } = props;
  const { t } = useFirstReadingTranslation();
  const reading = useTranslation('reading');
  const navigate = useNavigate();
  const address = firstReadingAddress(itemId);
  if (!state.isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  if (state.loadFailed) return <Notice tone="error">{reading.t('reader.loadFailed')}</Notice>;
  if (state.item?.state === 'asked') {
    return (
      <FirstReaderRequest
        item={state.item}
        state={state}
        headingLevel="h2"
        onRead={() => void navigate(address)}
        onDeclined={onGone}
      />
    );
  }
  // Answered in another window: an open chapter keeps its way in.
  if (state.item?.state === 'open') {
    return (
      <Link to={address} className={buttonClassName({ variant: 'primary' }, 'w-fit')}>
        {t('request.read')}
      </Link>
    );
  }
  return <p className="m-0 type-body text-ink-muted">{t('request.closed')}</p>;
}

/**
 * Renders the request.
 *
 * @param props.notification - the first_reader_invited note
 * @param props.onOpen - marks the note read
 * @returns the header with the writer and the request under it
 */
export function InboxFirstReaderRequest(props: {
  notification: AppNotification;
  onOpen: (notificationId: string) => void;
}) {
  const { notification, onOpen } = props;
  const { t } = useFirstReadingTranslation();
  // Opening an unread request marks it read, once (an effect event, as in the note panel).
  const markOnce = useEffectEvent(() => {
    if (!notification.isRead) onOpen(notification.id);
  });
  useEffect(() => {
    markOnce();
  }, [notification.id]);
  const navigate = useNavigate();
  const itemId = notification.firstReader?.id ?? '';
  const state = useFirstReading(itemId);
  const leave = () => void navigate('/inbox?show=requests', { state: { focusTitle: true } });
  const person = notification.actors[0];
  // Before Read too: the request shows the story's title to someone who didn't ask (Nora, SAFETY).
  const copyId = state.item?.state === 'asked' ? state.item.reportCopyId : null;
  return (
    <>
      {person !== undefined && (
        <InboxPersonHeader
          person={person}
          heading={person.displayName}
          line={t('request.kind')}
          report={
            copyId !== null && (
              <ReportSharedDraft
                writer={person}
                copyId={copyId}
                unit="chapter"
                onClosed={() => void leaveIfReported(state, leave)}
              />
            )
          }
        />
      )}
      <div className="flex flex-1 flex-col p-6">
        <RequestInside itemId={itemId} state={state} onGone={leave} />
      </div>
    </>
  );
}
