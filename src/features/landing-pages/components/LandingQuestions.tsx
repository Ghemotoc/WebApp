/**
 * LandingQuestions: a landing page's Questions block as board A10 of the website new look draws
 * it ("Before you start", NEWLOOK-3d): the heading on the left from 1024 px with the contact line
 * under it ("Anything else goes to hello@…"), and on the right the questions, each one that opens
 * and closes with the same arrow as the home page's questions (S1-E11-103; + and − before), a
 * hairline between them, the first one open.
 *
 * Each question is a native details and summary pair, so it opens with a click, Enter or Space
 * and screen readers announce it as expanded or collapsed without any script. The answer is the
 * CMS's safe Markdown subset (CmsMarkdown). The contact address comes from the brand settings
 * (names are settings, not code). Since LANDING-FIX-1a the block also carries schema.org FAQPage
 * data, so search engines can show its questions, as the home page and Help centre already do.
 * Who shows it: LandingBlockView. What it calls: CmsMarkdown, wordsOf, brand and
 * faqStructuredDataOf.
 */

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import { brand } from '@/config/brand';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { faqStructuredDataOf, structuredDataText } from '@/features/website/lib/faqStructuredData';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { questionsOf, wordsOf } from '../lib/blocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs. */
interface LandingQuestionsProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** Stands in for the address while the sentence is translated, so it can be split around it. */
const addressMarker = '\u2063address\u2063';

/**
 * The line under the heading that names the contact address, as a mail link (board A10). The
 * sentence is translated with a marker where the address goes and split around it, so the link
 * always holds the address itself: a screen reader reads it and it is never an empty link (axe
 * link-name; Trans had left the link empty in the e2e build).
 *
 * @returns the line
 */
function ContactLine({ language }: { language: LandingLanguage }) {
  const { t } = useLandingPageTranslation();
  // Step 1: the translated sentence with the marker in place of the address.
  const sentence = t('questions.contact', {
    email: addressMarker,
    lng: language,
    interpolation: { escapeValue: false },
  });
  // Step 2: the words before and after the address; a sentence without the marker keeps it all.
  const [before, after = ''] = sentence.split(addressMarker);
  return (
    <p className="m-0 type-body text-ink-muted">
      {before}
      <a href={`mailto:${brand.contactEmail}`} className="text-link underline">
        {brand.contactEmail}
      </a>
      {after}
    </p>
  );
}

/**
 * Renders the questions block.
 *
 * @returns the section
 */
export function LandingQuestions({ block, language }: LandingQuestionsProps) {
  const items = questionsOf(block, language);
  const note = wordsOf(block, language, 'note');
  return (
    <section className="grid gap-6 lg:grid-cols-[minmax(0,2fr)_minmax(0,3fr)] lg:gap-16">
      <div className="flex flex-col gap-3">
        {/* A heading beside the questions: at most three words a line (SPLIT-HEADINGS). */}
        <h2 className="m-0 type-h2 text-ink-heading lg:type-display">
          <SplitHeadingWords heading={wordsOf(block, language, 'heading')} />
        </h2>
        <ContactLine language={language} />
        {/* S1-E11-97: a line of the page's own under it, such as a link to a Help page. */}
        {note !== '' && <CmsMarkdown markdown={note} language={language} />}
      </div>
      <div className="flex min-w-0 flex-col border-t border-hairline">
        {items.map((item, position) => (
          <details
            key={`${String(position)}-${item.question}`}
            // The first question starts open, as the board draws "Is it free?".
            open={position === 0}
            className="group border-b border-hairline"
          >
            <summary className="flex cursor-pointer list-none min-h-16 items-center justify-between gap-4 py-4 text-ink-heading [&::-webkit-details-marker]:hidden">
              <span className="type-long font-semibold text-ink-heading">{item.question}</span>
              {/* The arrow turns over while the question is open, as in QuestionList on the home
                  page. Decoration only: details tells screen readers whether it is open. */}
              <ChevronDownIcon
                aria-hidden="true"
                size={20}
                className="shrink-0 transition-transform group-open:rotate-180 motion-reduce:transition-none"
              />
            </summary>
            <div className="pb-4 text-ink-muted">
              <CmsMarkdown markdown={item.answer} language={language} />
            </div>
          </details>
        ))}
      </div>
      {/* The questions as data for search engines; a script of type JSON is never run. */}
      {items.length > 0 && (
        <script type="application/ld+json">{structuredDataText(faqStructuredDataOf(items))}</script>
      )}
    </section>
  );
}
