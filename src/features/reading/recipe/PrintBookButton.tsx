/**
 * PrintBookButton: "Print the book" in a cookbook's hero (COOK-4d, board K05 hero and K07b), a
 * quiet button under Add to library for signed-in readers. Pressed, it reads every published
 * recipe and how-to (cookbook_print()), says "Preparing 26 pages" while it does, then draws
 * BookPrintSheet and opens the browser's print dialog. When printing ends (afterprint) the sheet
 * leaves the page again, so the book is never in the page except while it prints.
 *
 * The button is disabled only while the book is being read (design books item 9). A book that
 * can't be read says so in a line under the button.
 * Who uses it: StoryHeroActions, lazily, for a recipe or how-to book. What it calls:
 * fetchCookbookPrint() and BookPrintSheet.
 */
import { useCallback, useEffect, useState } from 'react';

import { Button } from '@/components/ui/Button';
import { getSupabaseClient } from '@/lib/supabase';

import { fetchCookbookPrint, type CookbookPrint } from '../api/cookbookPrint';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { BookPrintSheet } from './BookPrintSheet';
import { bookPageCount } from './bookPages';

/** What the button needs. */
interface PrintBookButtonProps {
  storySlug: string;
  /** The recipes and how-tos the story page lists, for "Preparing 26 pages". */
  chapterCount: number;
}

/**
 * Reads the book, or says why it can't.
 *
 * @param slug - the story's address
 * @returns the book
 * Errors: throws when the database can't be reached or the reader may not print the book.
 */
async function readBook(slug: string): Promise<CookbookPrint> {
  const client = await getSupabaseClient();
  if (client === null) throw new Error('The app is not connected to its database.');
  const book = await fetchCookbookPrint(client, slug);
  if (book === null || book.chapters.length === 0) throw new Error('Nothing to print.');
  return book;
}

/**
 * Prints once the book is in the page, and takes it out again when printing ends.
 *
 * @param book - the book drawn in the page, or null
 * @param clear - takes the book out of the page
 */
function usePrintWhenReady(book: CookbookPrint | null, clear: () => void): void {
  useEffect(() => {
    if (book === null) return;
    // Step 1: when the browser says printing is over, the sheet leaves the page.
    window.addEventListener('afterprint', clear, { once: true });
    // Step 2: the sheet is in the page now (effects run after the render), so print.
    window.print();
    return () => window.removeEventListener('afterprint', clear);
  }, [book, clear]);
}

/**
 * Renders the button, its error line and, while printing, the book.
 *
 * @returns the button
 */
export default function PrintBookButton({ storySlug, chapterCount }: PrintBookButtonProps) {
  const { t } = useRecipeTranslation();
  const [book, setBook] = useState<CookbookPrint | null>(null);
  const [isPreparing, setIsPreparing] = useState(false);
  const [failed, setFailed] = useState(false);
  // One function for the whole life of the button, so the effect prints once per book.
  const clearBook = useCallback(() => setBook(null), []);
  usePrintWhenReady(book, clearBook);

  // Read the book, then draw it; the effect above prints.
  const startPrinting = async () => {
    setFailed(false);
    setIsPreparing(true);
    try {
      setBook(await readBook(storySlug));
    } catch {
      setFailed(true);
    } finally {
      setIsPreparing(false);
    }
  };

  return (
    <>
      <Button
        variant="secondary"
        className="w-full"
        isLoading={isPreparing}
        onClick={() => void startPrinting()}
      >
        {isPreparing
          ? t('book.preparing', { count: bookPageCount(chapterCount) })
          : t('book.print')}
      </Button>
      {failed && (
        <p role="alert" className="m-0 type-meta text-destructive">
          {t('book.printFailed')}
        </p>
      )}
      {book !== null && <BookPrintSheet book={book} slug={storySlug} />}
    </>
  );
}
