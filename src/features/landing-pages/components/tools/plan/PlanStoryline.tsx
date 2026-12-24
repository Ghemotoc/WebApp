/**
 * PlanStoryline: the Storyline part of the sample plan (S1-E11-97): the acts side by side, each
 * with its chapters drawn by the chapter board's own card face, without the link, the menu and the
 * grip, because there is no real story behind them.
 * Who shows it: TryAtlasPanel. What it calls: BoardCardFace and parsePlanActs.
 */
import type { StorylineChapter } from '@/features/atlas/api/storyline';
import { BoardCardFace } from '@/features/atlas/components/BoardCardFace';
import { useAtlasTranslation } from '@/features/atlas/registerAtlasTranslations';

import { parsePlanActs, type PlanChapter } from '../../../lib/planSample';

/**
 * A sample chapter in the shape the planner reads from the database.
 *
 * @param chapter - the chapter as typed in the CMS
 * @returns the board's chapter, with nothing the card doesn't show
 */
function boardChapterOf(chapter: PlanChapter): StorylineChapter {
  return {
    code: `sample-${String(chapter.number)}`,
    position: chapter.number,
    title: chapter.title,
    status: chapter.isPublished ? 'published' : 'draft',
    kind: 'chapter',
    planningStatus: 'drafting',
    povCharacterId: null,
    povIsNarrator: false,
    actId: null,
    wordCount: chapter.wordCount,
    wordTarget: null,
    worldDate: '',
    worldSort: null,
  };
}

/**
 * Renders the part.
 *
 * @param props.chapters - the block's chapter lines
 * @returns one column an act from 1024 px, one under the other below
 */
export function PlanStoryline({ chapters }: { chapters: string }) {
  const { t } = useAtlasTranslation();
  return (
    <div className="grid min-w-0 gap-6 lg:auto-cols-fr lg:grid-flow-col">
      {parsePlanActs(chapters).map((act) => (
        <div key={act.name} className="flex min-w-0 flex-col gap-2">
          <h4 className="m-0 type-subheading text-ink-heading">{act.name}</h4>
          <ul className="m-0 flex list-none flex-col divide-y divide-hairline p-0">
            {act.chapters.map((chapter) => (
              <li key={chapter.number} className="min-w-0">
                {/* The card keeps 24 px for its grip; without one, the words line up with the act. */}
                <div className="-ml-6">
                  <BoardCardFace
                    slug="sample"
                    chapter={boardChapterOf(chapter)}
                    label={t('storyline.board.chapterNumber', { number: chapter.number })}
                    povName={chapter.teller}
                    menu={null}
                    grip={<></>}
                    isCopy
                  />
                </div>
              </li>
            ))}
          </ul>
        </div>
      ))}
    </div>
  );
}
