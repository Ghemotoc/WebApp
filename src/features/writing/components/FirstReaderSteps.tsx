/**
 * FirstReaderSteps: "Three steps to a first reader", the side column of the empty Write page
 * (board D04, NEWLOOK-7a; user story 5.4).
 *
 * A lined box on the page colour (the kit's .lbox: 1 px line, 16 px corners, 24 px inside) with
 * the kicker and three numbered steps: each number sits in a small lilac square (the kit's
 * .ticks.num .n: 28 px, the hero fill and line; its 8 px corner drawn at the 6 px step of the
 * corner scale, docs/board-fixes.md), then the step in bold and its line in meta type.
 * Who shows it: WriteEmptyState. What it calls: nothing beyond the translations.
 */
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** The three steps, in order; their words live under firstStory.steps in yourWriting.json. */
const stepKeys = ['write', 'publish', 'readers'] as const;

/**
 * One numbered step.
 *
 * @param props.number - the step's place, from 1
 * @param props.stepKey - which step's words to show
 * @returns the list item
 */
function Step({ number, stepKey }: { number: number; stepKey: (typeof stepKeys)[number] }) {
  const { t } = useYourWritingTranslation();
  return (
    <li className="flex items-start gap-3">
      <span
        aria-hidden="true"
        className="grid size-7 shrink-0 place-items-center rounded-cover border border-hero-line bg-hero type-label text-ink-heading"
      >
        {number}
      </span>
      <div className="flex min-w-0 flex-col">
        <p className="m-0 type-label text-ink-heading">
          {t(`yourWriting:firstStory.steps.${stepKey}.title`)}
        </p>
        <p className="m-0 type-meta">{t(`yourWriting:firstStory.steps.${stepKey}.line`)}</p>
      </div>
    </li>
  );
}

/**
 * Renders the side column.
 *
 * @returns the aside with its box
 */
export function FirstReaderSteps() {
  const { t } = useYourWritingTranslation();
  return (
    <aside
      aria-label={t('yourWriting:firstStory.steps.label')}
      className="flex min-w-0 flex-col gap-5"
    >
      <section className="flex flex-col gap-3 rounded-card border border-border bg-page p-6">
        <p className="m-0 type-kicker">{t('yourWriting:firstStory.steps.kicker')}</p>
        <ol className="m-0 flex list-none flex-col gap-3 p-0">
          {stepKeys.map((stepKey, index) => (
            <Step key={stepKey} number={index + 1} stepKey={stepKey} />
          ))}
        </ol>
      </section>
    </aside>
  );
}
