/**
 * What the two notifications about first readers say (story S1-E3-24; boards D21c and D21e).
 *
 * A writer can share a chapter with up to five people before it is published. The reader gets
 * "lia.writes asked you to read a chapter of “Under the Lift” before it’s published." while they
 * still have to say Read or No thanks, and "shared a chapter of … with you" once they follow the
 * writer or said Read. The writer gets "bookfox answered the questions about Chapter 4 of …".
 * A row never holds the chapter, a question or an answer (Vera, PRIVACY, 28 Dec 2026).
 * Who calls it: notificationText.ts, through its table of kinds with words of their own.
 */
import type { TFunction } from 'i18next';

import { chapterPhrase } from '@/lib/chapter-kinds';

import {
  firstReaderAnswersAddress,
  firstReaderRequestAddress,
  firstReadingAddress,
} from '@/lib/first-readers-addresses';

import type { AppNotification } from '../api/notifications';

import { whoDidIt, type NotificationText } from './notificationText';

/**
 * Where a first_reader_invited row leads: the request in the Inbox while it waits, the chapter
 * after that, and nowhere when the row lost its item.
 */
function invitedAddress(notification: AppNotification): string | null {
  const invite = notification.firstReader ?? null;
  if (invite === null) return null;
  return invite.isAsked
    ? firstReaderRequestAddress(notification.id)
    : firstReadingAddress(invite.id);
}

/**
 * The words of a first_reader_invited row, for the person asked to read.
 *
 * @param t - the notifications translation function
 * @param notification - the row
 * @returns the row's words
 */
export function firstReaderInvitedText(
  t: TFunction,
  notification: AppNotification,
): NotificationText {
  const isAsked = notification.firstReader?.isAsked === true;
  return {
    who: whoDidIt(t, notification),
    what: t(isAsked ? 'what.firstReaderAsked' : 'what.firstReaderShared', {
      story: notification.story?.title ?? '',
    }),
    quote: null,
    grouped: null,
    actionLabel: t(isAsked ? 'actions.openRequest' : 'actions.openChapter'),
    href: invitedAddress(notification),
  };
}

/**
 * The words of a first_reader_answered row, for the writer.
 *
 * @param t - the notifications translation function
 * @param notification - the row
 * @returns the row's words
 */
export function firstReaderAnsweredText(
  t: TFunction,
  notification: AppNotification,
): NotificationText {
  const story = notification.story?.title ?? '';
  const answers = notification.firstReader ?? null;
  const place = answers?.chapter ?? null;
  const where =
    place === null
      ? story
      : chapterPhrase(
          t,
          place,
          { numbered: 'chapterOfStory', named: 'chapterOfStoryNamed' },
          { story },
        );
  return {
    who: whoDidIt(t, notification),
    what: t('what.firstReaderAnswered', { where }),
    quote: null,
    grouped: null,
    actionLabel: t('actions.openAnswers'),
    href: answers === null ? null : firstReaderAnswersAddress(answers.id),
  };
}
