/**
 * BookPrintSheet: the whole cookbook on paper (COOK-4d, board K07b). A title page (the book's
 * title, the writer's @username and "24 recipes · 26 pages"), then Contents (each recipe's title,
 * its total time and the page it starts on), then one recipe or how-to a page, laid out by
 * RecipeSheet and HowToSheet. Only published chapters print (cookbook_print() leaves drafts out).
 *
 * Never on screen: it goes into <body> through a portal while PrintBookButton prints, and the
 * print styles (`.recipe-print-book` in src/styles/index.css) hide everything else on the page and
 * start each part on a new page. Amounts print at the servings each recipe is written for.
 * Who uses it: PrintBookButton. What it calls: RecipeSheet, HowToSheet, totalRecipeMinutes().
 */
import { createPortal } from 'react-dom';

import { brand } from '@/config/brand';
import { totalRecipeMinutes } from '@/lib/recipe-amounts';

import type { CookbookPrint, CookbookPrintChapter } from '../api/cookbookPrint';
import { useRecipeTranslation } from '../registerRecipeTranslations';

import { bookPageCount, PAGES_BEFORE_RECIPES } from './bookPages';
import { HowToSheet } from './HowToSheet';
import { recipeServes } from './recipeReading';
import { RecipeSheet } from './RecipeSheet';
import { useRecipeTimeWords } from './useRecipeTimeWords';

/** A chapter's total time in minutes, or undefined when the writer gave none. */
function chapterMinutes(chapter: CookbookPrintChapter): number | undefined {
  if (chapter.layout === 'recipe') return totalRecipeMinutes(chapter.fields);
  return chapter.fields.total_minutes;
}

/** The title page: title, @username and the counts. */
function TitlePage({ book }: { book: CookbookPrint }) {
  const { t } = useRecipeTranslation();
  const kind = book.chapters.every((chapter) => chapter.layout === 'how_to') ? 'steps' : 'recipes';
  const count = book.chapters.length;
  return (
    <section className="recipe-print-page">
      <h1 className="m-0 type-display">{book.title}</h1>
      <p className="m-0 mt-2 type-subheading">@{book.writerHandle}</p>
      <p className="m-0 mt-4 type-body">
        {t(`contents.count.${kind}`, { count })} ·{' '}
        {t('book.pages', { count: bookPageCount(count) })}
      </p>
    </section>
  );
}

/** Contents: title, total time and page number for each chapter. */
function ContentsPage({ book }: { book: CookbookPrint }) {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  return (
    <section className="recipe-print-page">
      <h2 className="m-0 mb-4 type-title">{t('book.contents')}</h2>
      <table className="recipe-print-contents type-body">
        <tbody>
          {book.chapters.map((chapter, index) => {
            const minutes = chapterMinutes(chapter);
            return (
              <tr key={chapter.code}>
                <td>{chapter.title}</td>
                <td>{minutes === undefined ? '' : timeWords(minutes)}</td>
                <td>{index + PAGES_BEFORE_RECIPES + 1}</td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </section>
  );
}

/** One chapter on its own page. */
function ChapterPage(props: { book: CookbookPrint; chapter: CookbookPrintChapter; slug: string }) {
  const { chapter } = props;
  const place = {
    title: props.book.title,
    writerHandle: props.book.writerHandle,
    chapterNumber: chapter.number,
  };
  const address = `${brand.siteDomain}/s/${props.slug}/${chapter.code}`;
  return (
    <section className="recipe-print-page">
      {chapter.layout === 'recipe' ? (
        <RecipeSheet
          fields={chapter.fields}
          chapterTitle={chapter.title}
          book={place}
          recipeServes={recipeServes(chapter.fields)}
          chosenServes={recipeServes(chapter.fields)}
          address={address}
        />
      ) : (
        <HowToSheet
          fields={chapter.fields}
          chapterTitle={chapter.title}
          book={place}
          address={address}
        />
      )}
    </section>
  );
}

/**
 * Renders the book into <body>.
 *
 * @param props.book - what cookbook_print() sent
 * @param props.slug - the story's address, for each page's web address
 * @returns a portal holding the print-only article
 */
export function BookPrintSheet({ book, slug }: { book: CookbookPrint; slug: string }) {
  return createPortal(
    <article className="recipe-print-book" aria-hidden="true">
      <TitlePage book={book} />
      <ContentsPage book={book} />
      {book.chapters.map((chapter) => (
        <ChapterPage key={chapter.code} book={book} chapter={chapter} slug={slug} />
      ))}
    </article>,
    document.body,
  );
}
