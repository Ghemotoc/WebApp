/**
 * PageQuestions: the questions at the end of a public page, which open and close, the first one
 * open (S1-E3-28; a part of its own since S1-E11-129, for names and prompts).
 *
 * Each is a native details and summary pair, as on the landing pages. The questions are also there
 * as schema.org data for search engines.
 * Who shows it: NameQuestions and PromptQuestions. What it calls: faqStructuredDataOf.
 */
import { useId } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';

import { faqStructuredDataOf, structuredDataText } from '../lib/faqStructuredData';

/** What the section needs. */
interface PageQuestionsProps {
  heading: string;
  items: { question: string; answer: string }[];
}

/**
 * Renders the questions.
 *
 * @returns the section
 */
export function PageQuestions({ heading, items }: PageQuestionsProps) {
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className="grid grid-cols-[minmax(0,1fr)] gap-6 lg:grid-cols-[minmax(0,2fr)_minmax(0,3fr)] lg:gap-16"
    >
      <h2 id={headingId} className="m-0 type-h2 text-ink-heading lg:type-display">
        <SplitHeadingWords heading={heading} />
      </h2>
      <div className="flex min-w-0 flex-col border-t border-hairline">
        {items.map((item, position) => (
          <details
            key={item.question}
            open={position === 0}
            className="group border-b border-hairline"
          >
            <summary className="flex min-h-16 cursor-pointer list-none items-center justify-between gap-4 py-4 text-ink-heading [&::-webkit-details-marker]:hidden">
              <span className="type-long font-semibold text-ink-heading">{item.question}</span>
              <ChevronDownIcon
                aria-hidden="true"
                size={20}
                className="shrink-0 transition-transform group-open:rotate-180 motion-reduce:transition-none"
              />
            </summary>
            <p className="m-0 pb-4 type-body text-ink-muted">{item.answer}</p>
          </details>
        ))}
      </div>
      <script type="application/ld+json">{structuredDataText(faqStructuredDataOf(items))}</script>
    </section>
  );
}
