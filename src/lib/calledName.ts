/**
 * What the parent or guardian emails and pages call the member: the pen name they chose, otherwise
 * @username, never a real name (Robert, 11 Dec 2026; PARENTNAME-1).
 *
 * Who calls it: the parent pages' api files (src/features/parent-consent/api/parentConsent.ts,
 * src/features/data-requests/api/dataRequestParent.ts) and our server (server/parent-consent.ts,
 * server/parent-consent/spotlight.ts, server/data-request-parent.ts), with what the database
 * answered. What it calls: nothing. The database works the name out in called_name() (migration
 * 20270205101050) and sends it as "name"; this only covers an answer without it, so a page or an
 * email never shows an empty name.
 */

/** The two fields a database answer may carry about the member. */
export interface NamedMember {
  /** The pen name, or @username without one, from called_name(). */
  name?: string | null;
  /** The username, without the @. */
  handle?: string | null;
}

/**
 * The name to show.
 *
 * @param member - what the database answered
 * @returns the database's name; else @username; else an empty text when neither came back
 */
export function calledNameOf(member: NamedMember): string {
  // Step 1: the database's answer wins: it already chose between the pen name and @username.
  const name = member.name?.trim() ?? '';
  if (name !== '') return name;
  // Step 2: an older answer without "name": @username, as these emails said before.
  const handle = member.handle?.trim() ?? '';
  return handle === '' ? '' : `@${handle}`;
}
