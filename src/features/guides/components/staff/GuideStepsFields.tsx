/**
 * GuideStepsFields: a guide's intro and its numbered steps, each a heading, a text in the safe
 * Markdown subset with a preview, and its visual blocks (stories GUIDES-4 and S1-E11-125; staff board
 * S11). Any number of steps, of any length (Robert, 28 Dec 2026). A translation has the steps of the
 * English guide, so there nothing is added.
 *
 * Who shows it: GuideForm. What it calls: the website editors' CountedField and MarkdownField, and
 * GuideBlocksFields.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { MarkdownField } from '@/features/website/components/staff/MarkdownField';
import { languageAttributes } from '@/lib/text-direction';
import type { GuideStep } from '@/schemas/guides';

import { guideFieldIdOf } from '../../lib/guideForm';

import { GuideBlocksFields } from './GuideBlocksFields';
import type { GuideFieldsProps } from './guideFieldsProps';

/** What one step needs. */
interface StepFieldsProps extends GuideFieldsProps {
  step: GuideStep;
  /** Counted from 1, as the database names the step's fields ("steps.2.heading"). */
  number: number;
}

/**
 * One step: its heading, its text, its blocks and Remove.
 *
 * @returns the step's fields
 */
function StepFields(props: StepFieldsProps) {
  const { guide, step, number, language, labelOf, problemOf, onChange, englishGuide } = props;
  const { t } = useTranslation('guidesAdmin');
  const path = `steps.${number}`;
  const change = (next: GuideStep) =>
    onChange({
      ...guide,
      steps: guide.steps.map((old, index) => (index === number - 1 ? next : old)),
    });
  // Only a step the English guide doesn't have can go from a translation.
  const isEnglishStep = englishGuide !== null && number <= englishGuide.steps.length;
  return (
    <li className="border-b border-hairline pb-4">
      {/* The group's name tells a screen reader which step a "Block" or "Question 1" belongs to. */}
      <div role="group" aria-label={t('places.steps', { number })} className="flex flex-col gap-3">
        <CountedField
          id={guideFieldIdOf(`${path}.heading`)}
          label={labelOf(`${path}.heading`)}
          value={step.heading}
          {...languageAttributes(language)}
          serverProblem={problemOf(`${path}.heading`)}
          onChange={(heading) => change({ ...step, heading })}
        />
        <MarkdownField
          id={guideFieldIdOf(`${path}.body`)}
          label={labelOf(`${path}.body`)}
          value={step.body}
          rows={5}
          language={language}
          serverProblem={problemOf(`${path}.body`)}
          onChange={(body) => change({ ...step, body })}
        />
        <GuideBlocksFields
          blocks={step.blocks ?? []}
          path={`${path}.blocks`}
          language={language}
          isLocked={englishGuide !== null}
          problemOf={problemOf}
          onChange={(blocks) => change({ ...step, blocks })}
        />
        {!isEnglishStep && (
          <div>
            <Button
              variant="text"
              aria-label={t('removeStepLabel', { number })}
              onClick={() =>
                onChange({
                  ...guide,
                  steps: guide.steps.filter((_, index) => index !== number - 1),
                })
              }
            >
              {t('removeStep')}
            </Button>
          </div>
        )}
      </div>
    </li>
  );
}

/**
 * Renders the intro and the steps.
 *
 * @returns the fields
 */
export function GuideStepsFields(props: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const { guide, language, labelOf, problemOf, onChange, englishGuide } = props;
  const stepsProblem = problemOf('steps');
  return (
    <>
      <MarkdownField
        id={guideFieldIdOf('intro')}
        label={labelOf('intro')}
        value={guide.intro}
        rows={6}
        language={language}
        serverProblem={problemOf('intro')}
        onChange={(intro) => onChange({ ...guide, intro })}
      />
      <section aria-labelledby="guide-steps-heading" className="flex flex-col gap-4">
        <h3 id="guide-steps-heading" className="m-0 type-subheading text-ink-heading">
          {labelOf('steps')}
        </h3>
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {guide.steps.map((step, index) => (
            // Steps have no id of their own; their place is what the database names them by.
            <StepFields key={index} {...props} step={step} number={index + 1} />
          ))}
        </ol>
        <div className="flex flex-col gap-1">
          {englishGuide === null && (
            <Button
              id={guideFieldIdOf('steps')}
              variant="secondary"
              aria-describedby={stepsProblem === null ? undefined : 'guide-steps-error'}
              onClick={() =>
                onChange({ ...guide, steps: [...guide.steps, { heading: '', body: '' }] })
              }
            >
              {t('addStep')}
            </Button>
          )}
          {stepsProblem !== null && (
            <p id="guide-steps-error" className="m-0 type-body text-destructive">
              {tWebsite(`problems.${stepsProblem}`, { defaultValue: tWebsite('problems.invalid') })}
            </p>
          )}
        </div>
      </section>
    </>
  );
}
