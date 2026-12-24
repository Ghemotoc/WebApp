/**
 * What the Account deleted page may say, kept from the moment of Delete now (story S1-E13-16; board
 * J18c-AccountDeleted).
 *
 * Why only in memory: the account is gone, so nothing about it stays on the device. A reload, or
 * anyone who opens /account-deleted without having deleted an account, goes to the home page.
 * Who calls it: useDeleteAccountNow (writes) and AccountDeletedPage (reads). What it calls: nothing.
 */

/** The username that was deleted, and whether the email that confirms it left. */
export interface JustDeleted {
  handle: string;
  emailSent: boolean;
}

/** The account deleted in this tab since it was loaded, if any. */
let justDeleted: JustDeleted | null = null;

/**
 * Remembers the deletion for the page that follows.
 *
 * @param deleted - the username and whether the email left
 */
export function rememberJustDeleted(deleted: JustDeleted): void {
  justDeleted = deleted;
}

/**
 * Reads the deletion.
 *
 * @returns what was deleted in this tab, or null
 */
export function readJustDeleted(): JustDeleted | null {
  return justDeleted;
}
