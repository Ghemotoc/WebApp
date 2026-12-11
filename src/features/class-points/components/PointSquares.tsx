/**
 * PointSquares: the week's class points as ten squares (NEWLOOK-10; boards G03 and G05, the
 * kit's .clcells).
 *
 * Who shows it: ClassPointsCard (the class page's points box) and GivePointsForm (the end of a
 * classmate's chapter). What it calls: nothing.
 */
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

/**
 * The ten squares (board G03): one a point, the points still to give filled in Revolver, the
 * given ones a dashed outline. The row is one meter for screen readers ("3 of 10 points given
 * this week"); the squares themselves are pictures.
 *
 * @param props.budget - the week's points
 * @param props.left - the points still to give
 * @returns the meter
 */
export function PointSquares({ budget, left }: { budget: number; left: number }) {
  const { t } = useClassPointsTranslation();
  const given = budget - left;
  const squares = Array.from({ length: budget }, (_, index) => index < left);
  return (
    <div
      role="meter"
      aria-label={t('card.meterLabel')}
      aria-valuemin={0}
      aria-valuemax={budget}
      aria-valuenow={given}
      aria-valuetext={t('card.meterText', { count: budget, given })}
      className="flex flex-wrap gap-1"
    >
      {squares.map((isLeft, index) => (
        <span
          key={index}
          aria-hidden="true"
          className={
            isLeft
              ? 'size-6 rounded-cover bg-chip-on'
              : 'size-6 rounded-cover border border-dashed border-control-border'
          }
        />
      ))}
    </div>
  );
}
