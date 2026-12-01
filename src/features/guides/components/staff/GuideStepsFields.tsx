/**
 * GuideStepsFields: a guide's intro and its numbered steps, each a heading and a short text in the
 * safe Markdown subset with a preview (story GUIDES-4; staff board S11; at most ten steps,
 * guideLimits).
 *
 * Who shows it: GuideForm. What it calls: the website editors' CountedField and MarkdownField.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { MarkdownField } from '@/features/website/components/staff/MarkdownField';
import { languageAttributes } from '@/lib/text-direction';
import { guideLimits, type GuideStep } from '@/schemas/guides';

import { guideFieldIdOf } from '../../lib/guideForm';

import type { GuideFieldsProps } from './guideFieldsProps';

/** What one step needs. */
interface StepFieldsProps extends GuideFieldsProps {
  step: GuideStep;
  /** Counted from 1, as the database names the step's fields ("steps.2.heading"). */
  number: number;
}

/**
 * One step: its heading, its text and Remove.
 *
 * @returns the step's fields
 */
function StepFields({
  guide,
  step,
  number,
  language,
  labelOf,
  problemOf,
  onChange,
}: StepFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const path = `steps.${number}`;
  const change = (next: GuideStep) =>
    onChange({
      ...guide,
      steps: guide.steps.map((old, index) => (index === number - 1 ? next : old)),
    });
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <CountedField
        id={guideFieldIdOf(`${path}.heading`)}
        label={labelOf(`${path}.heading`)}
        value={step.heading}
        limit={guideLimits.stepHeading}
        {...languageAttributes(language)}
        serverProblem={problemOf(`${path}.heading`)}
        onChange={(heading) => change({ ...step, heading })}
      />
      <MarkdownField
        id={guideFieldIdOf(`${path}.body`)}
        label={labelOf(`${path}.body`)}
        value={step.body}
        limit={guideLimits.stepBody}
        rows={5}
        language={language}
        serverProblem={problemOf(`${path}.body`)}
        onChange={(body) => change({ ...step, body })}
      />
      <div>
        <Button
          variant="text"
          aria-label={t('removeStepLabel', { number })}
          onClick={() =>
            onChange({ ...guide, steps: guide.steps.filter((_, index) => index !== number - 1) })
          }
        >
          {t('removeStep')}
        </Button>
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
  const { guide, language, labelOf, problemOf, onChange } = props;
  const stepsProblem = problemOf('steps');
  return (
    <>
      <MarkdownField
        id={guideFieldIdOf('intro')}
        label={labelOf('intro')}
        value={guide.intro}
        limit={guideLimits.intro}
        rows={6}
        language={language}
        serverProblem={problemOf('intro')}
        onChange={(intro) => onChange({ ...guide, intro })}
      />
      <section aria-labelledby="guide-steps-heading" className="flex flex-col gap-4">
        <h3 id="guide-steps-heading" className="m-0 font-heading text-lg font-bold text-heading">
          {labelOf('steps')}
        </h3>
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {guide.steps.map((step, index) => (
            // Steps have no id of their own; their place is what the database names them by.
            <StepFields key={index} {...props} step={step} number={index + 1} />
          ))}
        </ol>
        <div className="flex flex-col gap-1">
          <Button
            id={guideFieldIdOf('steps')}
            variant="secondary"
            disabled={guide.steps.length >= guideLimits.steps}
            aria-describedby={stepsProblem === null ? undefined : 'guide-steps-error'}
            onClick={() =>
              onChange({ ...guide, steps: [...guide.steps, { heading: '', body: '' }] })
            }
          >
            {t('addStep')}
          </Button>
          {stepsProblem !== null && (
            <p id="guide-steps-error" className="m-0 text-sm text-destructive">
              {tWebsite(`problems.${stepsProblem}`, { defaultValue: tWebsite('problems.invalid') })}
            </p>
          )}
        </div>
      </section>
    </>
  );
}
