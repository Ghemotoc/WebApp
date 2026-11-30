/**
 * Fills the brand tokens ({{productName}} and friends) in a landing page's words, the way the rest
 * of the CMS does (bundle ABOUT-1, the About us page; decided 17 Oct 2026, 12:47: the product name
 * is never typed into content, so a rename is one change in src/config/brand.ts).
 *
 * Who calls it: fetchPublicLandingPage() in api/landingPages.ts, so every block a visitor sees
 * shows the brand's values. The staff editor keeps the tokens, so staff edit what is stored.
 * What it calls: withBrand (src/features/website/lib/brandText.ts).
 */
import { withBrand } from '@/features/website/lib/brandText';
import type { LandingBlock, LandingBlockWords, LandingContent } from '@/schemas/landingPages';

/**
 * Fills the tokens in one language's words: every text field, every question and answer, and
 * every card or step.
 *
 * @param words - one language's words of a block
 * @returns a new words object with the brand's values
 */
function fillWords(words: LandingBlockWords): LandingBlockWords {
  const filled: LandingBlockWords = {};
  for (const [field, value] of Object.entries(words)) {
    // Step 1: a plain text field.
    if (typeof value === 'string') {
      filled[field] = withBrand(value);
      continue;
    }
    // Step 2: a list of questions or of cards and steps; each item keeps its own fields.
    filled[field] = value.map((item) => {
      const filledItem: Record<string, string> = {};
      for (const [itemField, itemValue] of Object.entries(item)) {
        filledItem[itemField] = withBrand(itemValue);
      }
      return filledItem;
    }) as typeof value;
  }
  return filled;
}

/**
 * Fills the tokens in one block, in both languages.
 *
 * @param block - a stored block
 * @returns a new block with the brand's values
 */
function fillBlock(block: LandingBlock): LandingBlock {
  return { ...block, ro: fillWords(block.ro), en: fillWords(block.en) };
}

/**
 * Fills the brand tokens in every block of a page's content.
 *
 * @param content - the live version's content
 * @returns the same content with the brand's values in its words; nothing else changes
 */
export function withBrandWords(content: LandingContent): LandingContent {
  return { ...content, blocks: content.blocks.map(fillBlock) };
}
