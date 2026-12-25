/**
 * The rule for a linked project's address (story S1-E17-04: "Given an address that isn't http or
 * https, when I try to save it, then it is refused with a plain message"). The database checks
 * the same rule (story_plans_linked_project_url_web), so the screen can explain before it saves.
 *
 * An address typed without its start ("example.com/board") gets https:// in front, since that is
 * what people copy and type (S1-E17-36).
 * Who calls it: LinkedProjectSection.
 */

/**
 * Says whether an address may be saved as a linked project.
 *
 * @param address - what the writer typed, trimmed
 * @returns true for an empty address (no link) or a full http or https address with no spaces
 */
export function isLinkableAddress(address: string): boolean {
  if (address === '') return true;
  if (/\s/.test(address) || address.length > 2000) return false;
  try {
    const parsed = new URL(address);
    return parsed.protocol === 'http:' || parsed.protocol === 'https:';
  } catch {
    return false;
  }
}

/**
 * The address as it is saved: trimmed, with https:// in front when the writer left the start out.
 *
 * @param typed - what the writer typed
 * @returns the full address; anything that names another kind of address stays as typed, so
 *   isLinkableAddress() refuses it
 */
export function fullWebAddress(typed: string): string {
  const address = typed.trim();
  // A bare name with a dot in it, before any slash or colon: "example.com/board".
  const isBareAddress = /^[\p{L}\d-]+(\.[\p{L}\d-]+)+(:\d+)?([/?#]|$)/u.test(address);
  return isBareAddress ? `https://${address}` : address;
}
