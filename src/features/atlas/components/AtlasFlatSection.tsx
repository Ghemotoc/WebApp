/**
 * AtlasFlatSection: one part of a Story Atlas page (redrawn in NEWLOOK-8a as board E21 draws
 * them).
 *
 * Two looks. "plain", on the paper: the heading (Literata 24/30) with anything at its right (a
 * save note), a short muted note under it when given, then the content 16 px apart, with no line
 * or box ("Story details", "Character fields"). "box", in At a glance's right column: a white box
 * with the #E4DCD3 edge, 20 px in, the heading in Literata 20/26 and the content 12 px apart (the
 * kit's .lbox: "Characters", "Chapters").
 * Who uses it: the at-a-glance parts (StoryDetailsSection, LinkedProjectSection,
 * CharacterFieldsSection, CastAtAGlance and RecentChaptersList). What it calls: nothing.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** What a flat section needs. */
export interface AtlasFlatSectionProps {
  /** The heading's id, which names the section for screen readers. */
  headingId: string;
  /** The heading's words. */
  heading: string;
  /** A short muted line under the heading ("Edited recently"); left out when not given. */
  note?: string;
  /** Something at the heading's right, such as a save note. */
  aside?: ReactNode;
  /** "plain" on the paper (the default), "box" in the right column. */
  look?: 'plain' | 'box';
  /** The section's content. */
  children: ReactNode;
}

/**
 * Renders the section.
 *
 * @returns a section with a hairline on top, its heading and its content
 */
export function AtlasFlatSection({
  headingId,
  heading,
  note,
  aside,
  look = 'plain',
  children,
}: AtlasFlatSectionProps) {
  const isBox = look === 'box';
  return (
    <section
      aria-labelledby={headingId}
      className={cn(
        'flex min-w-0 flex-col',
        isBox ? 'gap-3 rounded-card border border-border bg-editor-paper p-5' : 'gap-4',
      )}
    >
      <div className="flex flex-col gap-1">
        <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-1">
          <h2
            id={headingId}
            className={cn(
              'm-0 break-words text-ink-heading',
              isBox ? 'type-subheading' : 'type-heading',
            )}
          >
            {heading}
          </h2>
          {aside}
        </div>
        {note !== undefined && <p className="m-0 type-meta">{note}</p>}
      </div>
      {children}
    </section>
  );
}
