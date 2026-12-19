/**
 * AboutSectionHeading: a section's h2 and its optional introduction on the About us page
 * (ABOUT-3, board v5.8): left-aligned like every heading on this page (Robert, 19 Dec 2026,
 * 16:21 UTC: "don't centre"), 16 px between heading and introduction.
 * Who draws it: the About blocks. What it calls: nothing.
 */

/** What the heading needs. */
interface AboutSectionHeadingProps {
  id?: string;
  heading: string;
  intro?: string;
}

/**
 * Renders the heading and introduction.
 *
 * @returns the heading block
 */
export function AboutSectionHeading({ id, heading, intro = '' }: AboutSectionHeadingProps) {
  return (
    <div className="flex flex-col gap-4">
      <h2 id={id} className="m-0 type-h2 text-ink-heading lg:type-title">
        {heading}
      </h2>
      {intro !== '' && <p className="m-0 type-long text-ink">{intro}</p>}
    </div>
  );
}
