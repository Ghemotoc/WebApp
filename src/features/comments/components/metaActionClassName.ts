/**
 * The look of the small word buttons under a comment's bubble, "Reply · Downvote · Report"
 * (board B03-ReaderComments, the kit's `.cacts`; NEWLOOK-5b): 13 px, muted and underlined, 24 px
 * tall at least (WCAG 2.2, 2.5.8). Reply adds the link colour.
 * Who uses it: CommentActions (Reply, Delete) and DownvoteButton.
 */
export const metaActionClassName =
  'hit-target inline-flex h-6 cursor-pointer items-center border-0 bg-transparent p-0 type-meta text-ink-muted underline underline-offset-2 disabled:cursor-default';
