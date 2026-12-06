/**
 * GuideContents: the "In this guide" box in a guide's side column (NEWLOOK-4d; boards A13 and A14
 * .toc of the website new look).
 *
 * A white box with the box edge, its title, and each step's heading after its number in a small
 * outlined circle, with a fine line between rows. Each row links to its step ("#step-2", the id
 * GuideSteps gives every step heading), so a reader can jump straight there; the link keeps the
 * board's look (heading colour, no underline until hovered) because the whole box is a list of
 * places on this page.
 * Who shows it: GuidePage's side column. What it calls: withBrand.
 */
import { withBrand } from '@/features/website/lib/brandText';
import type { GuideStep } from '@/schemas/guides';

import { useGuidesTranslation } from '../registerGuidesTranslations';

/** Board A13 writes each step without its closing full stop in the contents. */
function withoutFinalStop(heading: string): string {
  return heading.trim().replace(/[.。]$/u, '');
}

/**
 * Renders the box.
 *
 * @param props.steps - the guide's steps, in order
 * @returns the section, or nothing when the guide has no steps
 */
export function GuideContents({ steps }: { steps: readonly GuideStep[] }) {
  const { t } = useGuidesTranslation();
  if (steps.length === 0) return null;
  return (
    <section
      aria-labelledby="guide-contents"
      className="flex flex-col gap-3 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="guide-contents" className="m-0 type-subheading text-ink-heading">
        {t('guides.inThisGuide')}
      </h2>
      <ol className="m-0 flex list-none flex-col p-0">
        {steps.map((step, index) => (
          <li key={`${index}-${step.heading}`} className="border-b border-border last:border-b-0">
            <a
              href={`#step-${index + 1}`}
              className="flex items-center gap-3 py-3 type-body text-ink-heading no-underline hover:underline"
            >
              <span
                aria-hidden="true"
                className="grid size-7 shrink-0 place-items-center rounded-full border border-control-border type-meta font-heading font-semibold text-ink-heading"
              >
                {index + 1}
              </span>
              <span className="min-w-0">{withBrand(withoutFinalStop(step.heading))}</span>
            </a>
          </li>
        ))}
      </ol>
    </section>
  );
}
