/**
 * TryRecipeBlock: the Cookbooks page's try box (S1-E11-99; Anna's drawing of 23 Dec 2026): a recipe
 * whose amounts follow the servings a visitor picks. Nothing is stored or sent.
 * The recipe parts and their texts load with this block, so other product pages don't carry them;
 * a box of about the same height holds the place until then.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: TryRecipeSample (lazy).
 */
import { lazy, Suspense, useId } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';

/** The working recipe, in a chunk of its own with the recipe texts. */
const TryRecipeSample = lazy(() => import('./TryRecipeSample'));

/**
 * Renders the box.
 *
 * @returns the section, named by the recipe's name
 */
export function TryRecipeBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className="grid min-h-[620px] min-w-0 content-start gap-x-10 gap-y-4 rounded-card bg-paper p-5 sm:p-8 md:min-h-[400px] md:grid-cols-[minmax(0,1fr)_minmax(0,1.2fr)]"
    >
      <h2 id={headingId} className="m-0 type-heading text-ink-heading md:col-span-2">
        {wordsOf(block, language, 'heading')}
      </h2>
      <Suspense fallback={null}>
        <TryRecipeSample
          sampleKey={block.id}
          serves={wordsOf(block, language, 'serves')}
          ingredients={wordsOf(block, language, 'ingredients')}
          steps={wordsOf(block, language, 'recipe_steps')}
        />
      </Suspense>
    </section>
  );
}
