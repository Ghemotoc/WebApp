/**
 * InboxFirstReaderAnswers: "Answers from bookfox", one first reader's answers in the panel beside
 * the Inbox's list (story S1-E3-24, board D21e). It opens by the answers' own id, so the writer's
 * First readers page can lead here even when the note is not among the ones loaded.
 *
 * Who shows it: InboxPanel. What it calls: useAnswersReceived and AnswersFromReader.
 */
import { useEffect, useEffectEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { AnswersFromReader } from '@/features/first-readers/components/AnswersFromReader';
import { useAnswersReceived } from '@/features/first-readers/hooks/useAnswersReceived';
import { useFirstReadingTranslation } from '@/features/first-readers/registerFirstReadingTranslations';
import type { AppNotification } from '@/features/notifications/api/notifications';

import { InboxPersonHeader } from './InboxPersonHeader';

/** What the panel needs. */
export interface InboxFirstReaderAnswersProps {
  answersId: string;
  /** The note that tells of these answers, once it is among the ones loaded. */
  notification: AppNotification | null;
  /** Marks the note read. */
  onOpen: (notificationId: string) => void;
}

/**
 * Renders the answers.
 *
 * @returns the header with the reader and the answers, or a line when there are none left
 */
export function InboxFirstReaderAnswers(props: InboxFirstReaderAnswersProps) {
  const { answersId, notification, onOpen } = props;
  const { t } = useFirstReadingTranslation();
  const reading = useTranslation('reading');
  const answers = useAnswersReceived(answersId);
  // Opening unread answers marks the note read, once it has loaded.
  const markOnce = useEffectEvent(() => {
    if (notification !== null && !notification.isRead) onOpen(notification.id);
  });
  useEffect(() => {
    markOnce();
  }, [notification?.id]);

  if (answers.received !== null) {
    const { reader } = answers.received;
    return (
      <>
        <InboxPersonHeader
          person={reader}
          heading={t('received.heading', { name: reader.displayName })}
          line={null}
        />
        <div className="p-6">
          <AnswersFromReader received={answers.received} answers={answers} />
        </div>
      </>
    );
  }
  return (
    <div className="p-6">
      {answers.isPending && <PagePlaceholder shape="text" isInsidePage />}
      {answers.loadFailed && <Notice tone="error">{reading.t('reader.loadFailed')}</Notice>}
      {!answers.isPending && !answers.loadFailed && (
        <p id="inbox-panel-heading" className="m-0 type-body text-ink-muted">
          {t('received.notFound')}
        </p>
      )}
    </div>
  );
}
