/**
 * GuideStepBody: a step's text with its visual blocks between the paragraphs (story S1-E11-126).
 *
 * The text stops at 66 characters a line; the blocks use the whole column.
 * Who shows it: GuideSteps. What it calls: guideStepParts, CmsMarkdown and GuideBlockView.
 */
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import type { GuideStep } from '@/schemas/guides';

import { guideStepParts } from '../lib/guideStepParts';
import { GuideBlockView } from './blocks/GuideBlockView';

/**
 * Renders the step under its heading.
 *
 * @param props.step - its text and blocks
 * @param props.language - the guide's language
 * @returns the pieces in order
 */
export function GuideStepBody({ step, language }: { step: GuideStep; language: string }) {
  return guideStepParts(step.body, step.blocks ?? []).map((part, index) =>
    part.kind === 'text' ? (
      <CmsMarkdown key={index} markdown={part.markdown} language={language} isArticle />
    ) : (
      // A little more room around a block than between two paragraphs.
      <div key={index} className="py-1">
        <GuideBlockView block={part.block} language={language} />
      </div>
    ),
  );
}
