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
 *
 * Two fillers (ABOUT-5; Robert, 22 Dec 2026, 20:26 UTC: the email button showed a Markdown link's
 * brackets): the few fields drawn as Markdown (isMarkdownField) turn an address into a link, every
 * other field (titles, buttons, cards, lines) shows the address as plain words.
 * What it calls: withBrand and withPlainBrand (src/features/website/lib/brandText.ts) and
 * fillClassicsCount.
 */
import { withBrand, withPlainBrand } from '@/features/website/lib/brandText';
import { interfaceLanguages } from '@/schemas/interfaceLanguages';
import type {
  LandingBlock,
  LandingBlockKind,
  LandingBlockWords,
  LandingContent,
  LandingLanguage,
  LandingSearch,
} from '@/schemas/landingPages';

import { withEveryLanguage } from './blockLanguages';
import { fillClassicsCount } from './classicsCount';

/** Fills every token in one text of one language; Markdown text gets links, other words none. */
type FillText = (text: string, isMarkdown: boolean) => string;

/** The blocks whose body is drawn as Markdown (CmsMarkdown in LandingBlockView, BuilderBlocks). */
const markdownBodyKinds: readonly LandingBlockKind[] = [
  'text',
  'prize',
  'how_to_enter',
  'who_can_enter',
  'rules',
  'picture_text',
];

/**
 * Says whether a field is drawn as Markdown, so an address in it may be a link.
 *
 * @param kind - the block's kind
 * @param field - the field's name, or an item's field name
 * @returns true for a text block's body and a question's answer
 */
function isMarkdownField(kind: LandingBlockKind, field: string): boolean {
  if (field === 'answer') return true;
  return field === 'body' && markdownBodyKinds.includes(kind);
}

/**
 * Fills the tokens in one language's words: every text field, every question and answer, and
 * every card or step.
 *
 * @param words - one language's words of a block
 * @param kind - the block's kind, which says which fields are Markdown
 * @param fill - fills the tokens of one text in that language
 * @returns a new words object with the brand's values
 */
function fillWords(
  words: LandingBlockWords,
  kind: LandingBlockKind,
  fill: FillText,
): LandingBlockWords {
  const filled: LandingBlockWords = {};
  for (const [field, value] of Object.entries(words)) {
    // Step 1: a plain text field.
    if (typeof value === 'string') {
      filled[field] = fill(value, isMarkdownField(kind, field));
      continue;
    }
    // Step 2: a list of questions or of cards and steps; each item keeps its own fields.
    filled[field] = value.map((item) => {
      const filledItem: Record<string, string> = {};
      for (const [itemField, itemValue] of Object.entries(item)) {
        filledItem[itemField] = fill(itemValue, itemField === 'answer');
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
  return (text, isMarkdown) => {
    const branded = isMarkdown ? withBrand(text) : withPlainBrand(text);
    return fillClassicsCount(branded, classicsCount, language);
  };
}

/**
 * Fills the tokens in one block, in every language it has.
 *
 * @param block - a stored block
 * @param classicsCount - how many classics a visitor can open, or null while unknown
 * @returns a new block with the brand's values
 */
function fillBlock(block: LandingBlock, classicsCount: number | null): LandingBlock {
  return withEveryLanguage(block, (words, language) =>
    fillWords(words, block.kind, fillerFor(language, classicsCount)),
  );
}

/**
 * Fills the tokens in the page's search title and description, so the browser tab names the product
 * as the first HTML does (server/landing-preview.ts; S1-E20-16).
 *
 * @param search - the page's search fields
 * @param classicsCount - how many classics a visitor can open, or null while unknown
 * @returns new search fields with the brand's values
 */
function fillSearch(search: LandingSearch, classicsCount: number | null): LandingSearch {
  const filled: LandingSearch = { ...search };
  for (const language of interfaceLanguages) {
    const words = search[language];
    if (words === undefined) continue;
    const fill = fillerFor(language, classicsCount);
    filled[language] = {
      title: fill(words.title, false),
      description: fill(words.description, false),
    };
  }
  return filled;
}

/**
 * Fills the brand tokens and the classics count in every block of a page's content and in its search
 * fields.
 *
 * @param content - the live version's content
 * @param classicsCount - how many classics a visitor can open; null says "thousands of"
 * @returns the same content with the brand's values in its words; nothing else changes
 */
export function withBrandWords(
  content: LandingContent,
  classicsCount: number | null = null,
): LandingContent {
  const blocks = content.blocks.map((block) => fillBlock(block, classicsCount));
  if (content.search === undefined) return { ...content, blocks };
  return { ...content, blocks, search: fillSearch(content.search, classicsCount) };
}
