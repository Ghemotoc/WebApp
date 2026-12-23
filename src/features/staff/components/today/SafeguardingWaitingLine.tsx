/**
 * SafeguardingWaitingLine: "1 safeguarding case waiting for someone with the permission", on the
 * Today page (story S1-E10-20, REPORT-1; Nora, SAFETY, 22 Dec 2026).
 *
 * Why: a safeguarding case is hidden from staff without that permission (Q6), so on a day when
 * nobody else is in, it could wait unseen. The line says only how many, never which case, so a
 * moderator can fetch the right colleague. Nothing shows at 0.
 * Who shows it: StaffHomePage. What it calls: useSafeguardingWaiting.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import { useSafeguardingWaiting } from '../../hooks/useStaffDashboard';

/**
 * Renders the line.
 *
 * @returns the notice, or null when nothing waits
 */
export function SafeguardingWaitingLine() {
  const { t } = useTranslation('staff');
  const count = useSafeguardingWaiting();
  if (count === 0) return null;
  return <Notice tone="warning">{t('today.safeguardingWaiting', { count })}</Notice>;
}
