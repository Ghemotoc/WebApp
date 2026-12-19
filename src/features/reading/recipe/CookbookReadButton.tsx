/**
 * CookbookReadButton: a cookbook's main hero button (COOK-4d, board K05 hero): "Start cooking",
 * which opens the first published recipe, where other books say "Start reading" and open chapter
 * one. A reader with a place keeps "Continue chapter 3", and one who finished keeps "Read again".
 * It lives in the recipe chunk so its words (the lazy "recipes" texts) travel only with
 * cookbooks; StoryHeroActions shows the ordinary button while this chunk loads.
 * Who uses it: StoryHeroActions, lazily, for a book of recipes. What it calls: StoryReadButton.
 */
import { StoryReadButton } from '@/features/library/components/StoryReadingActions';
import type { ChapterUnit } from '@/lib/chapter-kinds';

import { useRecipeTranslation } from '../registerRecipeTranslations';

/** What the button needs. */
interface CookbookReadButtonProps {
  storySlug: string;
  /** The first published recipe's code. */
  firstRecipeCode: string | null;
  unit: ChapterUnit;
}

/**
 * Renders the main button with the cookbook's words.
 *
 * @returns the button, or nothing while the book has no recipe to open
 */
export default function CookbookReadButton(props: CookbookReadButtonProps) {
  const { t } = useRecipeTranslation();
  return (
    <StoryReadButton
      storySlug={props.storySlug}
      firstChapterCode={props.firstRecipeCode}
      isHero
      unit={props.unit}
      startWords={t('book.startCooking')}
    />
  );
}
