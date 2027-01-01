/**
 * earlyMemberOffer: whether the sign-up card still says "Join by 31 January 2027: Pro free for 12
 * months once plans open." (board H01; AUDIT-2, after-go-live audit 12 Dec 2026).
 *
 * Why: everyone who joins by 31 January 2027 gets Pro free for 12 months (Robert, 2 Dec 2026,
 * OPEN-SIGNUP; the end moved from 31 December 2026 on 12 Dec 2026, OFFER-1). The database grants it
 * in finish_sign_up()'s Pro step, reading the
 * `pro_early_member_until` setting with the same default as here, so the line goes away at the
 * moment the offer ends. If staff move the setting, change this date in the same release.
 * The 12 months start on the day plans open (S1-E2-33; Robert, 28 Dec 2026).
 * Who calls it: SignUpPage's heading and footerRowForMoment (the Plans page's row, S1-E20-18).
 */

/** The end of the offer: midnight at the start of 1 February 2027, Romanian time. */
export const EARLY_MEMBER_OFFER_ENDS_AT = new Date('2027-02-01T00:00:00+02:00');

/**
 * Says whether someone joining now still gets the early-member Pro months.
 *
 * @param now - the current moment
 * @returns true before the offer ends
 */
export function isEarlyMemberOfferOpen(now: Date): boolean {
  return now.getTime() < EARLY_MEMBER_OFFER_ENDS_AT.getTime();
}
