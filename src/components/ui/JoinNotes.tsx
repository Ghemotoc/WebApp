/**
 * JoinNotes: the small notes under a joining page's title (NEWLOOK-10; boards G01, G02 and
 * G17, kit `.clnotes`; J19 adds a third): a white note and yellow ones set a little lower, each
 * a bold first line and a sentence, lifted with the pop-over shadow.
 *
 * Who uses it: JoinClassPage, VerifyCertificatePage, ClosingAccountPage and DeleteAccountPage,
 * inside JoinBand's left column.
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
 * Renders the notes: the first white, the others yellow and set a little lower (board J19 draws
 * a third yellow note).
 *
 * @param props.notes - the white note first, then one or two yellow ones
 * @returns the row of notes
 */
export function JoinNotes({ notes }: { notes: readonly [JoinNote, JoinNote, ...JoinNote[]] }) {
  const [plain, ...yellows] = notes;
  return (
    <div className="flex flex-wrap items-start gap-4">
      <p className={`${noteClasses} bg-paper text-ink`}>
        <strong className="font-semibold text-ink-heading">{plain.title}</strong>
        {plain.text}
      </p>
      {/* The yellow notes sit lower, as drawn, so they read as notes pinned to the page. */}
      {yellows.map((yellow) => (
        <p
          key={yellow.title}
          className={`${noteClasses} bg-card-yellow text-on-card min-[600px]:mt-8`}
        >
          <strong className="font-semibold">{yellow.title}</strong>
          {yellow.text}
        </p>
      ))}
    </div>
  );
}
