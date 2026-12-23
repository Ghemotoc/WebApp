/**
 * HowToSheet: one how-to laid out for one A4 page of the printed book (COOK-4d, board K07b: "a
 * how-to prints the same way with its safety notes"): the book and guide number, the title, the
 * facts in one line (difficulty, time, makes), Materials and Tools in the left column, Steps on
 * the right with each step's check line, the safety notes, The story behind it, and at the foot
 * the writer's @username with the web address.
 * Who uses it: BookPrintSheet. What it calls: materialAmountText(), materialName() and
 * useRecipeTimeWords().
 */
import type { HowToFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { materialAmountText, materialName } from './howToReading';
import type { RecipeBook } from './RecipeSheet';
import { useRecipeTimeWords } from './useRecipeTimeWords';

/** What the sheet needs. */
interface HowToSheetProps {
  fields: HowToFields;
  chapterTitle: string;
  book: RecipeBook;
  /** The chapter's web address without https://, printed at the foot. */
  address: string;
}

/**
 * The facts the writer filled in, as "Difficulty Easy · Time 4 h · Makes one stool".
 *
 * @returns the line's parts, possibly none
 */
function useHowToFactParts(fields: HowToFields): string[] {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  const facts: Array<[string, string | undefined]> = [
    ['difficulty', fields.difficulty && t(`howTo.levels.${fields.difficulty}`)],
    ['time', fields.total_minutes === undefined ? undefined : timeWords(fields.total_minutes)],
    ['makes', fields.makes],
  ];
  return facts
    .filter((pair): pair is [string, string] => pair[1] !== undefined && pair[1] !== '')
    .map(([key, value]) => `${t(`howTo.facts.${key}`)} ${value}`);
}

/** Materials with their amounts, then the tools, for the left column. */
function PrintMaterials({ fields }: { fields: HowToFields }) {
  const { t, i18n } = useRecipeTranslation();
  return (
    <div>
      <h2 className="m-0 mb-2 type-subheading">{t('howTo.materials')}</h2>
      <ul className="m-0 list-none p-0">
        {fields.materials.map((row, place) => (
          <li key={place} className="type-body">
            <b>{materialAmountText(row, i18n.language)}</b> {materialName(row)}
          </li>
        ))}
      </ul>
      {fields.tools.length > 0 && (
        <>
          <h2 className="m-0 mb-2 mt-4 type-subheading">{t('howTo.tools')}</h2>
          <ul className="m-0 list-none p-0">
            {fields.tools.map((tool, place) => (
              <li key={place} className="type-body">
                {tool}
              </li>
            ))}
          </ul>
        </>
      )}
    </div>
  );
}

/** The steps, numbered, each with its check line. */
function PrintHowToSteps({ steps }: { steps: HowToFields['steps'] }) {
  const { t } = useRecipeTranslation();
  return (
    <div>
      <h2 className="m-0 mb-2 type-subheading">{t('howTo.steps')}</h2>
      <ol className="m-0 flex flex-col gap-2 pl-5">
        {steps.map((step, index) => (
          <li key={index} className="type-body">
            {step.text}
            {step.check !== undefined && <i> {t('howTo.check', { check: step.check })}</i>}
          </li>
        ))}
      </ol>
    </div>
  );
}

/**
 * Renders the page's words (no wrapper: BookPrintSheet puts it on its own page).
 *
 * @returns the how-to's printed page
 */
export function HowToSheet(props: HowToSheetProps) {
  const { t } = useRecipeTranslation();
  const facts = useHowToFactParts(props.fields);
  return (
    <>
      <p className="m-0 type-meta">
        {t('book.guidePlace', { book: props.book.title, number: props.book.chapterNumber })}
      </p>
      <h1 className="m-0 mt-1 type-title">{props.chapterTitle}</h1>
      {facts.length > 0 && <p className="m-0 mt-2 type-body">{facts.join(' · ')}</p>}
      {props.fields.safety_notes !== undefined && (
        <p className="m-0 mt-2 type-body font-semibold">
          {t('book.safety', { notes: props.fields.safety_notes })}
        </p>
      )}
      <div className="recipe-print-columns mt-4">
        <PrintMaterials fields={props.fields} />
        <PrintHowToSteps steps={props.fields.steps} />
      </div>
      {props.fields.story_behind !== undefined && (
        <p className="m-0 mt-4 type-body italic">
          {t('print.quote', { text: props.fields.story_behind })}
        </p>
      )}
      <footer className="recipe-print-foot mt-4 type-meta">
        <span>
          @{props.book.writerHandle} · {props.address}
        </span>
      </footer>
    </>
  );
}
