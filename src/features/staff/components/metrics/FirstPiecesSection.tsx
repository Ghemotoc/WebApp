/**
 * FirstPiecesSection: first pieces nobody has commented on yet, under the posting numbers on the
 * staff Metrics page (story S1-E15-08, bundle FIRST-PIECES-1).
 *
 * Each row is a link to the chapter, the writer's public name and how long ago it came out,
 * longest wait first. The writer's age and the work's rating never show here.
 * Who shows it: MarchNumbersPage. What it calls: useFirstPieces → admin_first_pieces_waiting().
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import type { FirstPiece, FirstPiecesWaiting } from '../../api/firstPieces';
import { useFirstPieces } from '../../hooks/useFirstPieces';
import { waitedSince } from '../../lib/waitedSince';

/** One piece: its titles as the link, then the writer and the wait. */
function FirstPieceRow({ piece }: { piece: FirstPiece }) {
  const { i18n } = useTranslation('staff');
  const titles = [piece.storyTitle, piece.chapterTitle].filter((title) => title !== null);
  return (
    <li className="flex min-w-0 flex-col gap-1 border-t border-hairline px-4 py-3 first:border-t-0">
      <Link
        to={piece.address}
        dir="auto"
        className="type-body font-semibold break-words text-link underline underline-offset-2"
      >
        {titles.join(' · ')}
      </Link>
      <span className="type-meta break-words text-ink-muted">
        <bdi>{piece.writerName}</bdi> · {waitedSince(piece.publishedAt, i18n.language)}
      </span>
    </li>
  );
}

/** The list, or the line that says nothing waits. */
function FirstPiecesList({ waiting }: { waiting: FirstPiecesWaiting }) {
  const { t } = useTranslation('staff');
  if (waiting.pieces.length === 0) {
    return <p className="m-0 text-ink-muted">{t('metrics.firstPieces.empty')}</p>;
  }
  return (
    <>
      {waiting.total > waiting.pieces.length && (
        <p className="m-0 type-body text-ink-muted">
          {t('metrics.firstPieces.shortened', {
            shown: waiting.pieces.length,
            total: waiting.total,
          })}
        </p>
      )}
      <ul className="m-0 list-none rounded-card border border-border bg-surface p-0">
        {waiting.pieces.map((piece) => (
          <FirstPieceRow key={piece.address} piece={piece} />
        ))}
      </ul>
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns the heading and the list, a wait or an error
 */
export function FirstPiecesSection() {
  const { t } = useTranslation('staff');
  const { waiting, hasFailed } = useFirstPieces();
  return (
    <section aria-labelledby="metrics-first-pieces" className="flex min-w-0 flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="metrics-first-pieces" className="m-0 type-heading text-ink-heading">
          {t('metrics.firstPieces.heading')}
        </h2>
        <p className="m-0 max-w-none type-body text-ink-muted">{t('metrics.firstPieces.intro')}</p>
      </div>
      {hasFailed && <Notice tone="error">{t('metrics.unreachable')}</Notice>}
      {waiting === null && !hasFailed && (
        <p className="m-0 text-ink-muted">{t('metrics.loading')}</p>
      )}
      {waiting !== null && !hasFailed && <FirstPiecesList waiting={waiting} />}
    </section>
  );
}
