/**
 * MarkedSceneBlock: one scene with marked phrases and a note to each, always in sight (story
 * S1-E11-126; board A13n-Guide). The notes stand beside the scene from 768 px, under it on a phone.
 *
 * Who shows it: GuideBlockView. What it calls: GuideWords and NumberedNotes.
 */
import type { GuideBlock } from '@/schemas/guideBlocks';

import { GuideWords, NumberedNotes } from './GuideWords';

/**
 * Renders the scene and its notes.
 *
 * @param props.block - the scene and its marks
 * @param props.language - the guide's language
 * @returns the box
 */
export function MarkedSceneBlock(props: {
  block: Extract<GuideBlock, { type: 'markedScene' }>;
  language: string;
}) {
  const { block, language } = props;
  const phrases = block.marks.map(({ phrase }, index) => ({ phrase, number: index + 1 }));
  return (
    <div className="grid grid-cols-1 overflow-clip rounded-card border border-border md:grid-cols-[minmax(0,9fr)_minmax(0,4fr)]">
      <div className="bg-guide-paper p-5 md:p-8">
        <GuideWords markdown={block.scene} language={language} look="story" phrases={phrases} />
      </div>
      <div className="bg-surface p-5 md:px-6 md:py-8">
        <NumberedNotes notes={block.marks.map(({ note }) => note)} language={language} />
      </div>
    </div>
  );
}
