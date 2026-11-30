/**
 * Tests for filling the brand tokens in a landing page's words (bundle ABOUT-1).
 * Proves: every text field, question, answer and card shows the brand's product name in both
 * languages, and the parts that aren't words (the link, the theme) stay as stored.
 */
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import type { LandingContent } from '@/schemas/landingPages';

import { withBrandWords } from './brandWords';

/** A page with a hero, cards, questions and a call to action, each naming the product. */
const storedContent: LandingContent = {
  theme: 'plum',
  blocks: [
    {
      id: 'hero',
      kind: 'hero',
      ro: { title: 'Despre {{productName}}', intro: '' },
      en: { title: 'About {{productName}}', intro: '' },
    },
    {
      id: 'cards',
      kind: 'cards',
      ro: { heading: 'Carduri', entries: [{ title: '{{productName}}', body: 'Corp' }] },
      en: { heading: 'Cards', entries: [{ title: 'Body', body: 'Made by {{productName}}' }] },
    },
    {
      id: 'questions',
      kind: 'questions',
      ro: { heading: 'Întrebări', items: [{ question: 'Q', answer: 'A' }] },
      en: {
        heading: 'Questions',
        items: [{ question: 'Is {{productName}} free?', answer: 'Yes.' }],
      },
    },
    {
      id: 'contact',
      kind: 'call_to_action',
      ro: { heading: 'Scrie-ne', button_label: 'Contactează-ne' },
      en: { heading: 'Write to us', button_label: 'Contact us' },
      link: '/contact',
    },
  ],
} as LandingContent;

/**
 * One block's words in one language, failing the test when the block is missing.
 *
 * @param content - a page's content
 * @param index - the block's place on the page
 * @param language - 'ro' or 'en'
 * @returns the words
 */
function wordsAt(content: LandingContent, index: number, language: 'ro' | 'en') {
  const block = content.blocks[index];
  if (block === undefined) throw new Error(`No block at ${index}.`);
  return block[language];
}

describe('withBrandWords', () => {
  it('shows the product name in every text field in both languages', () => {
    const filled = withBrandWords(storedContent);

    expect(wordsAt(filled, 0, 'en').title).toBe(`About ${brand.productName}`);
    expect(wordsAt(filled, 0, 'ro').title).toBe(`Despre ${brand.productName}`);
  });

  it('shows the product name in cards, questions and answers too', () => {
    const filled = withBrandWords(storedContent);

    expect(wordsAt(filled, 1, 'ro').entries).toEqual([{ title: brand.productName, body: 'Corp' }]);
    expect(wordsAt(filled, 2, 'en').items).toEqual([
      { question: `Is ${brand.productName} free?`, answer: 'Yes.' },
    ]);
    expect(JSON.stringify(filled)).not.toContain('{{productName}}');
  });

  it('keeps the link and the theme as stored, and leaves the stored content unchanged', () => {
    const filled = withBrandWords(storedContent);

    expect(filled.theme).toBe('plum');
    expect(filled.blocks[3]?.link).toBe('/contact');
    expect(wordsAt(storedContent, 0, 'en').title).toBe('About {{productName}}');
  });
});
