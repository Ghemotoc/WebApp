/**
 * ReportTargetList: "What is it about?", the whole item or one of its uploaded pictures (story
 * S1-E10-18, REPORT-1).
 *
 * Real radio buttons in the dialog's own choice look, so arrow keys move between them and screen
 * readers announce the group (WCAG 2.2, 1.3.1 and 4.1.2). The whole item is picked at first.
 * Shows nothing when the item has no uploaded picture, which is most of the time.
 * Who shows it: ReportDialog. What it calls: the pick() it is given (useReportTarget).
 */
import { useTranslation } from 'react-i18next';

import { choiceRowClassName } from '@/components/ui/choiceRowStyles';

import type { ReportTarget } from '../hooks/useReportTarget';

/**
 * Renders the group.
 *
 * @param props.target - the choices and what is picked
 * @returns the fieldset, or null without a picture to pick
 */
export function ReportTargetList({ target }: { target: ReportTarget }) {
  const { t } = useTranslation('reporting');
  if (target.wholeType === null || target.pictures.length === 0) return null;
  // The whole item first, then each picture.
  const choices = [
    { pictureId: null, label: t(`dialog.what.whole.${target.wholeType}`) },
    ...target.pictures.map((picture) => ({
      pictureId: picture.pictureId,
      label: t(`dialog.what.pictures.${picture.kind}`),
    })),
  ];
  return (
    <fieldset className="m-0 flex flex-col gap-1 border-0 p-0">
      <legend className="mb-3 p-0 type-body font-semibold text-ink">
        {t('dialog.what.legend')}
      </legend>
      {choices.map((choice) => (
        <label key={choice.pictureId ?? 'whole'} className={choiceRowClassName}>
          <input
            type="radio"
            name="report-target"
            checked={choice.pictureId === target.pickedPictureId}
            onChange={() => target.pick(choice.pictureId)}
            className="size-6 shrink-0 cursor-pointer accent-(--link)"
          />
          {choice.label}
        </label>
      ))}
    </fieldset>
  );
}
