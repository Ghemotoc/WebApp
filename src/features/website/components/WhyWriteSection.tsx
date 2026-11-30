/**
 * WhyWriteSection: "Why write here" on the public home page (stories S1-E5-08 and S1-E11-06;
 * board Website-Home; bundle LOOK-2 joins the four cards into one).
 *
 * Board values: one white card with a soft border and shadow, split into four columns by thin
 * lines (two columns on tablets, one on phones), each with a heading and a short paragraph (no
 * doodles in the liquid glass design, bundle G4). Every word comes from the published CMS version.
 * The heading's sentences after the first are drawn in the look's accent (user story 1.2, board
 * A02), like the hero's second line.
 * Who uses it: WebsiteHomePage. What it calls: withBrand and splitHeadingSentences.
 */
import { useTranslation } from 'react-i18next';

import { Eyebrow } from '@/components/ui/Eyebrow';
import type { HomePageContent } from '@/schemas/websiteContent';

import { withBrand } from '../lib/brandText';
import { splitHeadingSentences } from '../lib/headingSentences';
import { languageAttributes } from '@/lib/text-direction';

/** What the section needs. */
interface WhyWriteSectionProps {
  page: HomePageContent;
  language: string;
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function WhyWriteSection({ page, language }: WhyWriteSectionProps) {
  const { t } = useTranslation();
  const heading = splitHeadingSentences(withBrand(page.whyHeading));
  return (
    <section
      aria-labelledby="why-write-heading"
      {...languageAttributes(language)}
      className="flex flex-col gap-6"
    >
      <div className="flex max-w-[760px] flex-col gap-2">
        <Eyebrow>{t('website.whyEyebrow')}</Eyebrow>
        <h2
          id="why-write-heading"
          className="m-0 type-title text-balance text-ink-heading lg:type-display"
        >
          {/* Board A02: the first sentence in the heading colour, the rest in the accent. */}
          {heading.first}
          {heading.rest !== '' && (
            <>
              {' '}
              <span className="text-accent">{heading.rest}</span>
            </>
          )}
        </h2>
      </div>
      {/* Separate glass cards with a gap between them (G5b, handoff "Public pages": "separate
          glass cards"); a plain card gets the glass rim from the shared card style. */}
      <ul className="m-0 grid list-none gap-4 p-0 md:grid-cols-2 xl:grid-cols-4">
        {page.whyCards.map((card) => {
          return (
            <li
              key={card.title}
              className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-surface p-6 shadow-card"
            >
              <h3 className="m-0 font-heading type-subheading font-bold text-ink">
                {withBrand(card.title)}
              </h3>
              <p className="m-0 type-body leading-[1.6] text-ink-muted">{withBrand(card.body)}</p>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
