/**
 * ForumIconTile: the 40 px box-colored square that holds a forum's icon (S1-E20-28; Look: 12 px
 * corners, no border, icon 22, ink by day and white at night).
 * Who calls it: ForumRow, ForumGroupList. What it calls: ForumIcon.
 */
import { ForumIcon } from './ForumIcon';

/**
 * Draws the tile; a screen reader skips it.
 *
 * @param props.name - the forum's icon
 * @returns the tile
 */
export function ForumIconTile({ name }: { name: string }) {
  return (
    <span
      aria-hidden="true"
      className="flex size-10 shrink-0 items-center justify-center rounded-field bg-surface text-ink-heading"
    >
      <ForumIcon name={name} />
    </span>
  );
}
