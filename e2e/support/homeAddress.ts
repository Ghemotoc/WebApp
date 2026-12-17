/**
 * The home page's address, for journeys that end on it (LANG-1, replacing LOCALISE-1).
 *
 * Who calls it: any spec that checks "the person landed on the home page".
 * What it calls next: nothing; it only holds the patterns.
 *
 * Why it exists: since LANG-1 (Robert, 17 Dec 2026) the English home page is "/" and every other
 * language puts its code in front ("/ro", "/sv"). A visitor whose interface is in another
 * language moves from "/" to that language's address, so a journey can be seen on either
 * address, depending on whether the move has happened yet; both count as the home page.
 */

/** The end of a home page address: "/" (English, or before the move), "/ro" (or "/sv") after it. */
export const homeAddressPattern = /\/$|\/(ro|sv|da|nb)$/;

/**
 * Where a signed-in member lands from the home page: the same addresses, because a member's own
 * Home is drawn there (user story 1.1, 25 Nov 2026; until then a member was sent on to /hub,
 * TRIAL-WALL). Which one a journey sees depends on whether the move has happened yet.
 */
export const memberHomeAddressPattern = /\/$|\/(ro|sv|da|nb)$/;

/**
 * The home page's address once a member with a Romanian interface has moved there from "/"
 * ("/ro"). A journey that signs in waits for it before clicking: a click made while the move is
 * pending is overtaken.
 */
export const forwardedHomeAddressPattern = /\/(ro|sv|da|nb)$/;

/**
 * The whole home page address on this website and no other: used where a journey must prove it
 * stayed on our own site (the log-in page never follows `next` to another website).
 */
export const ownHomeAddressPattern = /^http:\/\/[^/]+\/((ro|sv|da|nb))?$/;
