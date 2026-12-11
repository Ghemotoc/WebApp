/**
 * askToJoin: opens the join prompt when a visitor tries something that needs an account (board
 * A19: after the third "Not now" this is the only way it opens).
 *
 * Kept apart from the prompt's own code, so any page can call it without loading the dialog: it
 * only sends a window event, which JoinPromptHost (mounted for visitors only) listens for. When
 * nobody listens (a member is logged in), nothing happens.
 * Who calls it: no page yet (a visitor sees no action that needs an account today; board-fixes
 * row A19). What it calls: window.dispatchEvent.
 */

/** The window event JoinPromptHost listens for. */
export const askToJoinEventName = 'join-prompt:ask';

/** Asks the join prompt to open now, whatever its timing rules say. */
export function askToJoin(): void {
  window.dispatchEvent(new Event(askToJoinEventName));
}
