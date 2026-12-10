/**
 * SheetSection: one group of the character sheet (board E23 in the new look, NEWLOOK-8a). The
 * sheet is "one long page of groups with small headings": every group is open, sits flat under a
 * fine line and has a small heading, with an optional count at the right (Relationships, "3").
 * It replaces the folding cards of CALM-9 and story 6.4, which the new-look board drops.
 *
 * The section is a region named by its heading, so "Look and voice" or "Relationships" name it.
 * Who uses it: SheetGroupSection, OwnDetailGroupSection, CustomValuesSection,
 * CharacterRelationshipsSection, CharacterWhereSection and ReaderVisibilitySection.
 * What it calls: nothing outside React.
 */
import { useId, type ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** What the section needs. */
export interface SheetSectionProps {
  /** The group's heading, which also names its region. */
  title: string;
  /** A number shown at the right of the heading (how many relationships), when there is one. */
  count?: number;
  /** Extra classes for the content's column (its gap). */
  contentClassName?: string;
  children: ReactNode;
}

/**
 * Renders the section.
 *
 * @returns a region with its small heading and its contents
 */
export function SheetSection({
  title,
  count,
  contentClassName = 'gap-4',
  children,
}: SheetSectionProps) {
  const titleId = `${useId()}-title`;
  return (
    <section
      aria-labelledby={titleId}
      className="flex min-w-0 flex-col gap-3 border-t border-hairline pt-5"
    >
      <div className="flex items-baseline justify-between gap-3">
        <h3 id={titleId} className="m-0 type-subheading wrap-anywhere text-ink-heading">
          {title}
        </h3>
        {count !== undefined && <span className="type-meta">{count}</span>}
      </div>
      <div className={cn('flex flex-col', contentClassName)}>{children}</div>
    </section>
  );
}
