/**
 * Unit tests for the count of texts a language still misses, the words of the languages beside
 * Romanian and English, and the names of their problems (story S1-E18-21).
 */
import type { TFunction } from 'i18next';
import { describe, expect, it } from 'vitest';

import { landingContentSchema, type LandingContent } from '@/schemas/landingPages';

import { addQuestion, newBlock, withQuestionPart, withWords } from './blocks';
import { withBrandWords } from './brandWords';
import { countMissingTexts } from './editedLanguages';
import { labelOfField } from './problemLabels';

/** A page with a hero title and one question in English. */
function samplePage(): LandingContent {
  const hero = withWords(newBlock('hero', 'one'), 'en', 'title', 'About {{productName}}');
  let questions = withWords(newBlock('questions', 'two'), 'en', 'heading', 'Questions');
  questions = withQuestionPart(questions, { language: 'en', index: 0, part: 'question' }, 'Free?');
  questions = withQuestionPart(questions, { language: 'en', index: 0, part: 'answer' }, 'Yes.');
  return { theme: 'plum', blocks: [hero, questions] };
}

describe('a landing page in another language', () => {
  it('counts each text English has and the language doesn’t, a question once', () => {
    const page = samplePage();
    expect(countMissingTexts(page, 'sv')).toBe(3);
    expect(countMissingTexts(page, 'en')).toBe(0);
    const [hero, questions] = page.blocks;
    if (hero === undefined || questions === undefined) throw new Error('The sample has two blocks');
    const titled = { ...page, blocks: [withWords(hero, 'sv', 'title', 'Om oss'), questions] };
    expect(countMissingTexts(titled, 'sv')).toBe(2);
    // Half a question is still an unfinished one.
    const half = withQuestionPart(
      questions,
      { language: 'sv', index: 0, part: 'question' },
      'Gratis?',
    );
    expect(countMissingTexts({ ...page, blocks: [hero, half] }, 'sv')).toBe(3);
  });

  it('a new question joins every language the block has', () => {
    const block = withQuestionPart(
      newBlock('questions', 'two'),
      { language: 'sv', index: 0, part: 'question' },
      'Gratis?',
    );
    expect(addQuestion(block).sv?.items).toHaveLength(2);
    expect(addQuestion(newBlock('questions', 'three')).sv).toBeUndefined();
  });

  it('keeps its words when the page is read, with the brand’s name filled in', () => {
    const page = samplePage();
    const [hero] = page.blocks;
    if (hero === undefined) throw new Error('The sample has a hero');
    const swedish = withWords(hero, 'sv', 'title', 'Om {{productName}}');
    const read = landingContentSchema.parse({ ...page, blocks: [swedish] });
    expect(read.blocks[0]?.sv?.title).toBe('Om {{productName}}');
    expect(withBrandWords(read).blocks[0]?.sv?.title).not.toContain('{{');
  });

  it('a problem names the language it is in', () => {
    const t = ((key: string) => key) as unknown as TFunction;
    expect(labelOfField('blocks.0.sv.title', samplePage(), t)).toBe(
      'editor.blockName, Svenska: editor.fields.title',
    );
    expect(labelOfField('blocks.1.sv', samplePage(), t)).toBe('editor.blockName, Svenska');
  });
});
