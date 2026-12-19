/**
 * RecipePrintSheet: one recipe on one A4 page (COOK-4b, board K07). Never on screen; when the
 * reader prints (the Print button beside the steps, or the browser's own Print), the page prints
 * only this sheet: the book and recipe number, the title, the facts in one line, Ingredients in
 * the left column at the servings chosen in the scaler, Steps on the right with their times,
 * The story behind it, the allergen and diet line, and at the foot the writer's @username with
 * the web address (so a printed card finds its way back) and the food safety line in small type.
 * No bars, ads, comments or ticks reach the paper.
 *
 * It is drawn only while the page prints (the browser's beforeprint and afterprint events,
 * with flushSync so the sheet is there before the browser lays the page out), so the recipe is
 * never in the page twice. It goes into <body> through a portal, so the print styles (`.recipe-print-sheet` in
 * src/styles/index.css) can put it at the top of the first page whatever the reader's layout.
 * Who uses it: RecipeChapter. What it calls: useRecipeFacts() and ingredientAmountText().
 */
import { useEffect, useState } from 'react';
import { createPortal, flushSync } from 'react-dom';

import { brand } from '@/config/brand';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { ingredientAmountText, type AmountWords } from './recipeReading';
import { useRecipeFacts } from './useRecipeFacts';
import { useRecipeTimeWords } from './useRecipeTimeWords';

/** Where the recipe sits in its book, for the sheet's top line and foot. */
export interface RecipeBook {
  /** The story's title ("The Sunday Kitchen"). */
  title: string;
  /** The writer's @username, without the @. */
  writerHandle: string;
  /** The chapter's number among the readable chapters. */
  chapterNumber: number;
}

/** What the sheet needs. */
interface RecipePrintSheetProps {
  fields: RecipeFields;
  chapterTitle: string;
  book: RecipeBook;
  /** The servings the scaler shows now (amounts print at these). */
  recipeServes: number;
  chosenServes: number;
}

/** The ingredients, grouped under their headings, at the chosen servings. */
function PrintIngredients(props: { fields: RecipeFields; words: AmountWords }) {
  const { t } = useRecipeTranslation();
  return (
    <div>
      <h2 className="m-0 mb-2 type-subheading">{t('ingredients.heading')}</h2>
      <ul className="m-0 list-none p-0">
        {props.fields.ingredients.map((row, place) =>
          'heading' in row ? (
            <li key={place} className="pt-2 type-label font-semibold">
              {row.heading}
            </li>
          ) : (
            <li key={place} className="type-body">
              <b>{ingredientAmountText(row, props.words)}</b>{' '}
              {[row.item, row.note].filter(Boolean).join(', ')}
            </li>
          ),
        )}
      </ul>
    </div>
  );
}

/** The steps, numbered, each with its time in brackets. */
function PrintSteps({ steps }: { steps: RecipeFields['steps'] }) {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  return (
    <div>
      <h2 className="m-0 mb-2 type-subheading">{t('steps.heading')}</h2>
      <ol className="m-0 flex flex-col gap-2 pl-5">
        {steps.map((step, index) => (
          <li key={index} className="type-body">
            {step.text}
            {step.timer_minutes !== undefined && <b> ({timeWords(step.timer_minutes)})</b>}
          </li>
        ))}
      </ol>
    </div>
  );
}

/** "Contains: gluten, eggs · Vegetarian", or nothing when the writer ticked none. */
function containsText(fields: RecipeFields, t: (key: string) => string, locale: string): string {
  const allergens = fields.allergens.map((one) => t(`allergens.${one}`).toLocaleLowerCase(locale));
  const parts = [
    allergens.length > 0 ? `${t('contains')} ${allergens.join(', ')}` : '',
    ...fields.diet.map((diet) => t(`diets.${diet}`)),
  ];
  return parts.filter((part) => part !== '').join(' · ');
}

/**
 * True from the browser's beforeprint to its afterprint.
 *
 * @returns whether the page is printing now
 */
function useIsPrinting(): boolean {
  const [isPrinting, setIsPrinting] = useState(false);
  useEffect(() => {
    // flushSync: the sheet must be in the page before the browser lays it out for paper.
    const start = () => flushSync(() => setIsPrinting(true));
    const end = () => setIsPrinting(false);
    window.addEventListener('beforeprint', start);
    window.addEventListener('afterprint', end);
    return () => {
      window.removeEventListener('beforeprint', start);
      window.removeEventListener('afterprint', end);
    };
  }, []);
  return isPrinting;
}

/**
 * Renders the sheet into <body> while the page prints.
 *
 * @returns a portal holding the print-only article, or nothing on screen
 */
export function RecipePrintSheet(props: RecipePrintSheetProps) {
  const isPrinting = useIsPrinting();
  if (!isPrinting) return null;
  return <PrintSheetBody {...props} />;
}

/** The sheet itself, drawn only while printing. */
function PrintSheetBody(props: RecipePrintSheetProps) {
  const { t, i18n } = useRecipeTranslation();
  const facts = useRecipeFacts(props.fields);
  const words: AmountWords = {
    recipeServes: props.recipeServes,
    chosenServes: props.chosenServes,
    locale: i18n.language,
    unitWord: (unit) => t(`units.${unit}`),
  };
  const contains = containsText(props.fields, t, i18n.language);
  const address = `${brand.siteDomain}${window.location.pathname}`;
  return createPortal(
    <article className="recipe-print-sheet" aria-hidden="true">
      <p className="m-0 type-meta">
        {t('print.place', { book: props.book.title, number: props.book.chapterNumber })}
      </p>
      <h1 className="m-0 mt-1 type-title">{props.chapterTitle}</h1>
      <p className="m-0 mt-2 type-body">
        {facts.map((fact) => `${fact.label} ${fact.value}`).join(' · ')}
      </p>
      <div className="recipe-print-columns mt-4">
        <PrintIngredients fields={props.fields} words={words} />
        <PrintSteps steps={props.fields.steps} />
      </div>
      {props.fields.story_behind !== undefined && (
        <p className="m-0 mt-4 type-body italic">
          {t('print.quote', { text: props.fields.story_behind })}
        </p>
      )}
      {contains !== '' && <p className="m-0 mt-2 type-body">{contains}</p>}
      <footer className="recipe-print-foot mt-4 type-meta">
        <span>
          @{props.book.writerHandle} · {address}
        </span>
        <span>{t('safety.short')}</span>
      </footer>
    </article>,
    document.body,
  );
}
