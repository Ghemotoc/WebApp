/**
 * RecipeNotes: what follows the steps in a Recipe chapter (COOK-2b, board K01): Tips, The story
 * behind it, the allergen and diet line ("Contains: gluten, eggs · Vegetarian") and the fixed food
 * safety line every recipe ends with. The safety line is interface text, never the writer's: the
 * allergen ticks are the writer's own help for readers, not a tested claim (cookbooks plan,
 * safety and legal).
 * Who uses it: RecipeChapter. What it calls: Notice; the line's {{productName}} is the brand name from src/config/brand.ts,
 * filled in by src/lib/i18n.ts.
 */
import { Notice } from '@/components/ui/Notice';
import type { RecipeFields } from '@/schemas/layoutFields';
import { wordsInSentence } from '@/lib/wordInSentence';

import { useRecipeTranslation } from '../registerRecipeTranslations';

/** Tips as a list, when the writer gave any. */
function RecipeTips({ tips }: { tips: string[] }) {
  const { t } = useRecipeTranslation();
  if (tips.length === 0) return null;
  return (
    <section aria-labelledby="recipe-tips" className="mb-8 flex flex-col gap-3">
      <h2 id="recipe-tips" className="m-0 type-heading text-ink-heading">
        {t('tips')}
      </h2>
      <ul className="m-0 flex list-disc flex-col gap-2 pl-6 type-long">
        {tips.map((tip, index) => (
          <li key={index}>{tip}</li>
        ))}
      </ul>
    </section>
  );
}

/** "Contains: gluten, eggs · Vegetarian", from the writer's ticks; nothing when none is ticked. */
function RecipeContainsLine({ fields }: { fields: RecipeFields }) {
  const { t, i18n } = useRecipeTranslation();
  if (fields.allergens.length === 0 && fields.diet.length === 0) return null;
  // Allergens read in lower case inside the sentence; diets keep their capital, as on the board.
  const allergens = fields.allergens
    .map((allergen) => wordsInSentence(t(`allergens.${allergen}`), i18n.language))
    .join(', ');
  const diets = fields.diet.map((diet) => t(`diets.${diet}`));
  return (
    <p className="m-0 mb-6 flex flex-wrap gap-x-2 type-body">
      {allergens !== '' && (
        <span>
          <b>{t('contains')}</b> {allergens}
        </span>
      )}
      {diets.map((diet, index) => (
        <b key={diet}>
          {/* The dot stands between two facts, so the line never starts with one (COOK-QA). */}
          {(allergens !== '' || index > 0) && (
            <span aria-hidden="true" className="font-normal text-ink-muted">
              {'· '}
            </span>
          )}
          {diet}
        </b>
      ))}
    </p>
  );
}

/**
 * Renders the notes after the steps.
 *
 * @param props.fields - the recipe's fields
 * @param props.writerName - the writer's pen name or @username, under The story behind it
 * @returns tips, the story behind it, the contains line and the safety line
 */
export function RecipeNotes({ fields, writerName }: { fields: RecipeFields; writerName: string }) {
  const { t } = useRecipeTranslation();
  return (
    <>
      <RecipeTips tips={fields.tips} />
      {fields.story_behind !== undefined && (
        <aside
          aria-labelledby="recipe-story-behind"
          className="mb-8 rounded-card border border-border bg-surface px-5 py-4"
        >
          <h2 id="recipe-story-behind" className="m-0 mb-2 type-subheading text-ink-heading">
            {t('storyBehind')}
          </h2>
          <p className="m-0 type-long whitespace-pre-line">{fields.story_behind}</p>
          <p className="m-0 mt-2 type-meta text-ink-muted">{writerName}</p>
        </aside>
      )}
      <RecipeContainsLine fields={fields} />
      <Notice tone="info" title={t('safety.title')}>
        {t('safety.line')}
      </Notice>
    </>
  );
}
