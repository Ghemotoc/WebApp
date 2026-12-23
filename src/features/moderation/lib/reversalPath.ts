/**
 * Where a decision about a suspected sexual image of a child is reversed (story S1-E10-29).
 * Who calls it: OpenReversals (Today), RefusalNotice and AbuseImageReversal (the case page).
 */

/** The ID of the section on the case page. */
export const REVERSAL_SECTION_ID = 'reverse-decision';

/**
 * The address of the section on one case.
 *
 * @param caseId - the case
 * @returns the path with the section's ID
 */
export function reversalPathOf(caseId: string): string {
  return `/staff/moderation/cases/${caseId}#${REVERSAL_SECTION_ID}`;
}
