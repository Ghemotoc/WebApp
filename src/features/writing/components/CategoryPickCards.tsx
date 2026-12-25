/**
 * CategoryPickCards: "What are you writing?", the four category cards of the new story's first
 * step (board D16, NEWLOOK-7a; Robert, 27 Nov 2026: nothing picked at first).
 *
 * Four pick cards in two columns (one under 600 px), in the board's order: Fiction, Non-fiction,
 * Poetry, Plays. One choice out of four, so the cards are a radio group (Sasha, DESIGN, 25 Dec
 * 2026; S1-E3-23): Tab lands on the picked card, or on the first while none is picked, and the
 * arrow keys move the choice, as on the cover picker. Each card has the category's line icon, its
 * name and a line saying what the pick changes. The picked card gets the 2 px Revolver edge, the
 * lilac fill and a filled check at the right; the others show no empty box, which looked like
 * something to tick.
 * Pressing Next with nothing picked shows "Pick one to go on." under the cards (FieldProblem) and
 * the group says it is invalid.
 * Who shows it: NewStoryCategoryStep. What it calls: ActionIcon, CheckIcon and FieldProblem.
 */
import { useId, type KeyboardEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import { CheckIcon } from '@/components/icons/CheckIcon';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { cn } from '@/lib/utils';

import type { StoryCategory } from '../api/stories';

/** The board's order, and each category's icon. */
const categoryIcons: Record<string, ActionIconName> = {
  fiction: 'fiction',
  nonfiction_essays: 'nonfiction',
  poetry: 'poetry',
  plays: 'plays',
};

/** Where each category sits on the board (unknown ones go last, in the list's order). */
function boardOrder(slug: string): number {
  const index = Object.keys(categoryIcons).indexOf(slug);
  return index === -1 ? Number.MAX_SAFE_INTEGER : index;
}

/** What the cards need. */
export interface CategoryPickCardsProps {
  /** The heading the group is named by. */
  headingId: string;
  categories: StoryCategory[];
  /** The picked category's slug, or '' while none is picked. */
  value: string;
  onChange: (slug: string) => void;
  /** "Pick one to go on.", once Next was pressed with nothing picked. */
  errorMessage: string | undefined;
}

/** What one card needs. */
interface PickCardProps {
  id: string;
  slug: string;
  isPicked: boolean;
  /** True for the one card the Tab key lands on (roving tab index). */
  isTabStop: boolean;
  onPick: () => void;
  onKeyDown: (event: KeyboardEvent<HTMLButtonElement>) => void;
}

/** One card, a radio button drawn as a card. */
function PickCard({ id, slug, isPicked, isTabStop, onPick, onKeyDown }: PickCardProps) {
  const { t } = useTranslation('writing');
  return (
    <button
      id={id}
      type="button"
      role="radio"
      aria-checked={isPicked}
      tabIndex={isTabStop ? 0 : -1}
      onClick={onPick}
      onKeyDown={onKeyDown}
      className={cn(
        'grid cursor-pointer grid-cols-[auto_minmax(0,1fr)_auto] content-start items-start gap-x-4 gap-y-1 rounded-card p-4 text-left text-ink-heading',
        isPicked ? 'border-2 border-chip-on bg-hero' : 'border border-control-border bg-page',
      )}
    >
      {/* The icon sits centred on the name's 24 px line (kit .pk > .i). */}
      <span className="row-span-2 flex h-6 items-center">
        <ActionIcon name={categoryIcons[slug] ?? 'book'} size={20} />
      </span>
      <span className="type-long font-semibold">
        {t(`categories.${slug}`, { defaultValue: slug })}
      </span>
      {/* The check's place stays kept on the other cards, so no word moves when one is picked. */}
      <span
        aria-hidden="true"
        className={cn(
          'col-start-3 row-start-1 grid size-6 place-items-center rounded-cover bg-chip-on text-chip-on-text',
          !isPicked && 'invisible',
        )}
      >
        <CheckIcon size={14} />
      </span>
      <span className="col-start-2 type-meta">
        {t(`newStory.categoryCards.${slug}`, { defaultValue: '' })}
      </span>
    </button>
  );
}

/**
 * Renders the cards.
 *
 * @returns the group of four cards and, after a press of Next with none picked, the problem line
 */
export function CategoryPickCards({
  headingId,
  categories,
  value,
  onChange,
  errorMessage,
}: CategoryPickCardsProps) {
  // The board's order, whatever order the categories come in from the database.
  const ordered = [...categories].sort((a, b) => boardOrder(a.slug) - boardOrder(b.slug));
  const problemId = 'story-category-problem';
  const groupId = useId();
  const pickedIndex = ordered.findIndex((category) => category.slug === value);

  /** Arrow keys move the choice, round from the last card to the first; the picked one is focused. */
  function handleKeyDown(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
    if (step === undefined) return;
    event.preventDefault();
    const next = (index + step + ordered.length) % ordered.length;
    const category = ordered[next];
    if (category === undefined) return;
    onChange(category.slug);
    document.getElementById(`${groupId}-${next}`)?.focus();
  }

  return (
    <div className="flex flex-col gap-2">
      <div
        role="radiogroup"
        aria-required="true"
        aria-labelledby={headingId}
        aria-describedby={errorMessage === undefined ? undefined : problemId}
        // Read by useWizardArrival too, which takes a refused Next here (S1-E3-19).
        aria-invalid={errorMessage === undefined ? undefined : true}
        className="grid gap-3 sm:grid-cols-2"
      >
        {ordered.map((category, index) => (
          <PickCard
            key={category.slug}
            id={`${groupId}-${index}`}
            slug={category.slug}
            isPicked={index === pickedIndex}
            isTabStop={index === Math.max(pickedIndex, 0)}
            onPick={() => onChange(category.slug)}
            onKeyDown={(event) => handleKeyDown(event, index)}
          />
        ))}
      </div>
      <FieldProblem id={problemId} isShown={errorMessage !== undefined}>
        {errorMessage}
      </FieldProblem>
    </div>
  );
}
