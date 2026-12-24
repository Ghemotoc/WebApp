/**
 * RenameCastBlock: change a character's name in the cast and see it change in the scene
 * (S1-E11-92; Anna's drawing of 23 Dec 2026), as the chapter editor does for the open scene.
 * Nothing is saved or sent.
 * Who shows it: ToolBlockView. What it calls: TryBand, PlayLines, renameSpeaker and useTriedValue.
 */
import { useId } from 'react';

import { TextInput } from '@/components/ui/TextInput';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import { readTypedPlay, renameSpeaker } from '../../lib/typedPlay';

import { PlayLines } from './PlayLines';
import { TryBand } from './TryBand';

/** The longest name the box takes; the same limit as the block's "name" field. */
const longestName = 24;

/**
 * Renders the band.
 *
 * @returns the section
 */
export function RenameCastBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const fieldId = useId();
  const sceneName = wordsOf(block, language, 'name');
  const [name, setName] = useTriedValue(`${block.id}-name`, sceneName);
  const lines = readTypedPlay(wordsOf(block, language, 'scene'));
  return (
    <TryBand
      tint={block.tint}
      heading={wordsOf(block, language, 'heading')}
      body={wordsOf(block, language, 'body')}
      control={
        <div className="max-w-[360px]">
          <TextInput
            id={fieldId}
            label={wordsOf(block, language, 'field_label')}
            value={name}
            maxLength={longestName}
            autoComplete="off"
            onChange={(event) => setName(event.target.value)}
          />
        </div>
      }
    >
      <PlayLines lines={renameSpeaker(lines, sceneName, name)} />
    </TryBand>
  );
}
