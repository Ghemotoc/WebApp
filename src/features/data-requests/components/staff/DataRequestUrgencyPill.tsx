/**
 * DataRequestUrgencyPill: how close a request is to its deadline, as a pill: "Overdue", "Due in
 * 2 days", "On time" or "Closed" (bundle ADMIN-2, part c1; story S1-E11-09 criterion 2, proposal:
 * a reminder 7 days before and an alert 2 days before, shown in the list and on the page).
 *
 * Who shows it: DataRequestList, StaffDataRequestPage and WaitingCopies (S1-E13-13). The words carry the meaning; the colour
 * only repeats it (DoD pill system).
 */
import { InfoPill } from '@/components/ui/InfoPill';

import { useDataRequestWords, type DueDate } from '../../hooks/useDataRequestWords';
import { urgencyTone } from '../../lib/dataRequestDates';

/**
 * Renders the pill.
 *
 * @param props.request - the request, or another day that is due
 * @returns the pill
 */
export function DataRequestUrgencyPill({ request }: { request: DueDate }) {
  const words = useDataRequestWords();
  return <InfoPill tone={urgencyTone(request.urgency)}>{words.urgency(request)}</InfoPill>;
}
