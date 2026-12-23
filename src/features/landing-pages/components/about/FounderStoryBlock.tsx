/**
 * FounderStoryBlock: the founder's story on the About us page (ABOUT-3, board v5.8; Robert,
 * 19 Dec 2026, 15:21-15:25 UTC): on yellow, his photo beside a pull quote in Literata with
 * raspberry quotation marks, the rest of his story in his own voice, and "Robert · Founder".
 * The quote is the section's heading, so the page keeps one heading order.
 * The photo is the one Robert sent (public/about/robert.webp); staff write its description. Under
 * 1024 px, where it stands above the quote, it sits in the middle of the box (Robert, 23 Dec 2026;
 * S1-E11-89).
 * Who draws it: AboutBlockView. What it calls: paragraphsOf() and quotationMarksOf() (Romanian
 * opens with „; S1-E11-86).
 */
import { quotationMarksOf } from '@/lib/quotationMarks';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { paragraphsOf } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

/**
 * Renders the section.
 *
 * @returns the section
 */
export function FounderStoryBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const words = (field: string) => wordsOf(block, language, field);
  const role = words('role');
  const marks = quotationMarksOf(language);
  return (
    <section className="grid items-center gap-8 rounded-card bg-card-yellow p-6 text-on-card sm:p-14 lg:grid-cols-[380px_minmax(0,1fr)] lg:gap-14">
      <img
        src="/about/robert.webp"
        alt={words('photo_alt')}
        width={760}
        height={1013}
        className="mx-auto h-auto w-full max-w-80 rounded-card lg:mx-0 lg:max-w-none"
      />
      <blockquote className="m-0 flex min-w-0 flex-col">
        <h2 className="m-0 font-heading type-heading text-ink-heading sm:type-title lg:type-display">
          <span className="text-link">{marks.opening}</span>
          {words('quote')}
          <span className="text-link">{marks.closing}</span>
        </h2>
        <div className="mt-6 flex flex-col gap-4">
          {paragraphsOf(words('body')).map((paragraph) => (
            <p key={paragraph} className="m-0 type-long text-ink">
              {paragraph}
            </p>
          ))}
        </div>
        <cite className="mt-6 block font-semibold text-ink-heading not-italic">
          {words('name')}
          {role !== '' && <span className="font-normal text-ink-muted"> · {role}</span>}
        </cite>
      </blockquote>
    </section>
  );
}
