/**
 * HubEmptySection: a Writers' hub section with nothing in it yet (HUBMATCH-5; Robert, decision of
 * 28 Nov 2026, 20:18 UTC: "every hub section stays while empty").
 *
 * The section keeps its heading and its place on the page, with one quiet line in the body size
 * saying what will show there; no buttons, no adverts and no placeholders. It fills itself once
 * staff add something, because each section shows this only while its list is empty.
 * Who shows it: HubSpotlight (as a lilac box in the side column), HubSessions and HubCalls.
 * What it calls: nothing; the words come from the caller.
 */
import { cn } from '@/lib/utils';

/** What the empty section shows. */
export interface HubEmptySectionProps {
  /** The heading's id, which names the section for screen readers. */
  headingId: string;
  /** The section's heading, as it reads when the section is full. */
  heading: string;
  /** 'main' for a main-column section (type-h2), 'side' for a lilac box in the side column. */
  size?: 'main' | 'side';
  /** A line under the heading that stays even while empty (Calls for submissions keeps its). */
  intro?: string;
  /** The one quiet line saying what will show here. */
  line: string;
}

/**
 * Renders the heading and the quiet line.
 *
 * @param props - see HubEmptySectionProps
 * @returns the section
 */
export function HubEmptySection({
  headingId,
  heading,
  size = 'main',
  intro,
  line,
}: HubEmptySectionProps) {
  return (
    <section
      aria-labelledby={headingId}
      className={cn('flex flex-col gap-3', size === 'side' && 'rounded-card bg-tint p-6')}
    >
      {/* Step 1: the heading (and the intro some sections keep), as when the section is full. */}
      <div className="flex flex-col gap-1">
        <h2
          id={headingId}
          className={cn('m-0 text-ink-heading', size === 'side' ? 'type-subheading' : 'type-h2')}
        >
          {heading}
        </h2>
        {intro !== undefined && <p className="m-0 type-meta text-ink-muted">{intro}</p>}
      </div>
      {/* Step 2: the one quiet line. */}
      <p className="m-0 type-body text-ink-muted">{line}</p>
    </section>
  );
}
