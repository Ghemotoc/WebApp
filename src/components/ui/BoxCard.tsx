/**
 * BoxCard: the Box, the first of the three kinds of card (story S1-E20-08a, design review of
 * 31 Dec 2026, system 6, board R6-Cards; approved by Robert, 31 Dec 2026).
 *
 * A Box holds a group that belongs together: the forum rules in short, a side group, "Still
 * stuck?". It is the one box surface (Isabelline by day) with 16 px corners, a thin edge, 24 px
 * inside, an 18/24 title and 15/24 text. Its action is a link or a quiet button, never the
 * raspberry one: a page has one main button, and that one stands in the page's header.
 * The other kinds are TintCard (an invitation to do one thing) and LinkRows (one of many in a
 * list). CardLoading, CardEmpty and CardFailed are the three states.
 * Who uses it: CardEmpty and CardFailed; the member pages move to it area by area (S1-E20-08b).
 * What it calls: nothing; plain markup.
 */
import { useId, type ReactNode } from 'react';

import { cn } from '@/lib/utils';

/** What a Box needs. */
export interface BoxCardProps {
  /** The title; left out only when a heading right above the box already names it. */
  title?: ReactNode;
  /** One small link at the right of the title's row, such as "Library". */
  titleAside?: ReactNode;
  /** The title's place in the page's outline: 2 (the default), or 3 under a section's own h2. */
  headingLevel?: 2 | 3;
  /** The text, list or rows inside. */
  children?: ReactNode;
  /** A link or a quiet button under the text. */
  action?: ReactNode;
  /** Classes for the box's place on the page, such as a width. Never a color, corner or padding. */
  className?: string;
}

/**
 * Renders the box. With a title it is a region that a screen reader can jump to by that name.
 *
 * @param props - see BoxCardProps
 * @returns the box
 */
export function BoxCard({
  title,
  titleAside,
  headingLevel = 2,
  children,
  action,
  className,
}: BoxCardProps) {
  const headingId = useId();
  const hasTitle = title !== undefined;
  const Heading = headingLevel === 2 ? 'h2' : 'h3';
  const Frame = hasTitle ? 'section' : 'div';
  return (
    <Frame
      aria-labelledby={hasTitle ? headingId : undefined}
      className={cn(
        'flex min-w-0 flex-col items-stretch gap-3 rounded-card border border-border bg-surface p-6 type-body text-ink',
        className,
      )}
    >
      {hasTitle && (
        // The link may take two lines: a long German one pushed a page sideways (S1-E18-37).
        <div className="flex items-baseline justify-between gap-4">
          <Heading id={headingId} className="m-0 type-card-title wrap-anywhere text-ink-heading">
            {title}
          </Heading>
          {titleAside !== undefined && <div className="min-w-0 text-right">{titleAside}</div>}
        </div>
      )}
      {children}
      {action !== undefined && <div className="flex flex-wrap items-center gap-3">{action}</div>}
    </Frame>
  );
}
