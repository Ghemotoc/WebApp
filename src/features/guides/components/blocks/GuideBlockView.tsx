/**
 * GuideBlockView: draws one visual block of a guide's step (story S1-E11-126; boards A13n-Guide and
 * A13n-GuideBlocks).
 *
 * A block this version of the site doesn't know never gets here: readGuideBlocks leaves it out, so
 * an open tab older than the text still shows the guide.
 * Who shows it: GuideStepBody. What it calls: the component of each block type.
 */
import type { GuideBlock } from '@/schemas/guideBlocks';

import { ChecklistBlock } from './ChecklistBlock';
import { FilledCardBlock } from './FilledCardBlock';
import { LineInTime } from './LineInTime';
import { MarkedSceneBlock } from './MarkedSceneBlock';
import { PictureWithMarksBlock } from './PictureWithMarksBlock';
import { ScenesBlock } from './ScenesBlock';

/**
 * Renders the block.
 *
 * @param props.block - the block
 * @param props.language - the guide's language
 * @returns the block's own component
 */
export function GuideBlockView({ block, language }: { block: GuideBlock; language: string }) {
  switch (block.type) {
    case 'scenes':
      return <ScenesBlock block={block} language={language} />;
    case 'markedScene':
      return <MarkedSceneBlock block={block} language={language} />;
    case 'filledCard':
      return <FilledCardBlock block={block} language={language} />;
    case 'lineInTime':
      return <LineInTime points={block.timePoints} language={language} />;
    case 'checklist':
      return <ChecklistBlock questions={block.questions} language={language} />;
    case 'pictureWithMarks':
      return <PictureWithMarksBlock block={block} language={language} />;
  }
}
