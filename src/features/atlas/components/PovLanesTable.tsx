/**
 * PovLanesTable: one lane per voice across the chapters in book order (story S1-E17-21; user
 * stories bundle 6, story 6.11; redrawn by the new look, board E30, NEWLOOK-8b).
 *
 * A real table, as the kit's .lanes draws it: the acts head the columns (one heading per run of
 * chapters side by side in an act), then a row of chapter numbers, each with its title on hover
 * and "Chapter" for a screen reader; then one row per voice, its face and name first. Where the
 * voice tells the chapter its square is filled with the chapter's number in white, and a screen
 * reader hears "tells it" (never colour alone); an empty square keeps a faint dashed edge so the
 * gaps read as gaps. On tablets and phones the table scrolls sideways inside its own box, the
 * names first, never the page (rule 21).
 * Who uses it: PovLanesView. What it calls: lib/povLanes.ts, lib/boardColumns.ts (the chapter
 * numbers) and CharacterFace.
 */
import { cn } from '@/lib/utils';

import type { Storyline, StorylineChapter } from '../api/storyline';
import { shownActName } from '../lib/actNames';
import { chapterNumbers } from '../lib/boardColumns';
import { actRuns, isToldBy, type LaneTeller } from '../lib/povLanes';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';

/** What the table needs. */
export interface PovLanesTableProps {
  storyline: Storyline;
  tellers: LaneTeller[];
  /** A chapter's short mark: its number, or its label for a prologue or an epilogue. */
  markOf: (chapter: StorylineChapter) => string;
  labelOf: (code: string) => string;
}

/** The acts over the columns: "Act 1" for each run of an act's chapters, "No act" for the rest. */
function ActHeadings({ storyline }: { storyline: Storyline }) {
  const { t } = useAtlasTranslation();
  const runs = actRuns(storyline.chapters);
  /** The act's heading: its number among the acts, its name as the hover text. */
  function headingOf(actId: string | null) {
    const act = storyline.acts.find((candidate) => candidate.id === actId);
    if (act === undefined) return { text: t('storyline.board.noAct'), title: undefined };
    const number = storyline.acts.indexOf(act) + 1;
    return {
      text: t('storyline.board.actNumber', { number }),
      title: shownActName(act.name, number, t),
    };
  }
  return (
    <tr>
      <td />
      {runs.map((run, index) => {
        const heading = headingOf(run.actId);
        return (
          <th
            key={`${run.actId ?? 'none'}-${index}`}
            scope="colgroup"
            colSpan={run.length}
            title={heading.title}
            className="rounded-cover bg-surface py-1 type-meta font-semibold text-ink-heading"
          >
            {heading.text}
          </th>
        );
      })}
    </tr>
  );
}

/** The row of chapter numbers, each with its full name on hover and "Chapter" for a screen reader. */
function ChapterHeadings({ storyline, markOf, labelOf }: Omit<PovLanesTableProps, 'tellers'>) {
  const { t } = useAtlasTranslation();
  const numbers = chapterNumbers(storyline.chapters);
  return (
    <tr>
      <td />
      {storyline.chapters.map((chapter) => {
        const title = chapter.title === '' ? t('storyline.board.untitled') : chapter.title;
        const isNumbered = numbers.has(chapter.code);
        return (
          <th
            key={chapter.code}
            scope="col"
            title={`${labelOf(chapter.code)}: ${title}`}
            className="type-meta font-semibold text-ink-muted"
          >
            {isNumbered && <span className="sr-only">{t('storyline.lanes.chapterWord')} </span>}
            {markOf(chapter)}
          </th>
        );
      })}
    </tr>
  );
}

/** One voice's lane: the face and name, then a square per chapter. */
function Lane({
  teller,
  storyline,
  markOf,
}: {
  teller: LaneTeller;
  storyline: Storyline;
  markOf: PovLanesTableProps['markOf'];
}) {
  const { t } = useAtlasTranslation();
  const name = teller.name ?? t('chapterPlan.narrator');
  return (
    <tr data-testid="atlas-lane-row">
      <th scope="row" className="pr-3 text-left">
        <span className="flex items-center gap-2 type-meta font-semibold text-ink-heading">
          <CharacterFace id={teller.id} name={name} character={null} size="tiny" />
          {name}
        </span>
      </th>
      {storyline.chapters.map((chapter) => {
        const tells = isToldBy(chapter, teller.id);
        return (
          <td key={chapter.code} className="p-0">
            <span
              aria-hidden="true"
              className={cn(
                'block h-9 rounded-cover text-center type-meta leading-9 font-semibold',
                tells
                  ? 'bg-(--quiet-pressed-bg) text-(--quiet-pressed-text)'
                  : 'border border-dashed border-border',
              )}
            >
              {tells ? markOf(chapter) : ''}
            </span>
            {tells && <span className="sr-only">{t('storyline.lanes.tellsIt')}</span>}
          </td>
        );
      })}
    </tr>
  );
}

/**
 * Renders the table in its sideways-scrolling box.
 *
 * @returns the named, focusable box with the table
 */
export function PovLanesTable({ storyline, tellers, markOf, labelOf }: PovLanesTableProps) {
  const { t } = useAtlasTranslation();
  // The box takes the focus so a keyboard can scroll it sideways; it is named after its table.
  // `relative` keeps the cells' sr-only words (absolutely placed) inside the box: without a placed
  // ancestor they hang from the page itself, past the box's clip, and widen the page on a phone.
  return (
    <div
      tabIndex={0}
      role="region"
      aria-labelledby="atlas-lanes-caption"
      className="tmc-focus relative max-w-full overflow-x-auto"
    >
      {/* Fixed layout: every chapter column the same width, whatever its act heading spans. */}
      <table className="w-full min-w-190 table-fixed border-separate border-spacing-1">
        <caption id="atlas-lanes-caption" className="sr-only">
          {t('storyline.lanes.caption')}
        </caption>
        <colgroup>
          <col className="w-40" />
          {storyline.chapters.map((chapter) => (
            <col key={chapter.code} />
          ))}
        </colgroup>
        <thead>
          <ActHeadings storyline={storyline} />
          <ChapterHeadings storyline={storyline} markOf={markOf} labelOf={labelOf} />
        </thead>
        <tbody>
          {tellers.map((teller) => (
            <Lane key={teller.id} teller={teller} storyline={storyline} markOf={markOf} />
          ))}
        </tbody>
      </table>
    </div>
  );
}
