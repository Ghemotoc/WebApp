/**
 * GuideSteps: a guide's intro and numbered steps (story GUIDES-2; redrawn in S1-E11-123 to board
 * A13n-Guide, the look Robert approved on 28 Dec 2026).
 *
 * The intro and each step's body are the article text, Inter 18/30 in the body color (CmsMarkdown
 * isArticle), and stop at 66 characters a line. Each step heading (h2) carries its number in a
 * yellow circle (dark grey at night), 44 px, 36 px on phones; the number is for the eye only, so
 * each step also has an id ("step-1") that the contents link to and useStepInView watches.
 * A step's visual blocks stand between its paragraphs (GuideStepBody, S1-E11-126).
 * Who shows it: GuideReading. What it calls: CmsMarkdown, GuideStepBody, withBrand.
 */
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';
import type { GuideStep } from '@/schemas/guides';

import { stepAnchor } from '../lib/stepAnchors';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideStepBody } from './GuideStepBody';

/**
 * One numbered step heading.
 *
 * @param props.number - the step's number, from 1
 * @param props.heading - the step's words
 * @returns the h2
 */
function StepHeading({ number, heading }: { number: number; heading: string }) {
  return (
    <h2 className="m-0 flex items-start gap-3 type-h2 text-ink-heading md:gap-4 md:type-title">
      <span
        aria-hidden="true"
        className="grid size-9 shrink-0 place-items-center rounded-full bg-card-yellow type-long font-heading font-semibold text-on-card md:size-11 md:type-subheading md:text-on-card"
      >
        {number}
      </span>
      <span className="min-w-0 pt-px wrap-anywhere md:pt-1">{withBrand(heading)}</span>
    </h2>
  );
}

/** What the steps need. */
interface GuideStepsProps {
  /** The guide's opening paragraphs, before the first step. */
  intro: string;
  steps: readonly GuideStep[];
  /** The guide's language, for the words and the Markdown bodies. */
  language: string;
}

/**
 * Renders the intro and the steps.
 *
 * @param props.intro - the opening paragraphs
 * @param props.steps - the steps, in order
 * @param props.language - the guide's language
 * @returns the article text
 */
export function GuideSteps({ intro, steps, language }: GuideStepsProps) {
  const { t } = useGuidesTranslation();
  return (
    <div className="flex flex-col gap-12 md:gap-16">
      <CmsMarkdown markdown={intro} language={language} isArticle />
      <ol
        aria-label={t('guides.steps')}
        className="m-0 flex list-none flex-col gap-12 p-0 md:gap-16"
      >
        {steps.map((step, index) => (
          <li
            key={`${index}-${step.heading}`}
            id={stepAnchor(index + 1)}
            {...languageAttributes(language)}
            // Under 1200 px a step opened from the bar stops below the header and the bar.
            className="flex scroll-mt-16 flex-col gap-5 min-[1200px]:scroll-mt-0"
          >
            <StepHeading number={index + 1} heading={step.heading} />
            <GuideStepBody step={step} language={language} />
          </li>
        ))}
      </ol>
    </div>
  );
}
