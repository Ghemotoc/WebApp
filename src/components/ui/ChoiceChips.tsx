/**
 * ChoiceChips: pick one of a few choices, drawn as chips (story S1-E3-01; DoD pill system).
 *
 * Where Chip is one switch (aria-pressed), this is a group where exactly one is chosen: a
 * radiogroup of role="radio" buttons, as the boards draw language, category, status and rating
 * (NewStory 4.2, class .tmc-chip with role="radio"). Keyboard: Tab reaches the chosen chip, the
 * arrow keys move the choice, Space or Enter picks the focused one (the ARIA radio pattern).
 * Look: the same as Chip (the new look, NEWLOOK-1a: a 12 px rounded rectangle, white with the
 * control edge, Inter 600 13/18, 36 px tall with a 44 px touch target; the chosen one Revolver
 * with a tick, never colour alone). A disabled choice is dashed and greyed, as on the
 * board's "coming" languages. The `tiles` look (NEWLOOK-10, board G05's .clpick) draws each
 * choice as a 104 by 88 px tile with its figure big over its unit ("2" over "points"), chosen in
 * Revolver; the accessible name stays the whole label.
 * The `narrow` look keeps 12 px at the sides of a chip under 600 px, so a short row stays on one line
 * when the tick moves from one chip to another. Under 360 px the chips without a tick are as wide as
 * with one, because there even two long words share a line only until the tick comes.
 * Who uses it: the new story form (language, category) and story settings; later Discover's
 * sort and the rating picker (S1-E3-06), the reader's reading settings (S1-E4-02) and the card on
 * the page Where to post (S1-E20-26).
 */
import { useId, type KeyboardEvent, type ReactNode } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';
import { languageAttributes } from '@/lib/text-direction';

/** One choice in the group. */
export interface ChoiceOption {
  value: string;
  label: string;
  /** A small coloured dot before the label (the board's category chips). */
  dotColour?: string;
  isDisabled?: boolean;
  /** The option's own language when it differs from the page (WCAG 3.1.2). */
  lang?: string;
  /** For the tiles look: the big figure ("2") and the word under it ("points"). */
  figure?: string;
  unit?: string;
}

/** How the choices are drawn. */
type ChoiceLook = 'chips' | 'narrow' | 'tiles';

/** What a ChoiceChips group needs. */
interface ChoiceChipsBaseProps {
  isLabelVisible?: boolean;
  /** Shows the visible label as an eyebrow (the eyebrow style), as form section labels are drawn. */
  isLabelEyebrow?: boolean;
  options: ChoiceOption[];
  /** Chips (the default), chips that are narrower on a phone, or big tiles with a figure (board G05). */
  look?: ChoiceLook;
  value: string;
  onChange: (value: string) => void;
  /** Text under the chips, linked with aria-describedby (a hint or an error). */
  description?: ReactNode;
  descriptionId?: string;
}

/** The group's name: its own label, or the id of words that the screen already shows. */
export type ChoiceChipsProps = ChoiceChipsBaseProps &
  (
    | {
        /** The group's accessible name; shown on screen when isLabelVisible. */
        label: string;
        labelledBy?: undefined;
      }
    | {
        label?: undefined;
        /** The id of a title that names the group already; no label is drawn then. */
        labelledBy: string;
      }
  );

/**
 * Finds the next choice that can be picked for an arrow key, wrapping round at either end.
 *
 * @param key - the key pressed
 * @param options - the choices
 * @param currentIndex - the focused chip's index
 * @returns the index to pick, or null when the key is not an arrow key
 */
function nextIndexFor(key: string, options: ChoiceOption[], currentIndex: number): number | null {
  const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[key];
  if (step === undefined) return null;
  let index = currentIndex;
  for (let tries = 0; tries < options.length; tries += 1) {
    index = (index + step + options.length) % options.length;
    if (!options[index]?.isDisabled) return index;
  }
  return null;
}

/** The classes for a chip in each state. */
function chipClasses(isChosen: boolean, isDisabled: boolean): string {
  return cn(
    "relative inline-flex h-9 items-center justify-center gap-2 rounded-field border px-4 font-body type-meta leading-none font-semibold whitespace-nowrap after:absolute after:inset-x-0 after:top-1/2 after:h-11 after:-translate-y-1/2 after:content-['']",
    isChosen && 'border-chip-on bg-chip-on text-chip-on-text',
    !isChosen && !isDisabled && 'border-control-border bg-field text-ink-heading hover:bg-tint',
    isDisabled && 'cursor-not-allowed border-dashed border-dashed-border bg-panel text-ink-muted',
  );
}

/** The classes for a tile in each state (board G05, kit .clpick). */
function tileClasses(isChosen: boolean, isDisabled: boolean): string {
  return cn(
    'grid h-22 w-26 place-items-center content-center rounded-field border font-body type-meta',
    isChosen && 'border-chip-on bg-chip-on text-chip-on-text',
    !isChosen && !isDisabled && 'border-control-border bg-paper text-ink-heading hover:bg-tint',
    isDisabled && 'cursor-not-allowed border-dashed border-dashed-border bg-panel text-ink-muted',
  );
}

/** The classes for a choice in the group's look. */
function choiceClasses(look: ChoiceLook, isChosen: boolean, isDisabled: boolean): string {
  if (look === 'tiles') return tileClasses(isChosen, isDisabled);
  return cn(
    chipClasses(isChosen, isDisabled),
    look === 'narrow' && 'max-[600px]:px-3',
    // On the smallest phones every chip has the room of a tick already, so no row breaks anew.
    look === 'narrow' && !isChosen && 'max-[360px]:px-6',
  );
}

/** What a tile or chip shows: the big figure over its unit, or the tick and the label. */
function ChipContent({
  option,
  isChosen,
  isTile,
}: {
  option: ChoiceOption;
  isChosen: boolean;
  isTile: boolean;
}) {
  if (isTile && option.figure !== undefined && option.unit !== undefined) {
    return (
      <>
        <b className="type-title">{option.figure}</b> <span>{option.unit}</span>
      </>
    );
  }
  return (
    <>
      {isChosen && <CheckIcon />}
      {option.dotColour !== undefined && (
        <span
          aria-hidden="true"
          className="inline-block size-2.5 rounded-full"
          style={{ backgroundColor: option.dotColour }}
        />
      )}
      {option.label}
    </>
  );
}

/** The label's classes: hidden, plain or an eyebrow (DoD: form section labels are eyebrows). */
function labelClasses(isVisible: boolean, isEyebrow: boolean): string {
  if (!isVisible) return 'sr-only';
  if (isEyebrow) return 'eyebrow';
  return 'type-body font-semibold text-ink';
}

/** The group's own label, or nothing when a title on the screen names the group already. */
function GroupLabel({
  id,
  className,
  children,
}: {
  id: string;
  className: string;
  children: string | undefined;
}) {
  if (children === undefined) return null;
  return (
    <span id={id} className={className}>
      {children}
    </span>
  );
}

/** One chip of the group. */
function ChoiceChip({
  id,
  option,
  isChosen,
  isTabStop,
  look,
  onPick,
  onKeyDown,
}: {
  id: string;
  option: ChoiceOption;
  isChosen: boolean;
  isTabStop: boolean;
  look: ChoiceLook;
  onPick: () => void;
  onKeyDown: (event: KeyboardEvent<HTMLButtonElement>) => void;
}) {
  return (
    <button
      id={id}
      type="button"
      role="radio"
      aria-checked={isChosen}
      aria-disabled={option.isDisabled ? true : undefined}
      {...languageAttributes(option.lang)}
      tabIndex={isTabStop ? 0 : -1}
      onClick={onPick}
      onKeyDown={onKeyDown}
      className={choiceClasses(look, isChosen, option.isDisabled === true)}
    >
      <ChipContent option={option} isChosen={isChosen} isTile={look === 'tiles'} />
    </button>
  );
}

/**
 * Renders the group.
 *
 * @returns the radiogroup with its chips
 */
export function ChoiceChips({
  label,
  labelledBy,
  isLabelVisible = false,
  isLabelEyebrow = false,
  options,
  look = 'chips',
  value,
  onChange,
  description,
  descriptionId,
}: ChoiceChipsProps) {
  const generatedId = useId();
  const labelId = `${generatedId}-label`;
  const chosenIndex = options.findIndex((option) => option.value === value);

  /** Picks a choice and moves focus to its chip, so arrow keys keep working. */
  function pick(index: number) {
    const option = options[index];
    if (option === undefined || option.isDisabled) return;
    onChange(option.value);
    document.getElementById(`${generatedId}-${index}`)?.focus();
  }

  /** The arrow keys move the choice. */
  function handleKeyDown(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    const next = nextIndexFor(event.key, options, index);
    if (next === null) return;
    event.preventDefault();
    pick(next);
  }

  return (
    <div className="flex flex-col gap-2">
      <GroupLabel id={labelId} className={labelClasses(isLabelVisible, isLabelEyebrow)}>
        {label}
      </GroupLabel>
      <div
        role="radiogroup"
        aria-labelledby={labelledBy ?? labelId}
        aria-describedby={descriptionId}
        className={cn('flex flex-wrap', look === 'tiles' ? 'gap-3' : 'gap-2')}
      >
        {options.map((option, index) => (
          <ChoiceChip
            key={option.value}
            id={`${generatedId}-${index}`}
            option={option}
            isChosen={option.value === value}
            // Tab lands on the chosen chip, or the first one when nothing is chosen yet.
            isTabStop={option.value === value || (chosenIndex === -1 && index === 0)}
            look={look}
            onPick={() => pick(index)}
            onKeyDown={(event) => handleKeyDown(event, index)}
          />
        ))}
      </div>
      {description !== undefined && (
        <p id={descriptionId} className="m-0 type-meta text-ink-muted">
          {description}
        </p>
      )}
    </div>
  );
}
