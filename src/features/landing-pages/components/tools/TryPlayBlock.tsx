/**
 * TryPlayBlock: the Plays page's try box (S1-E11-92; Anna's drawing of 23 Dec 2026). A visitor
 * types or pastes a scene on the left and sees on the right what readers see. It starts with a
 * short scene from the CMS.
 *
 * Nothing is saved or sent. A plain text area, so Enter, Tab and paste work as everywhere; the
 * right side is a named part of the page, not a live region, so a screen reader isn't interrupted
 * at every key.
 * Who shows it: ToolHero (inside the hero band) and ToolBlockView (anywhere else on a page). What
 * it calls: readTypedPlay, PlayLines and useTriedValue.
 */
import { useId } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import { readTypedPlay } from '../../lib/typedPlay';

import { PlayLines } from './PlayLines';

/** The most a visitor can type, about ten pages of a script. */
const longestScene = 20000;

/** One half's padding: 32 px, 20 px while the halves stand one under the other. */
const halfClass = 'flex min-w-0 flex-col gap-4 p-5 md:p-8';

/**
 * Renders the box.
 *
 * @returns the section
 */
export function TryPlayBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const fieldId = useId();
  const readersId = useId();
  const [scene, setScene] = useTriedValue(`${block.id}-scene`, wordsOf(block, language, 'scene'));
  return (
    <section
      aria-label={wordsOf(block, language, 'heading')}
      className="grid min-w-0 overflow-hidden rounded-card bg-story-paper md:grid-cols-2"
    >
      {/* Step 1: where the visitor types. */}
      <div className={halfClass}>
        <h2 className="m-0 type-heading text-ink-heading">
          <label htmlFor={fieldId}>{wordsOf(block, language, 'typed_label')}</label>
        </h2>
        <textarea
          id={fieldId}
          value={scene}
          maxLength={longestScene}
          spellCheck={false}
          onChange={(event) => setScene(event.target.value)}
          className="min-h-[260px] w-full flex-1 resize-none rounded-field bg-transparent type-long text-ink-heading md:min-h-[340px]"
        />
      </div>
      {/* Step 2: the same scene in the reader's play layout. */}
      <div
        role="group"
        aria-labelledby={readersId}
        className={`${halfClass} border-t border-hairline md:border-t-0 md:border-l`}
      >
        <h2 id={readersId} className="m-0 type-heading text-ink-heading">
          {wordsOf(block, language, 'readers_label')}
        </h2>
        <PlayLines lines={readTypedPlay(scene)} />
      </div>
    </section>
  );
}
