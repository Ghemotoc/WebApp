/**
 * TryBand: a tinted band with words and a control on the left and what it changes in a white box
 * on the right, one under the other below 1024 px (S1-E11-92; the shape the product pages share).
 * Who shows it: RenameCastBlock. What it calls: tintClassOf.
 */
import { useId, type ReactNode } from 'react';

import type { LandingTint } from '@/schemas/landingPages';

import { tintClassOf } from '../../lib/tints';

/** What the band needs. */
interface TryBandProps {
  tint: LandingTint | undefined;
  heading: string;
  body: string;
  /** The control under the words. */
  control: ReactNode;
  /** What the control changes. */
  children: ReactNode;
}

/**
 * Renders the band.
 *
 * @returns the section
 */
export function TryBand({ tint, heading, body, control, children }: TryBandProps) {
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className={`grid items-center gap-8 rounded-card px-4 py-8 sm:p-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)] lg:gap-14 lg:p-16 ${tintClassOf(tint)}`}
    >
      <div className="flex min-w-0 flex-col gap-6">
        <h2
          id={headingId}
          className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
        >
          {heading}
        </h2>
        {body !== '' && <p className="m-0 type-lead text-ink">{body}</p>}
        {control}
      </div>
      <div className="min-w-0 rounded-card bg-paper p-4 sm:p-6 lg:min-h-[390px]">{children}</div>
    </section>
  );
}
