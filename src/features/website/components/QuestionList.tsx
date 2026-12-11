/**
 * QuestionList: questions and answers that open one at a time (stories S1-E11-12 and S1-E5-08;
 * board Website-Home "Before you join").
 *
 * Each question is a native <details> and <summary>, so it opens by keyboard and screen readers
 * announce it as expandable without extra code. All the questions in one list share a `name`, so
 * the browser keeps only one open at a time: opening a question closes the one before (an
 * exclusive accordion; G5b, board Website-Home, where one answer shows at a time). Since
 * NEWLOOK-12b the rows follow the kit's `.hlq` (boards A02 and J25): the question in Inter 600 with
 * a chevron at the end that turns over while open, a fine line under each row and over the first. Answers are safe Markdown (CmsMarkdown). Each question's id is its key,
 * so a link such as #faq-class-space opens the right one.
 * Who uses it: WebsiteHomePage and HelpCentrePage. What it calls next: CmsMarkdown.
 */
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import type { QuestionContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';
import { withBrand } from '../lib/brandText';

import { CmsMarkdown } from './CmsMarkdown';
import { languageAttributes } from '@/lib/text-direction';

/** What the list needs. */
interface QuestionListProps {
  questions: ParsedEntry<QuestionContent>[];
  /** Shared by the list's questions so only one is open at a time; unique on the page. */
  groupName: string;
}

/**
 * Renders the questions in their order.
 *
 * @returns the list
 */
export function QuestionList({ questions, groupName }: QuestionListProps) {
  const ordered = [...questions].sort(
    (first, second) => first.content.position - second.content.position,
  );
  return (
    <ul className="m-0 flex list-none flex-col border-t border-hairline p-0">
      {ordered.map((entry) => (
        <li key={entry.entryKey} className="border-b border-hairline">
          <details
            id={`faq-${entry.entryKey}`}
            name={groupName}
            {...languageAttributes(entry.languageCode)}
            className="group"
          >
            <summary className="flex min-h-16 cursor-pointer list-none items-center justify-between gap-4 py-4 type-long font-semibold text-ink-heading">
              {withBrand(entry.content.question)}
              <ChevronDownIcon
                aria-hidden="true"
                size={20}
                className="shrink-0 transition-transform group-open:rotate-180 motion-reduce:transition-none"
              />
            </summary>
            <div className="pb-5">
              <CmsMarkdown markdown={entry.content.answer} language={entry.languageCode} />
            </div>
          </details>
        </li>
      ))}
    </ul>
  );
}
