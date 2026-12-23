/**
 * PlanCompareTable: Free, Pro and Premium side by side (NEWLOOK-12a, board J27), with the prices
 * Robert set on 19 Dec 2026: one price for Pro and one for Premium, because each paid plan holds
 * reading and writing together (Robert, 12 Dec 2026). The about-€2 ad-free add-on line was taken off while ads are paused
 * (Robert, 12 Dec 2026, ADFREE-OFF); it comes back only if ads do.
 *
 * Who shows it: PlanSettingsSection, once Compare plans is pressed.
 * What it calls: nothing; every word and price comes from the premium locale files, so a price
 * change is a copy change. The prices say what each plan will cost once payments start: nothing
 * can be bought yet.
 */
import { usePremiumTranslation } from '../registerPremiumTranslations';

/** The table's rows, in the board's order; each key names its row in plan.rows. */
const rowKeys = ['adverts', 'shelves', 'price'] as const;

/** The three plans, in the board's order. */
const planKeys = ['free', 'pro', 'premium'] as const;

/**
 * Renders the table and the line under it.
 *
 * @returns the comparison
 */
export function PlanCompareTable() {
  const { t } = usePremiumTranslation();
  return (
    <div id="plan-compare" className="flex flex-col gap-3">
      <div
        className="relative max-w-full overflow-x-auto"
        tabIndex={0}
        role="region"
        aria-labelledby="plan-compare-caption"
      >
        <table className="w-full min-w-140 border-collapse text-left">
          <caption id="plan-compare-caption" className="sr-only">
            {t('plan.caption')}
          </caption>
          <thead>
            <tr className="border-b border-hairline">
              <th scope="col" className="py-2 pr-4 type-meta font-semibold text-ink-muted">
                {t('plan.what')}
              </th>
              {planKeys.map((plan) => (
                <th
                  key={plan}
                  scope="col"
                  className="py-2 pr-4 type-label font-semibold text-ink-heading"
                >
                  {t(`plan.names.${plan}`)}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {rowKeys.map((row) => (
              <tr key={row} className="border-b border-hairline">
                <th scope="row" className="py-3 pr-4 type-label font-semibold text-ink-heading">
                  {t(`plan.rows.${row}.label`)}
                </th>
                {planKeys.map((plan) => (
                  <td key={plan} className="py-3 pr-4 type-body text-ink">
                    {t(`plan.rows.${row}.${plan}`)}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
