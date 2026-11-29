/**
 * comment-link: the part of a chapter's address that opens one comment under the chapter (E11,
 * board E11-Notifications, user story 4.1).
 *
 * "#comment-<id>" opens the chapter at that comment or reply: the comments under the chapter load
 * at once, show more pages until the comment is there, then bring it into view and give it focus.
 * The address carries only the comment's ID, never who wrote it (CLAUDE.md rule 15).
 * Who uses it: the notifications page builds the link (notificationText.ts); the chapter reader
 * reads it back (ChapterComments, useLinkedComment) and each comment carries the matching element
 * ID (CommentItem).
 */

/** The start every comment hash and element ID shares. */
const idStart = 'comment-';

/** A comment ID is a UUID: anything else in the hash is ignored. */
const commentIdShape = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * The element ID a comment carries on the page.
 *
 * @param commentId - the comment's ID
 * @returns "comment-<id>"
 */
export function commentElementId(commentId: string): string {
  return `${idStart}${commentId}`;
}

/**
 * The hash that opens a comment.
 *
 * @param commentId - the comment's ID
 * @returns "#comment-<id>"
 */
export function commentHash(commentId: string): string {
  return `#${commentElementId(commentId)}`;
}

/**
 * The comment a hash asks for, if any.
 *
 * @param hash - the address's hash, such as window.location.hash
 * @returns the comment's ID, or null when the hash isn't a comment link
 */
export function commentIdFromHash(hash: string): string | null {
  const start = `#${idStart}`;
  if (!hash.startsWith(start)) return null;
  const rest = hash.slice(start.length);
  return commentIdShape.test(rest) ? rest.toLowerCase() : null;
}
