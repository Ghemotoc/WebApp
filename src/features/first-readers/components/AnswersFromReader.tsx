/**
 * AnswersFromReader: one reader's answers about a shared chapter, for the writer (story S1-E3-24,
 * board D21e): the chapter, then each question with its answer, Report and Delete. A deleted
 * answer keeps its question and can still be reported for 14 days, without its words.
 *
 * Who shows it: InboxFirstReaderAnswers, in the panel beside the Inbox's list. What it calls:
 * useAnswersReceived's remove(), given to it.
 */
import { useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { ReportButton } from '@/features/reporting/components/ReportButton';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import {
  chapterHeading,
  chapterPhrase,
  chapterUnitOf,
  unitContext,
  type ChapterUnit,
} from '@/lib/chapter-kinds';
import { formatLocalDate } from '@/lib/local-time';

import type { AnswersReceived, ReceivedAnswer } from '../api/firstReading';
import type { useAnswersReceived } from '../hooks/useAnswersReceived';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

import { DeleteAnswer } from './DeleteAnswer';
import { plainWordsClasses } from './OwnAnswers';

/** What the answers need. */
export interface AnswersFromReaderProps {
  received: AnswersReceived;
  answers: ReturnType<typeof useAnswersReceived>;
}

/** The story, the chapter and the day, then the way to the writer's own chapter. */
function WhichChapter({ received, unit }: { received: AnswersReceived; unit: ChapterUnit }) {
  const { t, i18n } = useFirstReadingTranslation();
  const reading = useTranslation('reading');
  const facts = [
    received.storyTitle,
    chapterHeading(reading.t, received.place, unit),
    formatLocalDate(new Date(received.sentAt), i18n.language),
  ];
  return (
    <div className="flex flex-col items-start gap-3">
      <p className="m-0 type-meta wrap-anywhere text-ink-muted">{facts.join(' · ')}</p>
      {received.chapter !== null && (
        <Link
          to={`/write/s/${received.chapter.storySlug}/c/${received.chapter.chapterCode}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {chapterPhrase(
            t,
            received.place,
            { numbered: 'received.openNumbered', named: 'received.openNamed' },
            unitContext(unit),
          )}
        </Link>
      )}
    </div>
  );
}

/** One question with its answer, or with the line saying that the answer was deleted. */
function OneAnswer(props: {
  answer: ReceivedAnswer;
  isBusy: boolean;
  onDelete: () => Promise<boolean>;
}) {
  const { t, i18n } = useFirstReadingTranslation();
  const { answer } = props;
  const until = answer.reportableUntil;
  const canReport = answer.body !== null || until !== null;
  const deletedLine =
    until === null
      ? t('received.deleted')
      : t('received.deletedUntil', { day: formatLocalDate(new Date(until), i18n.language) });
  return (
    <li className="flex flex-col gap-2 border-t border-border py-4">
      <h3 className="m-0 type-label font-semibold wrap-anywhere text-ink-heading">
        {answer.question}
      </h3>
      {answer.body === null ? (
        <p className="m-0 type-body text-ink-muted">{deletedLine}</p>
      ) : (
        <p className={plainWordsClasses}>{answer.body}</p>
      )}
      <div className="flex flex-wrap items-center gap-4">
        {canReport && (
          <ReportButton
            look="meta"
            itemType="first_reader_answer"
            itemReference={answer.id}
            itemLabel={t('answers.reportLabel', { number: answer.number })}
            screenReaderEnd={t('answers.reportLabel', { number: answer.number })}
          />
        )}
        {answer.body !== null && (
          <DeleteAnswer number={answer.number} isBusy={props.isBusy} onDelete={props.onDelete} />
        )}
      </div>
    </li>
  );
}

/**
 * Renders the answers.
 *
 * @returns the chapter and the list
 */
export function AnswersFromReader({ received, answers }: AnswersFromReaderProps) {
  const { stories } = useMyStories();
  const listRef = useRef<HTMLUListElement>(null);
  const story = stories.find((one) => one.slug === received.chapter?.storySlug);
  const unit = chapterUnitOf(story?.categorySlug ?? '');

  /** Deletes one answer, then moves the focus to the list, because its button is gone. */
  async function remove(answerId: string): Promise<boolean> {
    const isGone = await answers.remove(answerId);
    if (isGone) listRef.current?.focus();
    return isGone;
  }

  return (
    <div className="flex flex-col gap-6">
      <WhichChapter received={received} unit={unit} />
      <ul
        ref={listRef}
        tabIndex={-1}
        aria-labelledby="inbox-panel-heading"
        className="m-0 list-none p-0 outline-none"
      >
        {received.answers.map((answer) => (
          <OneAnswer
            key={answer.id}
            answer={answer}
            isBusy={answers.isRemoving}
            onDelete={() => remove(answer.id)}
          />
        ))}
      </ul>
    </div>
  );
}
