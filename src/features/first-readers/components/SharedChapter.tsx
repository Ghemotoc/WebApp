/**
 * SharedChapter: the First readers page while the chapter is shared (story S1-E3-24, board D21b):
 * who reads it and who answered, the questions, "Share the new version" and "Stop sharing".
 *
 * It never says who opened the chapter or who pressed No thanks: a person who isn't reading "no
 * longer reads this chapter", whatever the reason (SAFETY, 28 Dec 2026).
 * Who shows it: FirstReadersPage. What it calls: useFirstReaders (run).
 */
import { useRef, useState, type ReactNode } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { PersonalDetailsGateNote } from '@/features/privacy/components/PersonalDetailsNote';
import { usePersonalDetailsGate } from '@/features/privacy/hooks/usePersonalDetailsCheck';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';
import { formatLocalDate } from '@/lib/local-time';

import type { FirstReader, FirstReadersError } from '../api/firstReaders';
import type { FirstReadersAction } from '../hooks/useFirstReaders';
import { useProblemText } from '../hooks/useProblemText';
import { useRatingTick } from '../hooks/useRatingTick';
import { useThreeQuestions } from '../hooks/useThreeQuestions';
import { firstReaderAnswersAddress } from '@/lib/first-readers-addresses';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

import { AddReaderField } from './AddReaderField';
import { QuestionFields } from './QuestionFields';
import { RatingTick } from './RatingTick';
import { ReaderRow, WhoReadsHeading } from './ReaderRow';
import type { SharingProps } from './StartSharing';

/** What the page gives this state. */
type SharedChapterProps = Omit<SharingProps, 'writerHandle'>;

/** One reader: answered, shared with, or no longer reading. */
function SharedReaderRow(props: {
  reader: FirstReader;
  unit: ChapterUnit;
  isBusy: boolean;
  onRemove: () => void;
}) {
  const { t, i18n } = useFirstReadersTranslation();
  const { reader } = props;
  const day = (moment: string) => formatLocalDate(new Date(moment), i18n.language);

  /** Where this reader stands, in one line. */
  function standing(): string {
    if (!reader.isReading) return t('who.noLongerReads', unitContext(props.unit));
    if (reader.answeredAt !== null) return t('who.answered', { day: day(reader.answeredAt) });
    return t('who.sharedOn', { day: day(reader.sharedAt) });
  }

  return (
    <ReaderRow
      person={reader}
      meta={standing()}
      isBusy={props.isBusy}
      onRemove={reader.isReading ? props.onRemove : undefined}
    >
      {reader.answersId !== null && (
        <Link
          to={firstReaderAnswersAddress(reader.answersId)}
          className={buttonClassName({ variant: 'secondary', size: 'small' })}
          aria-label={t('who.openAnswersOf', { name: reader.displayName })}
        >
          {t('who.openAnswers')}
        </Link>
      )}
    </ReaderRow>
  );
}

/** The questions as readers have them, when there is no new version to share. */
function QuestionsList({ questions, unit }: { questions: string[]; unit: ChapterUnit }) {
  const { t } = useFirstReadersTranslation();
  return (
    <section aria-labelledby="first-reader-questions" className="flex flex-col gap-4">
      <h2 id="first-reader-questions" className="m-0 type-heading text-ink-heading">
        {t('questions.heading')}
      </h2>
      <LabelRows
        rows={questions.map((question, index) => ({
          label: t('questions.label', { number: index + 1 }),
          value: question,
        }))}
      />
      <p className="m-0 type-meta text-ink-muted">{t('questions.canChange', unitContext(unit))}</p>
    </section>
  );
}

/** Runs an action from a button, shows why it was refused, and says whether it worked. */
type Press = (action: FirstReadersAction) => Promise<boolean>;

/** "Who reads it" with "Add a person", which adds at once: the chapter is shared already. */
function SharedPeople(
  props: Pick<SharedChapterProps, 'page' | 'state' | 'unit'> & { press: Press },
) {
  const { page, state } = props;
  const { t } = useFirstReadersTranslation();
  const headingRef = useRef<HTMLHeadingElement>(null);
  const [isAdding, setAdding] = useState(false);
  const readerCount = page.people.filter((reader) => reader.isReading).length;
  const canAdd = readerCount < page.limit && page.problem === null;

  /** Takes someone out; the focus goes to the heading, because their row disappears. */
  function remove(reader: FirstReader) {
    void props.press({ kind: 'remove', readerRowId: reader.id });
    headingRef.current?.focus();
  }

  return (
    <section aria-labelledby="first-readers-who" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center justify-between gap-x-4">
        <WhoReadsHeading count={readerCount} limit={page.limit} headingRef={headingRef} />
        {canAdd && !isAdding && (
          <Button variant="text" onClick={() => setAdding(true)}>
            {t('who.addPerson')}
          </Button>
        )}
      </div>
      <ul className="m-0 list-none border-t border-border p-0">
        {page.people.map((reader) => (
          <SharedReaderRow
            key={reader.id}
            reader={reader}
            unit={props.unit}
            isBusy={state.isBusy}
            onRemove={() => remove(reader)}
          />
        ))}
      </ul>
      {canAdd && isAdding && (
        <AddReaderField
          isFocusedFirst
          suggestions={page.suggestions}
          onAdd={(handle) => state.run({ kind: 'add', handle })}
        />
      )}
    </section>
  );
}

/** The questions again, the rating's tick and "Share the new version", once the draft has changed. */
function NewVersion({
  page,
  state,
  unit,
  press,
  onDone,
  stopButton,
}: SharedChapterProps & { press: Press; stopButton: ReactNode }) {
  const { t } = useFirstReadersTranslation();
  const fields = useThreeQuestions(page.questions ?? []);
  const tick = useRatingTick();
  const gate = usePersonalDetailsGate({
    text: fields.questions.join('\n'),
    sendNow: async () => {
      if (await press({ kind: 'share', handles: [], questions: fields.questions })) onDone();
    },
  });
  return (
    <>
      <QuestionFields fields={fields} onEdit={gate.close} />
      <RatingTick tick={tick} page={page} unit={unit} />
      <PersonalDetailsGateNote gate={gate} isSending={state.isBusy} />
      <ButtonRow>
        <Button
          disabled={state.isBusy}
          onClick={() => {
            if (fields.areWritten() && tick.isConfirmed()) gate.submit();
          }}
        >
          {t('share.newVersion')}
        </Button>
        {stopButton}
      </ButtonRow>
    </>
  );
}

/**
 * Renders the shared chapter's people, questions and buttons.
 *
 * @returns the page's main column
 */
export function SharedChapter(props: SharedChapterProps) {
  const { page, state, unit, onDone } = props;
  const { t } = useFirstReadersTranslation();
  const problemText = useProblemText();
  const [problem, setProblem] = useState<FirstReadersError | null>(null);

  const press: Press = async (action) => {
    const refusal = await state.run(action);
    setProblem(refusal);
    return refusal === null;
  };

  /** Ends the sharing for everyone; the page goes back to its first state. */
  async function stop() {
    if (await press({ kind: 'stop' })) onDone();
  }

  const canRenew = page.hasChanged && page.problem === null;
  const stopButton = (
    <Button
      variant="secondary"
      disabled={state.isBusy}
      className="self-start"
      onClick={() => void stop()}
    >
      {t('share.stop')}
    </Button>
  );

  return (
    <div className="flex min-w-0 flex-col gap-10">
      <SharedPeople page={page} state={state} unit={unit} press={press} />
      {canRenew ? (
        <NewVersion {...props} press={press} stopButton={stopButton} />
      ) : (
        <QuestionsList questions={page.questions ?? []} unit={unit} />
      )}
      {/* The draft can't be shared as it is now: say why, the readers keep the copy they have. */}
      {page.hasChanged && page.problem !== null && (
        <Notice tone="info">{problemText({ failure: page.problem, handle: null })}</Notice>
      )}
      {problem !== null && <Notice tone="error">{problemText(problem)}</Notice>}
      {!canRenew && stopButton}
    </div>
  );
}
