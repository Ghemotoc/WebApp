/**
 * The grey shapes PagePlaceholder draws, one small component per page shape (skeleton screens;
 * Robert, 10 Dec 2026, 19:16 UTC, with YouTube, Medium and LinkedIn examples).
 *
 * Each shape copies the layout of the pages it stands in for, so nothing jumps when the real
 * content arrives: covers are 2:3 cover shapes, lines of text are bars, faces are circles. Every
 * block uses the `skeleton` class (src/styles/index.css): Isabelline by day, #232327 at night,
 * with the soft sweep of light that stops under "Reduce motion".
 * Who uses it: PagePlaceholder, the only caller.
 * What it calls: nothing; plain markup.
 */

/** Widths for bars of text, so a paragraph of shapes doesn't look stamped out. */
const LINE_WIDTHS = ['w-full', 'w-11/12', 'w-full', 'w-4/5', 'w-full', 'w-2/3'] as const;

/**
 * A page title and the short line under it.
 *
 * @returns the two bars
 */
export function TitleShape() {
  return (
    <div className="flex flex-col gap-4">
      <div className="skeleton h-10 w-3/5 max-w-[560px] rounded-cover" />
      <div className="skeleton h-4 w-2/5 max-w-[400px] rounded-cover" />
    </div>
  );
}

/**
 * A few lines of text, as in a paragraph.
 *
 * @param props.lineCount - how many lines to draw
 * @returns the bars
 */
export function LinesShape({ lineCount }: { lineCount: number }) {
  return (
    <div className="flex flex-col gap-3">
      {Array.from({ length: lineCount }, (_, index) => (
        <div
          key={index}
          className={`skeleton h-4 rounded-cover ${LINE_WIDTHS[index % LINE_WIDTHS.length]}`}
        />
      ))}
    </div>
  );
}

/**
 * A row heading and a row of covers, laid out like a shelf (5 from 1024 px, 4 from 600 px).
 *
 * @returns the heading bar and the cover shapes
 */
export function ShelfShape() {
  return (
    <div className="flex flex-col gap-4">
      <div className="skeleton h-6 w-48 rounded-cover" />
      <ul className="m-0 grid list-none grid-cols-2 gap-4 p-0 min-[600px]:grid-cols-4 min-[600px]:gap-6 min-[1024px]:grid-cols-5">
        {Array.from({ length: 5 }, (_, index) => (
          <li
            key={index}
            className={`flex flex-col gap-2 ${index >= 2 ? 'max-[599px]:hidden' : ''} ${index === 4 ? 'max-[1023px]:hidden' : ''}`}
          >
            <div className="skeleton aspect-[2/3] w-full rounded-cover" />
            <div className="skeleton h-4 w-3/4 rounded-cover" />
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * A story page: the cover beside the title, writer, blurb and buttons, then chapter rows (B01).
 *
 * @returns the story page's shapes
 */
export function StoryShape() {
  return (
    <div className="flex flex-col gap-12">
      <div className="flex flex-col gap-8 min-[768px]:flex-row">
        <div className="skeleton aspect-[2/3] w-48 flex-none rounded-cover min-[1024px]:w-60" />
        <div className="flex min-w-0 flex-1 flex-col gap-4">
          <div className="skeleton h-10 w-3/4 rounded-cover" />
          <div className="skeleton h-4 w-1/3 rounded-cover" />
          <LinesShape lineCount={4} />
          <div className="flex gap-3">
            <div className="skeleton h-11 w-40 rounded-field" />
            <div className="skeleton h-11 w-40 rounded-field" />
          </div>
        </div>
      </div>
      <RowsShape rowCount={4} rowKind="plain" />
    </div>
  );
}

/** What starts each row of a list: a small cover, a face, or nothing. */
export type RowKind = 'cover' | 'face' | 'plain';

/**
 * Rows of a list: a library list, a forum's threads, messages, chapters.
 *
 * @param props.rowCount - how many rows to draw
 * @param props.rowKind - a small cover, a face or nothing before each row's words
 * @returns the rows, with a fine line between them
 */
export function RowsShape({ rowCount, rowKind }: { rowCount: number; rowKind: RowKind }) {
  return (
    <ul className="m-0 flex list-none flex-col divide-y divide-hairline p-0">
      {Array.from({ length: rowCount }, (_, index) => (
        <li key={index} className="flex items-center gap-4 py-4">
          {rowKind === 'cover' && (
            <div className="skeleton aspect-[2/3] w-16 flex-none rounded-cover" />
          )}
          {rowKind === 'face' && <div className="skeleton size-10 flex-none rounded-full" />}
          <div className="flex min-w-0 flex-1 flex-col gap-2">
            <div className="skeleton h-4 w-1/2 rounded-cover" />
            <div className="skeleton h-4 w-4/5 rounded-cover" />
          </div>
        </li>
      ))}
    </ul>
  );
}

/**
 * A chapter in the reader: the chapter title over a column of text, 720 px wide (B02).
 *
 * @returns the reader's shapes
 */
export function ReaderShape() {
  return (
    <div className="mx-auto flex w-full max-w-[720px] flex-col gap-8">
      <div className="flex flex-col gap-4">
        <div className="skeleton h-4 w-1/4 rounded-cover" />
        <div className="skeleton h-10 w-2/3 rounded-cover" />
      </div>
      <LinesShape lineCount={6} />
      <LinesShape lineCount={6} />
      <LinesShape lineCount={4} />
    </div>
  );
}
