/**
 * StartSharing: the First readers page before the chapter is shared (story S1-E3-24, board D21):
 * who reads it, the three questions and "Share chapter 4 with 3 people".
 *
 * Nobody hears anything until the writer presses Share: the people picked live only on this page.
 * Who shows it: FirstReadersPage. What it calls: useFirstReaders (findPerson, run) and the check
 * for contact details that comments and messages have too.
 */
import { useRef, useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PersonalDetailsGateNote } from '@/features/privacy/components/PersonalDetailsNote';
import { usePersonalDetailsGate } from '@/features/privacy/hooks/usePersonalDetailsCheck';
import { chapterPhrase, unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import {
  FirstReadersError,
  type FirstReaderPerson,
  type FirstReadersPageData,
} from '../api/firstReaders';
import { asFirstReadersError, type FirstReadersState } from '../hooks/useFirstReaders';
import { useProblemText } from '../hooks/useProblemText';
import { useRatingTick } from '../hooks/useRatingTick';
import { useThreeQuestions } from '../hooks/useThreeQuestions';
import { asSentence } from '../lib/asSentence';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

import { AddReaderField, addReaderFieldId } from './AddReaderField';
import { QuestionFields } from './QuestionFields';
import { RatingTick } from './RatingTick';
import { ReaderRow, WhoReadsHeading } from './ReaderRow';

/** What the page's two states need. */
export interface SharingProps {
  page: FirstReadersPageData;
  state: FirstReadersState;
  /** The writer's own username, for "Follows @lia.writes". */
  writerHandle: string;
  unit: ChapterUnit;
  /** Called after the chapter was shared or the sharing stopped, so the focus goes to the top. */
  onDone: () => void;
}

/**
 * The people picked so far, before anything is sent.
 *
 * @returns people; add(username), which answers why someone can't be added; remove(username)
 */
function usePickedPeople(page: FirstReadersPageData, state: FirstReadersState) {
  const [people, setPeople] = useState<FirstReaderPerson[]>([]);

  /** Asks the database whether this person may be added, then puts them in the list. */
  async function add(handle: string): Promise<FirstReadersError | null> {
    const isPicked = people.some((person) => person.handle.toLowerCase() === handle.toLowerCase());
    if (isPicked) return null;
    if (people.length >= page.limit) return new FirstReadersError('full');
    try {
      const person = await state.findPerson(handle);
      if (person === null) return new FirstReadersError('cannot_add', handle);
      setPeople((current) => [...current, person]);
      return null;
    } catch (error) {
      return asFirstReadersError(error);
    }
  }

  return {
    people,
    add,
    remove: (handle: string) =>
      setPeople((current) => current.filter((person) => person.handle !== handle)),
  };
}

/** "Follows @lia.writes", or "Gets a request first" for someone who doesn't follow the writer. */
function PickedPersonRow(props: {
  person: FirstReaderPerson;
  writerHandle: string;
  onRemove: () => void;
}) {
  const { t } = useFirstReadersTranslation();
  const meta = props.person.follows
    ? t('who.follows', { handle: props.writerHandle })
    : t('who.getsRequest');
  return <ReaderRow person={props.person} meta={meta} onRemove={props.onRemove} />;
}

/** "Who reads it": the people picked so far and the field that adds the next one. */
function PickPeople(props: {
  page: FirstReadersPageData;
  picked: ReturnType<typeof usePickedPeople>;
  writerHandle: string;
  missingMessage?: string;
}) {
  const { page, picked } = props;
  const headingRef = useRef<HTMLHeadingElement>(null);
  const { people } = picked;

  /** Takes someone out; the focus goes to the heading, because their row is gone. */
  function remove(handle: string) {
    picked.remove(handle);
    headingRef.current?.focus();
  }

  return (
    <section aria-labelledby="first-readers-who" className="flex flex-col gap-4">
      <WhoReadsHeading count={people.length} limit={page.limit} headingRef={headingRef} />
      {people.length > 0 && (
        <ul className="m-0 list-none border-t border-border p-0">
          {people.map((person) => (
            <PickedPersonRow
              key={person.handle}
              person={person}
              writerHandle={props.writerHandle}
              onRemove={() => remove(person.handle)}
            />
          ))}
        </ul>
      )}
      <AddReaderField
        suggestions={page.suggestions.filter(
          (person) => !people.some((one) => one.handle === person.handle),
        )}
        onAdd={picked.add}
        missingMessage={props.missingMessage}
      />
    </section>
  );
}

/**
 * The form's state and its main press.
 *
 * @returns the people, questions, tick and check for contact details; problem; isAlone, true after a
 *   press with nobody picked; share()
 */
function useSharingForm({ page, state, onDone }: SharingProps) {
  const { t } = useFirstReadersTranslation();
  const picked = usePickedPeople(page, state);
  const fields = useThreeQuestions([
    t('questions.first'),
    t('questions.second'),
    t('questions.third'),
  ]);
  const tick = useRatingTick();
  const [wasSentAlone, setWasSentAlone] = useState(false);
  const [problem, setProblem] = useState<FirstReadersError | null>(null);
  const hasNobody = picked.people.length === 0;

  /** Shares the chapter, or says why not. */
  async function sendNow() {
    const handles = picked.people.map((person) => person.handle);
    const refusal = await state.run({ kind: 'share', handles, questions: fields.questions });
    setProblem(refusal);
    if (refusal === null) onDone();
  }
  const gate = usePersonalDetailsGate({ text: fields.questions.join('\n'), sendNow });

  /** Someone to read, three questions and the rating's tick are needed first. */
  function share() {
    setWasSentAlone(hasNobody);
    if (hasNobody) {
      document.getElementById(addReaderFieldId)?.focus();
      return;
    }
    if (fields.areWritten() && tick.isConfirmed()) gate.submit();
  }

  return { picked, fields, tick, gate, problem, share, isAlone: wasSentAlone && hasNobody };
}

/** "Share chapter 4 with 3 people", or "Share chapter 4" while nobody is picked. */
function useShareWords(page: FirstReadersPageData, unit: ChapterUnit, count: number): string {
  const { t } = useFirstReadersTranslation();
  const keys =
    count === 0
      ? { numbered: 'share.numberedAlone', named: 'share.namedAlone' }
      : { numbered: 'share.numbered', named: 'share.named' };
  return asSentence(chapterPhrase(t, page.chapter.place, keys, { count, ...unitContext(unit) }));
}

/**
 * Renders the form.
 *
 * @returns the people, the questions, the rating's tick and the buttons
 */
export function StartSharing(props: SharingProps) {
  const { page, state, unit } = props;
  const { t } = useFirstReadersTranslation();
  const problemText = useProblemText();
  const form = useSharingForm(props);
  const shareWords = useShareWords(page, unit, form.picked.people.length);
  return (
    <div className="flex min-w-0 flex-col gap-10">
      <PickPeople
        page={page}
        picked={form.picked}
        writerHandle={props.writerHandle}
        missingMessage={form.isAlone ? t('who.alone') : undefined}
      />
      <QuestionFields fields={form.fields} onEdit={form.gate.close} />
      <RatingTick tick={form.tick} page={page} unit={unit} />
      <PersonalDetailsGateNote gate={form.gate} isSending={state.isBusy} />
      {form.problem !== null && <Notice tone="error">{problemText(form.problem)}</Notice>}
      <ButtonRow>
        <Button onClick={form.share} disabled={state.isBusy}>
          {shareWords}
        </Button>
        <Link
          to={`/write/s/${page.story.slug}/c/${page.chapter.code}?publish=now`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('share.back')}
        </Link>
      </ButtonRow>
    </div>
  );
}
