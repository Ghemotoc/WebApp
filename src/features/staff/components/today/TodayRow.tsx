/**
 * TodayRow: one waiting item in the Today page's Needs you table (story S1-E11-44, criterion 1;
 * drawn as board S01's table row in NEWLOOK-14).
 *
 * Who shows it: StaffTodayList. What it shows, one cell each: the area, the item's code and a few
 * words, when it is due (or how long it has waited) and one action: Claim for a case nobody
 * holds, Open for the rest. Claim calls admin_claim_case through useClaimTodayCase, then opens the case. An overdue
 * deadline is written out in words, not shown by colour alone (WCAG 2.2, 1.4.1).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';

import { todayItemHref, type TodayItem } from '../../api/staffToday';
import { useClaimTodayCase } from '../../hooks/useStaffToday';
import { isOverdue, relativeTime } from '../../lib/todayTime';
import { dateLocaleFor } from '../../../../lib/romania-time';

/** The row's action: a 44 px tall link-coloured text action, as the board's "Open" (S01). */
const actionClasses =
  'inline-flex min-h-11 items-center type-label text-link underline underline-offset-4 hover:text-(--link-hover)';
/** A table cell: 12 px by 16 px, the fine line under the row; under 768 px the cells stack. */
const cellClasses = 'px-4 py-3 align-top max-md:block max-md:py-1';

/**
 * Says when the item is due, overdue, or how long it has waited.
 *
 * @param item - the waiting item
 * @param language - the interface language
 * @returns the time words and whether they are a warning
 */
function useTimeWords(item: TodayItem, language: string): { text: string; isWarning: boolean } {
  const { t } = useTranslation('staff');
  const now = new Date();
  const locale = dateLocaleFor(language);
  if (item.deadlineAt === null) {
    return {
      text: t('today.waiting', { when: relativeTime(item.waitingSince, now, locale) }),
      isWarning: false,
    };
  }
  const when = relativeTime(item.deadlineAt, now, locale);
  return isOverdue(item.deadlineAt, now)
    ? { text: t('today.overdue', { when }), isWarning: true }
    : { text: t('today.due', { when }), isWarning: false };
}

/**
 * Renders the Claim button of a case nobody holds.
 *
 * @param props.item - the case
 * @param props.name - what the item is called, for the button's accessible name
 * @returns the button, and a plain note when the claim fails
 */
function ClaimButton({ item, name }: { item: TodayItem; name: string }) {
  const { t } = useTranslation('staff');
  const navigate = useNavigate();
  const claim = useClaimTodayCase();
  const [failed, setFailed] = useState(false);

  /** Claims the case, then opens it; a refusal says so beside the button. */
  async function claimThenOpen() {
    setFailed(false);
    try {
      await claim.mutateAsync(item.recordId);
      await navigate(todayItemHref(item));
    } catch {
      setFailed(true);
    }
  }

  return (
    <div className="flex flex-col items-start gap-2">
      <button
        type="button"
        className={`${actionClasses} bg-transparent`}
        aria-label={t('today.claimFor', { label: name })}
        disabled={claim.isPending}
        onClick={() => void claimThenOpen()}
      >
        {t('today.claim')}
      </button>
      {failed && (
        <p role="alert" className="m-0 type-meta text-ink-muted">
          {t('today.claimFailed', { label: name })}
        </p>
      )}
    </div>
  );
}

/**
 * Renders the row.
 *
 * @param props.item - the waiting item
 * @returns the table row
 */
export function TodayRow({ item }: { item: TodayItem }) {
  const { t, i18n } = useTranslation('staff');
  const area = t(`today.kinds.${item.kind}`);
  // Step 1: the name the action reads out: the code where there is one, else the area.
  const name = item.label ?? area;
  const time = useTimeWords(item, i18n.language);

  return (
    <tr className="border-b border-border last:border-b-0 max-md:block max-md:py-2">
      {/* Step 2: the area, then the code and a few words, then the time words. */}
      <td className={`${cellClasses} type-meta whitespace-nowrap text-ink-muted`}>{area}</td>
      <td className={cellClasses}>
        <span className="block type-label font-semibold text-ink-heading">
          {item.label ?? area}
        </span>
        {item.detail !== null && (
          <span className="mt-1 block type-meta text-ink-muted">{item.detail}</span>
        )}
      </td>
      <td
        className={`${cellClasses} whitespace-nowrap ${
          time.isWarning ? 'type-body font-semibold text-(--staff-warn)' : 'type-body text-ink'
        }`}
      >
        {time.text}
      </td>
      {/* Step 3: one action. */}
      <td className={cellClasses}>
        {item.action === 'claim' ? (
          <ClaimButton item={item} name={name} />
        ) : (
          <Link
            to={todayItemHref(item)}
            className={actionClasses}
            aria-label={t('today.openFor', { label: name })}
          >
            {t('today.open')}
          </Link>
        )}
      </td>
    </tr>
  );
}
