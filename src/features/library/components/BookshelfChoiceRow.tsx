/**
 * BookshelfChoiceRow: one bookshelf in the "Add to a bookshelf" panel (bundle CALM-4; redrawn as
 * board C03 in NEWLOOK-6).
 *
 * What it shows: the bookshelf's colour swatch (its band's colour in the Library), its name,
 * "4 of 10" under it ("6 of 10 · this story is on it" once the story is), and at the end a 36 px
 * + that puts the story on it, or a pressed tick that takes it off. A full bookshelf the story is not on says "10 of 10 · Full"
 * with a lock in place of the +, never in red, and can't be pressed. The button shows the choice
 * at once and goes back if the change doesn't save, so it never feels stuck while the answer
 * travels.
 * Who uses it: AddToReadingList. What it calls: the onChange it is given
 * (set_story_in_reading_list() through useReadingListActions).
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';

import type { StoryListChoice } from '../api/readingLists';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/** What a row needs. */
export interface BookshelfChoiceRowProps {
  choice: StoryListChoice;
  /** How many books one bookshelf holds (reading_list_stories_max). */
  places: number;
  /** Saves the change; rejects when it didn't save (the panel says why). */
  onChange: (listId: string, isIn: boolean) => Promise<void>;
  /** The bookshelf's place in the reader's list, for its colour (lilac, sky, yellow in turn). */
  index: number;
}

/** The swatches' colours, the same as the Library's bands (BookshelfBand). */
const swatchColours = ['bg-card-lilac', 'bg-card-sky', 'bg-card-yellow'] as const;

/**
 * The 36 px button at the end of the row (kit .pop .addb): a + with the control edge, or, pressed,
 * a tick on the selected Revolver fill; a full bookshelf's lock is dashed.
 */
const buttonClasses =
  'inline-flex size-9 shrink-0 items-center justify-center rounded-field border border-control-border text-ink-heading hover:bg-tint aria-pressed:border-chip-on aria-pressed:bg-chip-on aria-pressed:text-chip-on-text aria-disabled:cursor-not-allowed aria-disabled:border-dashed aria-disabled:border-dashed-border aria-disabled:text-ink-muted aria-disabled:hover:bg-transparent';

/**
 * The end button's name and icon: + to add, a tick to take off, a lock on a full bookshelf.
 *
 * @returns the accessible name and the icon's name
 */
function buttonLook(
  t: ReturnType<typeof useLibraryTranslation>['t'],
  name: string,
  state: { isOn: boolean; isLocked: boolean },
): { label: string; icon: 'plus' | 'check' | 'lock' } {
  if (state.isLocked) return { label: t('lists.add.fullLabel', { name }), icon: 'lock' };
  if (state.isOn) return { label: t('lists.add.removeLabel', { name }), icon: 'check' };
  return { label: t('lists.add.addLabel', { name }), icon: 'plus' };
}

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function BookshelfChoiceRow({ choice, places, onChange, index }: BookshelfChoiceRowProps) {
  const { t } = useLibraryTranslation();
  // What the reader just chose, until the saved value arrives (null: show the saved value).
  const [chosen, setChosen] = useState<boolean | null>(null);
  const isOn = chosen ?? choice.hasStory;
  // A full bookshelf takes no new book; one already on it can still come off.
  const isFull = choice.bookCount >= places;
  const isLocked = isFull && !isOn;
  const count = { filled: choice.bookCount, count: places };

  /** Shows the choice, saves it, and goes back to the saved value either way. */
  function toggle() {
    if (isLocked) return;
    setChosen(!isOn);
    onChange(choice.id, !isOn)
      .catch(() => undefined)
      .finally(() => setChosen(null));
  }

  const { label, icon } = buttonLook(t, choice.name, { isOn, isLocked });
  const fullness = isFull ? t('lists.add.rowFull', count) : t('lists.add.rowCount', count);
  const howFull = isOn ? t('lists.add.rowOn', { count: fullness }) : fullness;

  return (
    <li className="flex min-h-11 items-center gap-3 border-t border-hairline py-3">
      <span
        aria-hidden="true"
        className={`h-8 w-6 shrink-0 rounded-cover border border-hairline ${swatchColours[index % swatchColours.length]}`}
      />
      <span className="flex min-w-0 flex-1 flex-col">
        {/* "anywhere" lets a name that is one long word wrap inside a phone's width (GAPS-6). */}
        <span className="type-label [overflow-wrap:anywhere] text-ink-heading">{choice.name}</span>
        <span className="type-meta text-ink-muted">{howFull}</span>
      </span>
      <button
        type="button"
        className={buttonClasses}
        aria-label={label}
        aria-pressed={isLocked ? undefined : isOn}
        aria-disabled={isLocked ? 'true' : undefined}
        onClick={toggle}
      >
        <ActionIcon name={icon} size={16} />
      </button>
    </li>
  );
}
