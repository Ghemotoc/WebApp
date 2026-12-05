/**
 * LandingQuestions: a landing page's Questions block as board A10 of the website new look draws
 * it ("Before you start", NEWLOOK-3d): the heading on the left from 1024 px with the contact line
 * under it ("Anything else goes to hello@…"), and on the right the questions, each one that opens
 * and closes with + and −, a hairline between them, the first one open.
 *
 * Each question is a native details and summary pair, so it opens with a click, Enter or Space
 * and screen readers announce it as expanded or collapsed without any script. The answer is the
 * CMS's safe Markdown subset (CmsMarkdown). The contact address comes from the brand settings
 * (names are settings, not code).
 * Who shows it: LandingBlockView. What it calls: CmsMarkdown, wordsOf and brand.
 */
import type { ReactNode } from 'react';
import { Trans } from 'react-i18next';

import { brand } from '@/config/brand';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs. */
interface LandingQuestionsProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * The plus or minus at the right of a question: decoration only, since details already tells
 * screen readers whether it is open.
 *
 * @returns the two signs, one shown at a time
 */
function OpenSign() {
  return (
    <span aria-hidden="true" className="shrink-0 font-heading type-heading text-ink-heading">
      <span className="group-open:hidden">+</span>
      <span className="hidden group-open:inline">−</span>
    </span>
  );
}

/**
 * The mail link inside the contact line. Trans fills in its children (the
 * address), so the link always has words a screen reader can read.
 *
 * @returns the link
 */
function ContactMailLink({ children }: { children?: ReactNode }) {
  return (
    <a href={`mailto:${brand.contactEmail}`} className="text-link">
      {children}
    </a>
  );
}

/**
 * The line under the heading that names the contact address, as a mail link.
 *
 * @returns the line
 */
function ContactLine({ language }: { language: LandingLanguage }) {
  const { t } = useLandingPageTranslation();
  return (
    <p className="m-0 type-body text-ink-muted">
      <Trans
        t={t}
        i18nKey="questions.contact"
        values={{ email: brand.contactEmail }}
        tOptions={{ lng: language }}
        components={{ link: <ContactMailLink /> }}
      />
    </p>
  );
}

/**
 * Renders the questions block.
 *
 * @returns the section
 */
export function LandingQuestions({ block, language }: LandingQuestionsProps) {
  const items = block[language].items ?? [];
  return (
    <section className="grid gap-6 lg:grid-cols-[minmax(0,2fr)_minmax(0,3fr)] lg:gap-16">
      <div className="flex flex-col gap-3">
        <h2 className="m-0 type-h2 text-ink-heading lg:type-display">
          {wordsOf(block, language, 'heading')}
        </h2>
        <ContactLine language={language} />
      </div>
      <div className="flex min-w-0 flex-col border-t border-hairline">
        {items.map((item, position) => (
          <details
            key={`${String(position)}-${item.question}`}
            // The first question starts open, as the board draws "Is it free?".
            open={position === 0}
            className="group border-b border-hairline"
          >
            <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-4 [&::-webkit-details-marker]:hidden">
              <span className="type-long font-semibold text-ink-heading">{item.question}</span>
              <OpenSign />
            </summary>
            <div className="pb-4 text-ink-muted">
              <CmsMarkdown markdown={item.answer} language={language} />
            </div>
          </details>
        ))}
      </div>
    </section>
  );
}
