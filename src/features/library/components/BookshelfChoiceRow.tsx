/**
 * BookshelfChoiceRow: one bookshelf in the "Add to a bookshelf" panel (bundle CALM-4; redrawn as
 * board C03 in NEWLOOK-6, without plan limits in V86, Robert, 12 Dec 2026).
 *
 * What it shows: the bookshelf's colour swatch (its band's colour in the Library), its name,
 * "4 stories" under it ("6 stories · this story is on it" once the story is), and at the end a
 * 36 px + that puts the story on it, or a pressed tick that takes it off. Since V86 no row says how
 * full it is or locks: every member has Premium until payments exist (board E44), and if the
 * database ever refuses, the panel says why under the rows. The button shows the choice at once
 * and goes back if the change doesn't save, so it never feels stuck while the answer travels.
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
  /** Saves the change; rejects when it didn't save (the panel says why). */
  onChange: (listId: string, isIn: boolean) => Promise<void>;
  /** The bookshelf's place in the reader's list, for its colour (lilac, sky, yellow in turn). */
  index: number;
}

/** The swatches' colours, the same as the Library's bands (BookshelfBand). */
const swatchColours = ['bg-card-lilac', 'bg-card-sky', 'bg-card-yellow'] as const;

/**
 * The 36 px button at the end of the row (kit .pop .addb): a + with the control edge, or, pressed,
 * a tick on the selected Revolver fill.
 */
const buttonClasses =
  'inline-flex size-9 shrink-0 items-center justify-center rounded-field border border-control-border text-ink-heading hover:bg-tint aria-pressed:border-chip-on aria-pressed:bg-chip-on aria-pressed:text-chip-on-text';

/**
 * Renders the row.
 *
 * @returns the list item
 */
export function BookshelfChoiceRow({ choice, onChange, index }: BookshelfChoiceRowProps) {
  const { t } = useLibraryTranslation();
  // What the reader just chose, until the saved value arrives (null: show the saved value).
  const [chosen, setChosen] = useState<boolean | null>(null);
  const isOn = chosen ?? choice.hasStory;

  /** Shows the choice, saves it, and goes back to the saved value either way. */
  function toggle() {
    setChosen(!isOn);
    onChange(choice.id, !isOn)
      .catch(() => undefined)
      .finally(() => setChosen(null));
  }

  // Step 1: the button's name and icon: + to add, a tick to take off.
  const label = isOn
    ? t('lists.add.removeLabel', { name: choice.name })
    : t('lists.add.addLabel', { name: choice.name });
  // Step 2: "6 stories", the same count as the Library's band, and the note once it is on.
  const storyCount = t('lists.count', { count: choice.bookCount });
  const countLine = isOn ? t('lists.add.rowOn', { stories: storyCount }) : storyCount;

  return (
    <li className="flex min-h-11 items-center gap-3 border-t border-hairline py-3">
      <span
        aria-hidden="true"
        className={`h-8 w-6 shrink-0 rounded-cover border border-hairline ${swatchColours[index % swatchColours.length]}`}
      />
      <span className="flex min-w-0 flex-1 flex-col">
        {/* "anywhere" lets a name that is one long word wrap inside a phone's width (GAPS-6). */}
        <span className="type-label wrap-anywhere text-ink-heading">{choice.name}</span>
        <span className="type-meta text-ink-muted">{countLine}</span>
      </span>
      <button
        type="button"
        className={buttonClasses}
        aria-label={label}
        aria-pressed={isOn}
        onClick={toggle}
      >
        <ActionIcon name={isOn ? 'check' : 'plus'} size={16} />
      </button>
    </li>
  );
}
