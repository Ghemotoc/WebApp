/**
 * PovLanesView: who tells the story (story S1-E17-21; redrawn by user stories bundle 6, story
 * 6.11, and by the new look, board E30, NEWLOOK-8b).
 *
 * First each voice's share of the chapters as bars with the numbers written beside them
 * (PovShareBars), then one lane per voice across the chapters in book order with the acts over
 * the top (PovLanesTable, a real table where a screen reader hears "tells it"), then one plain
 * line naming what stands out: the longest run in one voice, and who tells only one chapter. The
 * view's hint sits beside the view switch (StorylinePage). The point of view comes from each
 * chapter's plan.
 * Who uses it: StorylinePage. What it calls: lib/povLanes.ts (the voices, the Narrator's last,
 * G10c2, and the longest run), lib/boardColumns.ts (the chapter numbers), PovShareBars and
 * PovLanesTable.
 */
import type { Storyline, StorylineChapter } from '../api/storyline';
import { chapterNumbers } from '../lib/boardColumns';
import { isToldBy, laneTellers, longestVoiceRun, type LaneTeller } from '../lib/povLanes';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { PovLanesTable } from './PovLanesTable';
import { PovShareBars } from './PovShareBars';

/** What the lanes need. */
export interface PovLanesViewProps {
  slug: string;
  storyline: Storyline;
  labelOf: (code: string) => string;
}

/** A chapter's short mark: "14" for a numbered chapter, its label for a prologue or an epilogue. */
function useMarkOf(storyline: Storyline, labelOf: (code: string) => string) {
  const numbers = chapterNumbers(storyline.chapters);
  return (chapter: StorylineChapter) => {
    const number = numbers.get(chapter.code);
    return number === undefined ? labelOf(chapter.code) : String(number);
  };
}

/**
 * The plain line under the lanes: "Longest run in one voice: Mara Rus, chapters 14 to 16. Mrs
 * Dobre and Ilie Pavel tell one chapter each, 8 and 11." Either half is left out when it has
 * nothing to say.
 */
function useStandOutLine(
  storyline: Storyline,
  tellers: LaneTeller[],
  markOf: (chapter: StorylineChapter) => string,
): string {
  const { t, i18n } = useAtlasTranslation();
  // British English lists ("8 and 11"), the reader's own otherwise ("8 și 11").
  const list = new Intl.ListFormat(i18n.language === 'en' ? 'en-GB' : i18n.language, {
    type: 'conjunction',
  });
  const nameOf = (teller: LaneTeller) => teller.name ?? t('chapterPlan.narrator');
  const parts: string[] = [];
  // Step 1: the longest run in one voice, at least two chapters long.
  const run = longestVoiceRun(storyline.chapters);
  const runTeller = tellers.find((teller) => teller.id === run?.tellerId);
  const first = run === null ? undefined : storyline.chapters[run.firstIndex];
  const last = run === null ? undefined : storyline.chapters[run.lastIndex];
  if (runTeller !== undefined && first !== undefined && last !== undefined) {
    parts.push(
      t('storyline.lanes.longestRun', {
        name: nameOf(runTeller),
        from: markOf(first),
        to: markOf(last),
      }),
    );
  }
  // Step 2: the voices that tell one chapter only, when there is more than one voice.
  const told = (teller: LaneTeller) =>
    storyline.chapters.filter((chapter) => isToldBy(chapter, teller.id));
  const singles = tellers.length > 1 ? tellers.filter((teller) => told(teller).length === 1) : [];
  const singleMarks = singles.flatMap((teller) => told(teller).map(markOf));
  if (singles.length > 0) {
    parts.push(
      t('storyline.lanes.singles', {
        count: singles.length,
        names: list.format(singles.map(nameOf)),
        chapters: list.format(singleMarks),
      }),
    );
  }
  return parts.join(' ');
}

/** The bars, the lanes and the line under them, once at least one chapter has a voice. */
function LanesBody({
  storyline,
  labelOf,
  tellers,
}: Omit<PovLanesViewProps, 'slug'> & { tellers: LaneTeller[] }) {
  const markOf = useMarkOf(storyline, labelOf);
  const standOut = useStandOutLine(storyline, tellers, markOf);
  return (
    <>
      <PovShareBars tellers={tellers} chapters={storyline.chapters} />
      <PovLanesTable storyline={storyline} tellers={tellers} markOf={markOf} labelOf={labelOf} />
      {standOut !== '' && <p className="m-0 type-body text-ink">{standOut}</p>}
    </>
  );
}

/**
 * Renders the lanes.
 *
 * @returns the bars, the table and the line under it, or a plain line when there is nothing to
 *   show
 */
export function PovLanesView({ storyline, labelOf }: PovLanesViewProps) {
  const { t } = useAtlasTranslation();
  const tellers = laneTellers(storyline.characters, storyline.chapters);
  const hasChapters = storyline.chapters.length > 0;
  const hasTellers = tellers.length > 0;
  return (
    <div className="flex min-w-0 flex-col gap-8">
      {!hasChapters && (
        <p className="m-0 type-body text-ink-muted">{t('storyline.lanes.noChapters')}</p>
      )}
      {hasChapters && !hasTellers && (
        <p className="m-0 type-body text-ink-muted">{t('storyline.lanes.none')}</p>
      )}
      {hasChapters && hasTellers && (
        <LanesBody storyline={storyline} labelOf={labelOf} tellers={tellers} />
      )}
    </div>
  );
}
