/**
 * GuideSteps: a guide's intro and numbered steps, with the classic example after the first step
 * (story GUIDES-2; redrawn in NEWLOOK-4d to boards A13 and A14 .art-txt of the website new look).
 *
 * The intro and each step's body are the board's article text, Inter 18/30 in the body colour
 * (CmsMarkdown isArticle). Each step heading (h2) carries its number in a 36 px yellow circle
 * (kit --band, the yellow card colour; dark grey at night); the number is for the eye only, so
 * every step also has an id ("step-1") the side box's contents can point at. The classic example
 * is a box-surface aside: a small label, "Book, Author" as a title, the example's words and, when
 * staff gave one, a small quiet button to the book.
 * Who shows it: GuideArticle (GuidePage). What it calls: CmsMarkdown, withBrand.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import type { GuideExample, GuideStep } from '@/schemas/guides';

import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * The classic example box (board A13 .classic).
 *
 * @param props.example - the book, its author, the words and the optional link
 * @returns the aside
 */
function ExampleBox({ example }: { example: GuideExample }) {
  const { t } = useGuidesTranslation();
  // Only one of our own addresses ("/s/…") is followed; anything else stays plain text.
  const link = example.link.startsWith('/') && !example.link.startsWith('//') ? example.link : '';
  return (
    <aside
      aria-label={t('guides.exampleLabel')}
      className="flex flex-col items-start gap-2 rounded-card bg-surface px-6 py-5"
    >
      <p className="eyebrow m-0">{t('guides.exampleLabel')}</p>
      <p className="m-0 type-subheading text-ink-heading">
        {`${withBrand(example.title)}, ${withBrand(example.author)}`}
      </p>
      <p className="m-0 type-body text-ink">{withBrand(example.text)}</p>
      {link !== '' && (
        <Link to={link} className={buttonClassName({ variant: 'secondary', size: 'small' })}>
          {t('guides.readExample')}
        </Link>
      )}
    </aside>
  );
}

/**
 * One numbered step heading.
 *
 * @param props.number - the step's number, from 1
 * @param props.heading - the step's words
 * @returns the h2
 */
function StepHeading({ number, heading }: { number: number; heading: string }) {
  return (
    <h2
      id={`step-${number}`}
      className="m-0 flex scroll-mt-24 items-start gap-3 type-heading text-ink-heading"
    >
      <span
        aria-hidden="true"
        className="grid size-9 shrink-0 place-items-center rounded-full bg-card-yellow type-long font-heading font-semibold text-on-card"
      >
        {number}
      </span>
      <span className="min-w-0 pt-1">{withBrand(heading)}</span>
    </h2>
  );
}

/** What the steps need. */
interface GuideStepsProps {
  /** The guide's opening paragraphs, before the first step. */
  intro: string;
  steps: readonly GuideStep[];
  example: GuideExample | undefined;
  /** The guide's language, for the Markdown bodies. */
  language: string;
}

/**
 * Renders the intro and the steps.
 *
 * @param props.intro - the opening paragraphs
 * @param props.steps - the steps, in order
 * @param props.example - the classic example, shown after the first step when there is one
 * @param props.language - the guide's language
 * @returns the article text
 */
export function GuideSteps({ intro, steps, example, language }: GuideStepsProps) {
  const { t } = useGuidesTranslation();
  return (
    <div className="flex flex-col gap-10">
      <CmsMarkdown markdown={intro} language={language} isArticle />
      <ol aria-label={t('guides.steps')} className="m-0 flex list-none flex-col gap-10 p-0">
        {steps.map((step, index) => (
          <li key={`${index}-${step.heading}`} className="flex flex-col gap-3">
            <StepHeading number={index + 1} heading={step.heading} />
            <CmsMarkdown markdown={step.body} language={language} isArticle />
            {index === 0 && example !== undefined && <ExampleBox example={example} />}
          </li>
        ))}
      </ol>
    </div>
  );
}
