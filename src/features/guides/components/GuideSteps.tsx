/**
 * GuideSteps: a guide's numbered steps, with the classic example after the first one (story
 * GUIDES-2; board A13).
 *
 * Each step is a list item whose heading (h2) carries its number in a filled circle; the number is
 * for the eye only, because the ordered list already numbers the steps for screen readers. The
 * body is the safe Markdown subset (CmsMarkdown). The classic example is a box-surface aside with
 * a small label, the book and its author, the example's words and, when staff gave one, a link to
 * open the book. The board's left accent bar is left out (design rule: no left accent bars).
 * Who shows it: GuidePage. What it calls: CmsMarkdown, withBrand.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import type { GuideExample, GuideStep } from '@/schemas/guides';

import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * The classic example box.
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
      className="mt-2 flex flex-col gap-2 rounded-card bg-tint p-4 sm:p-6"
    >
      <p className="eyebrow m-0">{t('guides.exampleLabel')}</p>
      <p className="m-0 type-long text-ink">
        <span className="font-semibold text-ink-heading">{withBrand(example.title)}</span>
        {`, ${withBrand(example.author)}. `}
        {withBrand(example.text)}
      </p>
      {link !== '' && (
        <Link to={link} className={buttonClassName({ variant: 'text' }, 'self-start')}>
          {t('guides.readExample')}
        </Link>
      )}
    </aside>
  );
}

/** What the steps need. */
interface GuideStepsProps {
  steps: readonly GuideStep[];
  example: GuideExample | undefined;
  /** The guide's language, for the Markdown bodies. */
  language: string;
}

/**
 * Renders the steps.
 *
 * @param props.steps - the steps, in order
 * @param props.example - the classic example, shown after the first step when there is one
 * @param props.language - the guide's language
 * @returns the ordered list
 */
export function GuideSteps({ steps, example, language }: GuideStepsProps) {
  const { t } = useGuidesTranslation();
  return (
    <ol aria-label={t('guides.steps')} className="m-0 flex list-none flex-col gap-8 p-0">
      {steps.map((step, index) => (
        <li key={`${index}-${step.heading}`} className="flex flex-col gap-3">
          <h2 className="m-0 flex items-start gap-3 font-heading type-heading font-bold text-ink-heading">
            <span
              aria-hidden="true"
              className="grid size-8 shrink-0 place-items-center rounded-full bg-primary font-body type-label font-semibold text-on-primary"
            >
              {index + 1}
            </span>
            <span className="min-w-0">{withBrand(step.heading)}</span>
          </h2>
          <CmsMarkdown markdown={step.body} language={language} />
          {index === 0 && example !== undefined && <ExampleBox example={example} />}
        </li>
      ))}
    </ol>
  );
}
