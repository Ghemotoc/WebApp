/**
 * BigNumbersBlock: "Why it matters" on the About us page (ABOUT-3, board v5.8): up to four big
 * numbers in the card tints, each counting up once as it comes into view (a plain number with an
 * optional short suffix: "28", "754 m"; others such as "1 in 3" stand as written), then the
 * paragraph across the full width and the sources under it (Robert, 19 Dec 2026, 16:14 UTC).
 * Who draws it: AboutBlockView. What it calls: CountingNumber, parseNumbers(), parseSources() and
 * countableValue().
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { countableValue, parseNumbers, parseSources } from '../../lib/aboutLines';
import { aboutTintOf } from '../../lib/aboutTints';
import { wordsOf } from '../../lib/blocks';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { AboutSectionHeading } from './AboutSectionHeading';
import { CountingNumber } from './CountingNumber';

/**
 * A number as staff wrote it, counting up when it is a plain number.
 *
 * @returns the number, final for screen readers
 */
function CountingValue({ value }: { value: string }) {
  const countable = countableValue(value);
  return (
    <CountingNumber
      end={countable?.end ?? null}
      write={(count) => `${String(count)}${countable?.suffix ?? ''}`}
      finalWords={value}
      className="font-heading type-display text-ink-heading lg:type-display-2"
    />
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
