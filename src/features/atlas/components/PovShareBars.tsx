/**
 * PovShareBars: how the telling is shared, above the point-of-view lanes (story S1-E17-21; user
 * stories bundle 6, story 6.11: "the counts above the table say how the telling is shared";
 * redrawn by the new look, board E30, NEWLOOK-8b).
 *
 * One line per voice, as the kit's .povbars draws it: the face, the name, a bar as long as the
 * voice's share of the book's chapters, and the numbers written beside it ("10 chapters · 18,160
 * words"), so the bar is never the only way to read the share (WCAG 1.4.1). The bar itself is
 * hidden from screen readers, which hear the words.
 * Who uses it: PovLanesView. What it calls: lib/povLanes.ts (tellerShares) and CharacterFace.
 */
import type { StorylineChapter } from '../api/storyline';
import { tellerShares, type LaneTeller, type TellerShare } from '../lib/povLanes';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';

/** What the bars need. */
export interface PovShareBarsProps {
  tellers: LaneTeller[];
  chapters: StorylineChapter[];
}

/** One voice's line: face, name, bar, then its chapters in bold and its words. */
function ShareLine({ share }: { share: TellerShare }) {
  const { t, i18n } = useAtlasTranslation();
  const name = share.teller.name ?? t('chapterPlan.narrator');
  const words = new Intl.NumberFormat(i18n.language).format(share.wordCount);
  return (
    <li className="grid grid-cols-[32px_minmax(0,1fr)] items-center gap-x-3 gap-y-1 sm:grid-cols-[32px_110px_minmax(0,1fr)_210px] sm:gap-3">
      <CharacterFace id={share.teller.id} name={name} character={null} size="tiny" />
      <span className="type-label font-semibold break-words text-ink-heading">{name}</span>
      {/* The bar: the box colour with the share in the selected colour (kit .povbar). */}
      <span
        aria-hidden="true"
        className="col-start-2 block h-3 overflow-hidden rounded-cover bg-surface sm:col-start-auto"
      >
        <span
          className="block h-3 rounded-cover bg-(--quiet-pressed-bg)"
          style={{ width: `${share.percent}%` }}
        />
      </span>
      <span className="col-start-2 type-meta text-ink-muted sm:col-start-auto">
        <b className="font-semibold text-ink-heading">
          {t('storyline.board.chapters', { count: share.chapterCount })}
        </b>
        {' · '}
        {t('storyline.board.words', { count: share.wordCount, words })}
      </span>
    </li>
  );
}

/**
 * Renders the bars.
 *
 * @returns the list of voices with their shares
 */
export function PovShareBars({ tellers, chapters }: PovShareBarsProps) {
  const { t } = useAtlasTranslation();
  const shares = tellerShares(tellers, chapters);
  return (
    <ul
      aria-label={t('storyline.lanes.countsLabel')}
      className="m-0 grid max-w-220 list-none gap-3 p-0"
    >
      {shares.map((share) => (
        <ShareLine key={share.teller.id} share={share} />
      ))}
    </ul>
  );
}
