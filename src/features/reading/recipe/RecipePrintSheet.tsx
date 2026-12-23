/**
 * RecipePrintSheet: one recipe on one A4 page (COOK-4b, board K07). Never on screen; when the
 * reader prints (the Print button beside the steps, or the browser's own Print), the page prints
 * only this sheet, laid out by RecipeSheet at the servings chosen in the scaler. No bars, ads,
 * comments or ticks reach the paper.
 *
 * It is drawn only while the page prints (the browser's beforeprint and afterprint events,
 * with flushSync so the sheet is there before the browser lays the page out), so the recipe is
 * never in the page twice. It goes into <body> through a portal, so the print styles (`.recipe-print-sheet` in
 * src/styles/index.css) can put it at the top of the first page whatever the reader's layout.
 * Who uses it: RecipeChapter. What it calls: RecipeSheet.
 */
import { useEffect, useState } from 'react';
import { createPortal, flushSync } from 'react-dom';

import { brand } from '@/config/brand';
import type { RecipeFields } from '@/schemas/layoutFields';

import { RecipeSheet, type RecipeBook } from './RecipeSheet';

export type { RecipeBook } from './RecipeSheet';

/** What the sheet needs. */
interface RecipePrintSheetProps {
  fields: RecipeFields;
  chapterTitle: string;
  book: RecipeBook;
  /** The servings the scaler shows now (amounts print at these). */
  recipeServes: number;
  chosenServes: number;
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
  const address = `${brand.siteDomain}${window.location.pathname}`;
  return createPortal(
    <article className="recipe-print-sheet" aria-hidden="true">
      <RecipeSheet {...props} address={address} />
    </article>,
    document.body,
  );
}
