/**
 * ForumPostingHint: the forum's posting hint in a box under a thread's heading ("In First
 * chapters, post up to 2,000 words at a time…"), NEWLOOK-9b, board F05.
 *
 * The hint is written by staff per forum and language (forum_posting_rules()); a forum without
 * one shows nothing. Who uses it: ThreadPage. What it calls: useForumPostingRules.
 */
import { useForumPostingRules } from '../hooks/useForumPostingRules';

/**
 * Renders the box, or nothing when the forum has no hint (or while it loads).
 *
 * @param props.forumSlug - the thread's forum
 * @returns the box or null
 */
export function ForumPostingHint({ forumSlug }: { forumSlug: string }) {
  const { hint } = useForumPostingRules(forumSlug);
  if (hint === '') return null;
  // The kit's `.notice`: an Isabelline box with the body text, no icon.
  return <p className="m-0 max-w-none rounded-card bg-surface px-5 py-4 type-body">{hint}</p>;
}
