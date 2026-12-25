/**
 * SettingsRow: one row of a Story settings box as board D07 draws it (NEWLOOK-7a; kit `.srow`):
 * the setting's name in the label type with a meta line under it on the left, and its control
 * (a drop-down, a segmented track or a switch) on the right. Under about 560 px of room the
 * control wraps under the words, so nothing is squeezed.
 *
 * The words carry ids (`<id>-label`, `<id>-hint`) so the control can name itself from them
 * (aria-labelledby, aria-describedby) and a screen reader hears the same name and line the
 * eye reads.
 * Who uses it: StoryStatusSection (Status, Who can comment), StoryWhoCanReadSection's row,
 * StorySwitch, StoryCategoryRow, StoryRatingRow and StoryAiRow on StorySettingsPage.
 * What it calls: nothing; it lays out what it is given.
 */
import type { ReactNode } from 'react';

import { settingsRowHintId, settingsRowLabelId } from '../lib/settingsRowIds';

/** What a row needs. */
export interface SettingsRowProps {
  /** Starts the ids of the name and the line, which must be unique on the page. */
  id: string;
  label: string;
  /** The meta line under the name; left out when the row needs none. */
  hint?: ReactNode;
  /** The control at the right. */
  children: ReactNode;
}

/**
 * Renders the row.
 *
 * @returns the words at the left and the control at the right
 */
export function SettingsRow({ id, label, hint, children }: SettingsRowProps) {
  return (
    <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-3">
      <div className="flex min-w-0 flex-1 basis-80 flex-col gap-1">
        <span id={settingsRowLabelId(id)} className="type-label font-semibold text-ink-heading">
          {label}
        </span>
        {hint !== undefined && (
          <p id={settingsRowHintId(id)} className="m-0 max-w-none type-meta text-ink-muted">
            {hint}
          </p>
        )}
      </div>
      {/* max-w-full: a long option shortens inside the row on a phone (S1-E18-37). */}
      <div className="flex max-w-full shrink-0 items-center gap-2">{children}</div>
    </div>
  );
}
