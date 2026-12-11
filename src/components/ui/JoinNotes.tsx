/**
 * JoinNotes: the two small notes under a joining page's title (NEWLOOK-10; boards G01, G02 and
 * G17, kit `.clnotes`): a white note and a yellow one set a little lower, each a bold first line
 * and a sentence, lifted with the pop-over shadow.
 *
 * Who uses it: JoinClassPage and VerifyCertificatePage, inside JoinBand's left column.
 * What it calls: nothing.
 */

/** One note: its bold first line and the sentence under it. */
export interface JoinNote {
  title: string;
  text: string;
}

/** The note's box: 232 px wide on a desktop, the 16 px box corner and the pop-over shadow. */
const noteClasses =
  'm-0 flex w-full flex-col rounded-card px-4 py-3 type-body shadow-popover min-[600px]:w-[232px]';

/**
 * Renders the two notes.
 *
 * @param props.notes - the white note first, then the yellow one
 * @returns the row of notes
 */
export function JoinNotes({ notes }: { notes: readonly [JoinNote, JoinNote] }) {
  const [plain, yellow] = notes;
  return (
    <div className="flex flex-wrap items-start gap-4">
      <p className={`${noteClasses} bg-paper text-ink`}>
        <strong className="font-semibold text-ink-heading">{plain.title}</strong>
        {plain.text}
      </p>
      {/* The yellow note sits lower, as drawn, so the two read as notes pinned to the page. */}
      <p className={`${noteClasses} bg-card-yellow text-on-card min-[600px]:mt-8`}>
        <strong className="font-semibold">{yellow.title}</strong>
        {yellow.text}
      </p>
    </div>
  );
}
