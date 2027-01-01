/**
 * NameQuestions: the questions about the names, which open and close, the first one open
 * (S1-E3-28). The answers about Wikidata, AI and rare names are the ones LEGAL agreed
 * (31 Dec 2026), so their meaning doesn't change without LEGAL.
 *
 * Meanings and uncertain origins are spoken of only once a name has one (Sasha and Oscar, 1 Jan 2027).
 * Each is a native details and summary pair, as on the landing pages. The questions are also there
 * as schema.org data for search engines.
 * Who shows it: NamesPage. What it calls: faqStructuredDataOf.
 */
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import { faqStructuredDataOf, structuredDataText } from '@/features/website/lib/faqStructuredData';

import { useNamesTranslation } from '../registerNamesTranslations';

/** What the names on the page say about themselves. */
interface NameQuestionsProps {
  /** Any of them has a meaning. */
  hasMeanings: boolean;
  /** The origin of any of them is uncertain. */
  hasUncertain: boolean;
}

/** The questions in the page's order. */
const questionKeys = ['real', 'uncertain', 'ai', 'use', 'saved'] as const;

/**
 * Renders the questions.
 *
 * @returns the section
 */
export function NameQuestions({ hasMeanings, hasUncertain }: NameQuestionsProps) {
  const { t } = useNamesTranslation();
  const items = questionKeys
    .filter((key) => key !== 'uncertain' || hasUncertain)
    .map((key) => ({
      question: t(`questions.${key}.question`),
      answer:
        key === 'ai' && !hasMeanings ? t('questions.ai.answerPlain') : t(`questions.${key}.answer`),
    }));
  return (
    <section
      aria-labelledby="names-questions"
      className="grid grid-cols-[minmax(0,1fr)] gap-6 lg:grid-cols-[minmax(0,2fr)_minmax(0,3fr)] lg:gap-16"
    >
      <h2 id="names-questions" className="m-0 type-h2 text-ink-heading lg:type-display">
        <SplitHeadingWords heading={t('questions.title')} />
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
