/**
 * AtlasDownloadChoiceRow: one choice in "Download the Atlas" (story PREMIUM-3, board E43): a
 * checkbox or a radio button with its name in bold and a quieter line under it, both part of its
 * label, so a press anywhere on the row picks it and a screen reader reads both.
 * Who uses it: AtlasDownloadScope (This book, Whole series), AtlasDownloadParts (the parts) and
 * SeriesJoinMergePicks (PREMIUM-2c).
 * What it calls: nothing.
 */

/** What one row shows. */
interface AtlasDownloadChoiceRowProps {
  id: string;
  type: 'checkbox' | 'radio';
  /** For radio buttons: the group's name. */
  name?: string;
  label: string;
  /** The line under the label; left out when the label says it all (PREMIUM-2c merge picks). */
  note?: string;
  isChosen: boolean;
  onChange: () => void;
}

/**
 * Renders the row.
 *
 * @returns the control and its two lines
 */
export function AtlasDownloadChoiceRow({
  id,
  type,
  name,
  label,
  note,
  isChosen,
  onChange,
}: AtlasDownloadChoiceRowProps) {
  return (
    <div className="flex min-w-0 items-start gap-3">
      <input
        id={id}
        type={type}
        name={name}
        className="mt-1 size-6 shrink-0 accent-(--quiet-pressed-bg)"
        checked={isChosen}
        onChange={onChange}
        aria-describedby={note === undefined ? undefined : `${id}-note`}
      />
      <div className="flex min-w-0 flex-col">
        <label htmlFor={id} className="type-body font-semibold text-ink-heading">
          {label}
        </label>
        {note !== undefined && (
          <span id={`${id}-note`} className="type-meta text-ink-muted">
            {note}
          </span>
        )}
      </div>
    </div>
  );
}
