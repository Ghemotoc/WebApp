/**
 * SpaceFormCard: a space form's card with its eyebrow, heading and intro (bundle FORUMS-2, part a,
 * redrawn in G8b; S1-E8-06; boards SpaceNew and SpaceSettings).
 *
 * The page's main card (headingLevel 'h1') follows the boards' page header: the eyebrow, the page
 * title in Funnel Display at up to 72 px and the lead line sit above a glass card with 28 px
 * corners, up to 760 px wide, that holds the form. Every other card on the page (headingLevel
 * 'h2') carries its heading inside it, with an eyebrow when it adds something; since NEWLOOK-9b
 * (board F10) it is drawn as the settings layout's box (the kit's .setcard, as SettingsBox): an
 * Isabelline box with 16 px corners, no edge or shadow, the heading in the heading type and the
 * intro as a meta line.
 * Who uses it: NewSpacePage and SpaceSettingsPage (the settings form, then the welcome note,
 * logo, banner picture and Moderators cards, each with a second-level heading of its own).
 */
import type { ReactNode } from 'react';

import { Eyebrow } from '@/components/ui/Eyebrow';

/** What the card needs. */
interface SpaceFormCardProps {
  /** The small label above the heading, or nothing when it would only repeat the heading (COPY-1). */
  eyebrow?: string;
  title: string;
  /** The line under the heading, or nothing. */
  intro?: string;
  /** The page's main card has the h1; a second card on the page passes 'h2' and its own ID. */
  headingLevel?: 'h1' | 'h2';
  headingId?: string;
  children: ReactNode;
}

/** The page's main card (NewSpacePage's refusals): the older card, up to 760 px wide. */
const cardClasses =
  'flex max-w-[760px] flex-col gap-6 rounded-card border border-border bg-surface p-4 shadow-card md:p-8';

/** A box of the settings layout (board F10, the kit's .setcard; SettingsBox draws the same). */
const boxClasses = 'flex min-w-0 scroll-mt-6 flex-col gap-4 rounded-card bg-surface px-6 py-6';

/**
 * Renders the card.
 *
 * @returns the section with the heading and what goes inside
 */
export function SpaceFormCard({
  eyebrow,
  title,
  intro,
  headingLevel = 'h1',
  headingId = 'space-form-heading',
  children,
}: SpaceFormCardProps) {
  // The page's title sits above its card, as on the boards.
  if (headingLevel === 'h1') {
    return (
      <section aria-labelledby={headingId} className="flex flex-col gap-6">
        <header className="flex max-w-[760px] flex-col gap-2">
          {eyebrow !== undefined && <Eyebrow>{eyebrow}</Eyebrow>}
          <h1 id={headingId} className="page-title">
            {title}
          </h1>
          {intro !== undefined && (
            <p className="m-0 type-long leading-relaxed text-ink-muted">{intro}</p>
          )}
        </header>
        <div className={cardClasses}>{children}</div>
      </section>
    );
  }
  return (
    <section aria-labelledby={headingId} className={boxClasses}>
      <div className="flex flex-col gap-1">
        {eyebrow !== undefined && <Eyebrow>{eyebrow}</Eyebrow>}
        <h2 id={headingId} className="m-0 type-heading">
          {title}
        </h2>
        {intro !== undefined && <p className="m-0 type-meta text-ink-muted">{intro}</p>}
      </div>
      {children}
    </section>
  );
}
