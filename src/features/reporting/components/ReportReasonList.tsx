/**
 * ReportReasonList: "Why?", the thirteen reasons as a list of radios (story S1-E10-01).
 *
 * Since NEWLOOK-12b it is board J12's left column: a fieldset with the legend, one radio under
 * the other in the settings choice look (choiceRowStyles), and one plain line under them saying
 * what the chosen reason covers. They are real radio buttons, so arrow keys move between them
 * and screen readers announce the group (WCAG 2.2, 1.3.1 and 4.1.2); the board draws ten
 * reasons, the list keeps the thirteen of the database enum (docs/board-fixes.md).
 * Who shows it: ReportDialog. The list comes from the database enum (src/schemas/report.ts).
 */
import { useTranslation } from 'react-i18next';

import { choiceRowClassName } from '@/components/ui/choiceRowStyles';
import { reportReasons, type ReportReason } from '@/schemas/report';

/** What the list needs. */
interface ReportReasonListProps {
  chosen: ReportReason | null;
  onChoose: (reason: ReportReason) => void;
  /** Shown as the field's error, linked to the group. */
  errorMessage?: string;
}

/**
 * Renders the group.
 *
 * @returns the fieldset with the radios and the hint for the chosen reason
 */
export function ReportReasonList({ chosen, onChoose, errorMessage }: ReportReasonListProps) {
  const { t } = useTranslation('reporting');
  const hintId = 'report-reason-hint';
  const errorId = 'report-reason-error';
  return (
    <fieldset
      className="m-0 flex flex-col gap-3 border-0 p-0"
      aria-describedby={errorMessage === undefined ? hintId : `${hintId} ${errorId}`}
      aria-invalid={errorMessage === undefined ? undefined : true}
    >
      <legend className="mb-3 p-0 type-body font-semibold text-ink">
        {t('dialog.whatIsWrong')}
      </legend>
      {/* One radio under the other, as on board J12 (NEWLOOK-12b): the dot shows the choice. */}
      <div className="flex flex-col gap-1">
        {reportReasons.map((reason) => (
          <label key={reason} className={choiceRowClassName}>
            <input
              type="radio"
              name="report-reason"
              value={reason}
              checked={reason === chosen}
              onChange={() => onChoose(reason)}
              className="size-6 shrink-0 cursor-pointer accent-(--link)"
            />
            {t(`reasons.${reason}.label`)}
          </label>
        ))}
      </div>
      <p id={hintId} className="m-0 min-h-5 type-body text-ink-muted">
        {chosen === null ? t('dialog.pickOne') : t(`reasons.${chosen}.hint`)}
      </p>
      {errorMessage !== undefined && (
        <p id={errorId} className="m-0 type-body text-destructive">
          {errorMessage}
        </p>
      )}
    </fieldset>
  );
}
