/**
 * StaffWrongAccountAlert: "That isn't a <work domain> account" on the staff sign-in page (board
 * S13-StaffSignIn, state "Personal account", NEWLOOK-14).
 *
 * Who uses it: StaffSignInPage, when the address says ?account=not-staff (socialReturn.ts case 3d:
 * a Google account that isn't staff came back; it was signed out and nothing was created).
 * What it calls: the staff locale.
 * It uses the staff warning box of S13's .stalert (and today/RemovalOrderNotice.tsx): the warning
 * edge and tint, 16 px corners, a 24 px line icon and the title in the warning colour.
 */
import { useTranslation } from 'react-i18next';

/**
 * Renders the alert.
 *
 * @param props.domain - the work domain from the brand settings
 * @returns the warning box
 */
export function StaffWrongAccountAlert({ domain }: { domain: string }) {
  const { t } = useTranslation('staff');
  return (
    <div
      role="alert"
      className="flex items-center gap-4 rounded-card border border-(--staff-warn) bg-(--staff-warn-bg) px-5 py-4 text-ink"
    >
      {/* The board's "not allowed" line icon: a circle with a slash, in the warning colour. */}
      <svg
        width="24"
        height="24"
        viewBox="0 0 24 24"
        aria-hidden="true"
        className="shrink-0 fill-none stroke-current text-(--staff-warn)"
        strokeWidth="2"
        strokeLinecap="round"
      >
        <circle cx="12" cy="12" r="9" />
        <path d="M5.6 5.6l12.8 12.8" />
      </svg>
      <div className="flex min-w-0 flex-1 flex-col gap-1">
        <p className="m-0 font-semibold text-(--staff-warn)">
          {t('signIn.wrongAccountTitle', { domain })}
        </p>
        <p className="m-0">{t('signIn.wrongAccountText')}</p>
      </div>
    </div>
  );
}
