/**
 * Fills the brand tokens ({{productName}} and friends) in a landing page's words, the way the rest
 * of the CMS does (bundle ABOUT-1, the About us page; decided 17 Oct 2026, 12:47: the product name
 * is never typed into content, so a rename is one change in src/config/brand.ts).
 *
 * Since LANDING-FIX-1a it also fills {{classicsCount}} with how many classics a visitor can open,
 * written for each language ("4,475", "4.475 de").
 *
 * Who calls it: fetchPublicLandingPage() in api/landingPages.ts, so every block a visitor sees
 * shows the brand's values. The staff editor keeps the tokens, so staff edit what is stored.
 * What it calls: withBrand (src/features/website/lib/brandText.ts) and fillClassicsCount.
 */
import { withBrand } from '@/features/website/lib/brandText';
import type {
  LandingBlock,
  LandingBlockWords,
  LandingContent,
  LandingLanguage,
} from '@/schemas/landingPages';

import { fillClassicsCount } from './classicsCount';

/** Fills every token in one text of one language. */
type FillText = (text: string) => string;

/**
 * Fills the tokens in one language's words: every text field, every question and answer, and
 * every card or step.
 *
 * @param words - one language's words of a block
 * @param fill - fills the tokens of one text in that language
 * @returns a new words object with the brand's values
 */
function fillWords(words: LandingBlockWords, fill: FillText): LandingBlockWords {
  const filled: LandingBlockWords = {};
  for (const [field, value] of Object.entries(words)) {
    // Step 1: a plain text field.
    if (typeof value === 'string') {
      filled[field] = fill(value);
      continue;
    }
    // Step 2: a list of questions or of cards and steps; each item keeps its own fields.
    filled[field] = value.map((item) => {
      const filledItem: Record<string, string> = {};
      for (const [itemField, itemValue] of Object.entries(item)) {
        filledItem[itemField] = fill(itemValue);
      }
      return filledItem;
    }) as typeof value;
  }
  return filled;
}

/**
 * The filler for one language: the brand's values, then the classics count.
 *
 * @returns a function that fills one text
 */
function fillerFor(language: LandingLanguage, classicsCount: number | null): FillText {
  return (text) => fillClassicsCount(withBrand(text), classicsCount, language);
}

/**
 * Fills the tokens in one block, in both languages.
 *
 * @param block - a stored block
 * @param classicsCount - how many classics a visitor can open, or null while unknown
 * @returns a new block with the brand's values
 */
function fillBlock(block: LandingBlock, classicsCount: number | null): LandingBlock {
  return {
    ...block,
    ro: fillWords(block.ro, fillerFor('ro', classicsCount)),
    en: fillWords(block.en, fillerFor('en', classicsCount)),
  };
}

/**
 * Fills the brand tokens and the classics count in every block of a page's content.
 *
 * @param content - the live version's content
 * @param classicsCount - how many classics a visitor can open; null says "thousands of"
 * @returns the same content with the brand's values in its words; nothing else changes
 */
export function withBrandWords(
  content: LandingContent,
  classicsCount: number | null = null,
): LandingContent {
  return { ...content, blocks: content.blocks.map((block) => fillBlock(block, classicsCount)) };
}
