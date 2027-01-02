/**
 * PassagePaper: a passage on story paper with the raspberry bookmark at its top right and a big
 * quotation mark behind the words (S1-E11-85, the drawing Robert approved on 23 Dec 2026).
 *
 * Who shows it: LandingPassagePanel on the home page, and GuessPreview, where a writer sees how a
 * paragraph looks in the game (S1-E11-114). What it calls: PassageLines.
 */
import { useId, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { PassageLines } from '@/components/ui/PassageLines';

/** What the paper needs. */
export interface PassagePaperProps {
  /** The words, as their writer wrote them. */
  passage: string;
  /** Names the card for screen readers only. */
  label: string;
  /** What stands under the words: the guess, or the source. */
  children: ReactNode;
}

/**
 * Renders the paper.
 *
 * @returns the card
 */
export function PassagePaper({ passage, label, children }: PassagePaperProps) {
  const { t } = useTranslation();
  const labelId = useId();
  return (
    <article
      aria-labelledby={labelId}
      className="@container relative overflow-hidden rounded-card bg-story-paper px-5 py-6 sm:p-8"
    >
      {/* The bookmark: small, its notch on the card's top edge (the cover ribbon rule). */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-8 h-[43px] w-4 bg-link [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)]"
      />
      {/* The label names the card for screen readers only: no eyebrow on the page (Robert,
          14 Dec 2026, 09:17 UTC; canvas V109 drops "A passage from…"). */}
      <p id={labelId} className="sr-only">
        {label}
      </p>
      {/* The mark is a picture of a quotation, so screen readers skip it. */}
      <span aria-hidden="true" className="landing-quote-mark" data-look-exempt>
        {t('website.landing.quoteMark')}
      </span>
      <blockquote
        className="landing-passage relative m-0 mb-6 min-h-40 pt-8 font-story text-ink-heading sm:min-h-44"
        data-look-exempt
      >
        <PassageLines passage={passage} />
      </blockquote>
      {children}
    </article>
  );
}
