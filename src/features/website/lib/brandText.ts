/**
 * Fills the brand placeholders in CMS text (decided 17 Oct 2026, 12:47: the product name is never
 * typed into content, so a rename is one change in src/config/brand.ts).
 *
 * Two ways to fill them: withBrand for Markdown text, where an address becomes a link, and
 * withPlainBrand for words drawn as they are (a button, a title), where it stays plain words.
 *
 * Who calls it: every website component that shows CMS text.
 */
import { brand } from '@/config/brand';
import { fillBrandTokens, fillBrandTokensPlain } from '@/features/legal/lib/fillBrandTokens';

/**
 * Fills {{productName}} and the other brand tokens.
 *
 * @param text - CMS text
 * @returns the text with the brand's values
 */
export function withBrand(text: string): string {
  return fillBrandTokens(text, brand);
}

/**
 * Fills the brand tokens in words that aren't Markdown, such as a button's: an address is its
 * words alone.
 *
 * @param text - CMS words drawn as they are
 * @returns the words with the brand's values
 */
export function withPlainBrand(text: string): string {
  return fillBrandTokensPlain(text, brand);
}
