/**
 * ReadingGoalBox: "Only you see this" in the Library, with the reading goal (boards C01 and C08,
 * kit .lbox and .goal; engagement idea 4, approved by Robert on 4 Dec 2026: opt-in and private).
 *
 * - No goal yet (board C08): an empty ring at 0/5, "No reading goal yet", "Optional. Pick what to
 *   read and how many." and "Set a goal".
 * - A goal (board C01): the ring, "3 of 5 stories this month" and "Reading goal · Change goal",
 *   with the story form named between them when the goal counts only one form.
 * Both buttons open ReadingGoalForm as a pop-over under them; closing it gives the focus back.
 * The board draws the reader level beside the goal; it is a feature of its own and joins this box
 * in its own pull request. Staff switch the goal off on Staff › Hub (flag reading_goal), and the
 * box goes with it.
 * Who shows it: LibraryPage, after the bookshelves. What it calls: useReadingGoal,
 * ReadingGoalRing and ReadingGoalForm.
 */
import { useRef, useState, type RefObject } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import type { ReadingGoal } from '../api/readingGoal';
import { useReadingGoal } from '../hooks/useReadingGoal';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { ReadingGoalForm } from './ReadingGoalForm';
import { ReadingGoalRing } from './ReadingGoalRing';

/** The pop-over's id, named by the opening button's aria-controls. */
const popId = 'reading-goal-pop';

/** The goal board C08 shows before one is set: an empty ring at 0/5. */
const startingGoal = 5;

/** What the words beside the ring need. */
interface GoalWordsProps {
  readingGoal: ReadingGoal;
  isOpen: boolean;
  openerRef: RefObject<HTMLButtonElement | null>;
  onOpen: () => void;
}

/** "No reading goal yet", the line under it and "Set a goal" (board C08). */
function NoGoalWords({ isOpen, openerRef, onOpen }: Omit<GoalWordsProps, 'readingGoal'>) {
  const { t } = useLibraryTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-2">
      <p className="m-0 type-label font-semibold text-ink-heading">{t('goal.noneTitle')}</p>
      <p className="m-0 type-meta text-ink-muted">{t('goal.noneBody')}</p>
      <span>
        <Button
          ref={openerRef}
          type="button"
          variant="secondary"
          size="small"
          aria-expanded={isOpen}
          aria-controls={popId}
          onClick={onOpen}
        >
          {t('goal.set')}
        </Button>
      </span>
    </div>
  );
}

/** "3 of 5 stories this month" and "Reading goal · Change goal" (board C01). */
function GoalWords({ readingGoal, isOpen, openerRef, onOpen }: GoalWordsProps) {
  const { t } = useLibraryTranslation();
  const goal = readingGoal.goal;
  if (goal === null) return null;
  // The form only when the goal counts one: "Reading goal · Poetry · Change goal".
  const label =
    goal.form === null ? t('goal.label') : `${t('goal.label')} · ${t(`goal.forms.${goal.form}`)}`;
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <p className="m-0 type-label font-semibold text-ink-heading">
        {t('goal.progress', { done: readingGoal.finishedThisMonth, count: goal.storiesPerMonth })}
      </p>
      <p className="m-0 type-meta text-ink-muted">
        {label} ·{' '}
        <button
          ref={openerRef}
          type="button"
          className="cursor-pointer border-0 bg-transparent p-0 text-link underline"
          aria-expanded={isOpen}
          aria-controls={popId}
          onClick={onOpen}
        >
          {t('goal.change')}
        </button>
      </p>
    </div>
  );
}

/** The ring, the words and, while open, the pop-over. */
function GoalRow({ readingGoal }: { readingGoal: ReadingGoal }) {
  const [isOpen, setIsOpen] = useState(false);
  const openerRef = useRef<HTMLButtonElement | null>(null);
  const goal = readingGoal.goal;

  /** Closes the pop-over and puts the focus back on the button that opened it. */
  function close() {
    setIsOpen(false);
    openerRef.current?.focus();
  }

  const wordsProps = { isOpen, openerRef, onOpen: () => setIsOpen(!isOpen) };
  return (
    <div className="relative tmc-goal">
      <ReadingGoalRing
        done={goal === null ? 0 : readingGoal.finishedThisMonth}
        goal={goal?.storiesPerMonth ?? startingGoal}
      />
      {goal === null ? (
        <NoGoalWords {...wordsProps} />
      ) : (
        <GoalWords readingGoal={readingGoal} {...wordsProps} />
      )}
      {isOpen && <ReadingGoalForm id={popId} current={goal} onClose={close} />}
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the section, or nothing while loading or while staff switched the goal off
 */
export function ReadingGoalBox() {
  const { t } = useLibraryTranslation();
  const { readingGoal, loadFailed } = useReadingGoal();
  if (loadFailed) return <Notice tone="error">{t('goal.loadFailed')}</Notice>;
  if (readingGoal === null || !readingGoal.isShown) return null;
  return (
    <section
      aria-labelledby="library-only-you"
      className="flex flex-col gap-3 rounded-card border border-hairline bg-paper p-6"
    >
      <h2 id="library-only-you" className="eyebrow m-0">
        {t('goal.heading')}
      </h2>
      <GoalRow readingGoal={readingGoal} />
    </section>
  );
}
