/**
 * The way back from "Log in again to confirm" with a provider (story S1-E13-03; shared by the
 * closing page since S1-E13-16).
 *
 * The provider sends the person to Settings with ?delete=confirm (features/auth/api/socialReturn.ts),
 * and whichever page draws the delete dialog there opens it straight away.
 * Who calls it: DeleteAccountSection and ClosingAccountPage. What it calls: the browser's history.
 */

/**
 * Says whether the page was opened by a provider's return from "Log in again", and takes the
 * mark off the address so a reload doesn't open the dialog again.
 *
 * @returns true when the dialog should open straight away
 */
export function cameBackToConfirm(): boolean {
  const params = new URLSearchParams(window.location.search);
  if (params.get('delete') !== 'confirm') return false;
  params.delete('delete');
  const search = params.toString();
  const address = `${window.location.pathname}${search === '' ? '' : `?${search}`}${window.location.hash}`;
  window.history.replaceState(window.history.state, '', address);
  return true;
}
