/**
 * BigNumbersBlock: "Why it matters" on the About us page (ABOUT-3, board v5.8): up to four big
 * numbers in the card tints, each counting up once as it comes into view (a plain number with an
 * optional short suffix: "28", "754 m"; others such as "1 in 3" stand as written), then the
 * paragraph across the full width and the sources under it (Robert, 19 Dec 2026, 16:14 UTC).
 * The count is for the eyes only: screen readers read the final number from the start, and with
 * less motion asked for the number never moves.
 * Who draws it: AboutBlockView. What it calls: parseNumbers(), parseSources() and countableValue().
 */
import { useEffect, useRef, useState } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { countableValue, parseNumbers, parseSources } from '../../lib/aboutLines';
import { aboutTintOf } from '../../lib/aboutTints';
import { wordsOf } from '../../lib/blocks';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { AboutSectionHeading } from './AboutSectionHeading';

/** How long a count takes, as the board's. */
const countMilliseconds = 900;

/**
 * A number that counts up from 0 once it is well in view (60% of it, as the board).
 *
 * @returns the number, final for screen readers
 */
function CountingValue({ value }: { value: string }) {
  const [shown, setShown] = useState(value);
  const element = useRef<HTMLElement>(null);
  useEffect(() => {
    const countable = countableValue(value);
    const target = element.current;
    const wantsLessMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (
      countable === null ||
      target === null ||
      wantsLessMotion ||
      !('IntersectionObserver' in window)
    )
      return;
    let frame = 0;
    // Step 1: start at 0, then step to the final number over the count's time once in view.
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries.some((entry) => entry.isIntersecting)) return;
        observer.disconnect();
        const start = performance.now();
        const step = (now: number) => {
          const share = Math.min(1, (now - start) / countMilliseconds);
          setShown(`${String(Math.round(countable.end * share))}${countable.suffix}`);
          if (share < 1) frame = requestAnimationFrame(step);
        };
        frame = requestAnimationFrame(step);
      },
      { threshold: 0.6 },
    );
    observer.observe(target);
    return () => {
      observer.disconnect();
      cancelAnimationFrame(frame);
    };
  }, [value]);
  return (
    <b ref={element} className="font-heading type-display text-ink-heading lg:type-display-2">
      <span aria-hidden="true">{shown}</span>
      <span className="sr-only">{value}</span>
    </b>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function BigNumbersBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const { t } = useLandingPageTranslation();
  const body = wordsOf(block, language, 'body');
  const sources = parseSources(wordsOf(block, language, 'sources'));
  return (
    <section className="flex flex-col">
      <AboutSectionHeading heading={wordsOf(block, language, 'heading')} />
      <ul className="m-0 mt-10 grid list-none gap-6 p-0 min-[600px]:grid-cols-2 lg:grid-cols-4">
        {parseNumbers(wordsOf(block, language, 'numbers')).map((number, position) => (
          <li
            key={number.value}
            className={`flex flex-col gap-3 rounded-card px-6 py-8 text-on-card ${aboutTintOf(position)}`}
          >
            <CountingValue value={number.value} />
            <p className="m-0 type-body text-ink">{number.words}</p>
          </li>
        ))}
      </ul>
      <div className="mt-8 flex flex-col gap-3">
        {body !== '' && <p className="m-0 max-w-none type-lead text-ink">{body}</p>}
        {sources.length > 0 && (
          <p className="m-0 max-w-none type-meta text-ink-muted">
            {t('about.sources')}{' '}
            {sources.map((source, position) => (
              <span key={source.address}>
                {position > 0 && <span aria-hidden="true"> · </span>}
                <a href={source.address} rel="noopener" className="text-link underline">
                  {source.label}
                </a>
              </span>
            ))}
          </p>
        )}
      </div>
    </section>
  );
}
