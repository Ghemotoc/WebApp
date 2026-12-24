/**
 * LatestComments: "Latest notes and comments" on Writing (story S1-E3-07; board D01's fourth
 * `.lbox`, NEWLOOK-7a; user story 5.1).
 *
 * The box (1 px line, 16 px corners, 24 px inside) with the heading in Literata 20/26 and "Inbox"
 * as a text link at its right, then one word row per comment (kit .words): the words in quotes in
 * semibold, a meta line "corbu · comment on Under the Lift, chapter 3 · 3 hours ago", and a
 * chevron; the whole row is one link to the comment under its chapter. "Inbox" opens every comment
 * on the writer's chapters (/write/comments) until the Inbox of NEWLOOK-9a gathers them there; the
 * notes on paragraphs join the list with the NEWLOOK-7a database part (docs/board-fixes.md).
 * Who uses it: YourWritingPage, once a chapter is out. Its rows come from writer_dashboard().
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { timeAgo } from '@/features/comments/lib/timeAgo';

import type { LatestComment } from '../api/dashboard';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** The most characters a row quotes before it stops at "…", so a long comment stays one row. */
const quotedCharacters = 140;

/**
 * The words a row quotes: the comment, cut at a word near the limit when it runs long.
 *
 * @param body - the comment's text
 * @returns the words to quote
 */
function quotedWords(body: string): string {
  const flat = body.replace(/\s+/g, ' ').trim();
  if (flat.length <= quotedCharacters) return flat;
  const cut = flat.slice(0, quotedCharacters);
  return `${cut.slice(0, cut.lastIndexOf(' ') > 0 ? cut.lastIndexOf(' ') : cut.length)}…`;
}

/**
 * One comment's row: a link with the quote, the meta line and the chevron.
 *
 * @param props.comment - the comment
 * @param props.storyTitle - its story's title
 * @returns the list item
 */
function CommentRow({ comment, storyTitle }: { comment: LatestComment; storyTitle: string }) {
  const { t, i18n } = useYourWritingTranslation();
  const place = { name: comment.displayName, title: storyTitle, number: comment.chapterPosition };
  return (
    <li data-testid="writer-comment" className="border-b border-border">
      <Link
        to={`/s/${comment.storySlug}/${comment.chapterCode}#comments-heading`}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:underline"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold break-words text-ink-heading">
            {t('yourWriting:dashboard.comments.quote', { text: quotedWords(comment.body) })}
          </span>
          <span className="type-meta break-words">
            {t('yourWriting:dashboard.comments.rowMeta', {
              ...place,
              when: timeAgo(comment.createdAt, i18n.language),
            })}
          </span>
        </span>
        <ChevronRightIcon className="shrink-0 text-ink-muted" />
      </Link>
    </li>
  );
}

/**
 * Renders the box.
 *
 * @param props.comments - the latest comments, newest first
 * @param props.storyTitles - story titles by slug, for the meta lines
 * @returns the section
 */
export function LatestComments({
  comments,
  storyTitles,
}: {
  comments: LatestComment[];
  storyTitles: Map<string, string>;
}) {
  const { t } = useYourWritingTranslation();
  return (
    <section
      aria-labelledby="dashboard-comments-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border p-5 sm:p-6"
    >
      <div className="flex flex-wrap items-center justify-between gap-x-6">
        <h2 id="dashboard-comments-heading" className="m-0 type-subheading text-ink-heading">
          {t('yourWriting:dashboard.comments.boxHeading')}
        </h2>
        <Link to="/write/comments" className={buttonClassName({ variant: 'text' }, 'h-auto')}>
          {t('yourWriting:dashboard.comments.inbox')}
        </Link>
      </div>
      {comments.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">{t('yourWriting:dashboard.comments.empty')}</p>
      ) : (
        <ul className="m-0 list-none border-t border-border p-0">
          {comments.map((comment) => (
            <CommentRow
              key={`${comment.chapterCode}-${comment.createdAt}`}
              comment={comment}
              storyTitle={storyTitles.get(comment.storySlug) ?? ''}
            />
          ))}
        </ul>
      )}
    </section>
  );
}
