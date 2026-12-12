/**
 * caseWords: the few words the Report queue uses about a case, shared by the table row and the
 * side panel (story S1-E10-03a; board S02, NEWLOOK-14), so both say the same thing.
 *
 * Who calls it: CaseRow and QueueCasePanel. What it calls: the moderation translations only.
 */
import type { TFunction } from 'i18next';

import type { QueueCase } from '../api/moderationQueue';

/**
 * What was reported: the reason (or the source for an order or a picture) and the item.
 *
 * @param theCase - the case
 * @param t - the moderation translator
 * @returns the heading words
 */
export function reasonText(theCase: QueueCase, t: TFunction<'moderation'>): string {
  if (theCase.source !== 'report') return t(`sources.${theCase.source}`);
  return theCase.topReason === null ? t('reasons.none') : t(`reasons.${theCase.topReason}`);
}

/**
 * Who holds the case, in a few words: "You", the moderator's username or "Not claimed".
 *
 * @param theCase - the case
 * @param t - the moderation translations
 * @returns the words for the Claimed cell
 */
export function claimedText(theCase: QueueCase, t: TFunction<'moderation'>): string {
  if (theCase.claimedByMe) return t('claims.cellMine');
  if (theCase.claimedByHandle === null) return t('claims.cellNone');
  return `@${theCase.claimedByHandle}`;
}
