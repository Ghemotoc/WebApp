/**
 * Tests for the link cards in every language of the site (S1-E18-36; Robert, 24 Dec 2026: "The link
 * previews also need to be localised and translated"). Each card is built as a tree, without
 * drawing it. Who runs it: Vitest's "scripts" project, on every pull request.
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { interfaceLanguages, type InterfaceLanguage } from '../../../src/schemas/interfaceLanguages';

import { cardWordsByLanguage } from './card-words';
import type { CardBrand, CardDetails, CardNode, LandingCardDetails, StoryCardDetails } from './cards';
import { cardAltText, cardTreeFor } from './drawings';
import { pageCardOf } from './website-drawings';

const brand: CardBrand = { name: 'Example', mark: 'data:,', markOnDark: 'data:,' };

/** Every word a card draws, in order. */
function textsOf(node: CardNode | string): string[] {
  if (typeof node === 'string') return [node];
  const { children } = node.props;
  if (children === undefined) return [];
  return (Array.isArray(children) ? children : [children]).flatMap(textsOf);
}

/** An 18+ story in one language, which says "For mature readers" above its title. */
function matureStory(language: InterfaceLanguage): StoryCardDetails {
  return {
    kind: 'story',
    language,
    title: 'Salt',
    writer: '@lia',
    blurb: null,
    rating: '18_plus',
    category_slug: 'fiction',
    genre: null,
    completion: 'ongoing',
    chapter_count: 15,
    year: null,
    cover: { kind: 'automatic', background: null, style: null },
  };
}

/** One card of each kind whose words are the site's own. */
function siteWordCards(language: InterfaceLanguage): CardDetails[] {
  return [
    matureStory(language),
    { ...matureStory(language), kind: 'classic', rating: 'all_ages', year: 1890 },
    { kind: 'writer', language, name: 'Lia', line: null, story_count: 3, chapter_count: 4 },
    { kind: 'space', language, name: 'Sea', posting: 'members' },
    { kind: 'thread', language, title: 'Who?', space_name: 'Sea' },
    { kind: 'private_space', language },
    { kind: 'class', language },
    { kind: 'invite', language },
  ];
}

/**
 * One of the interface's text files.
 *
 * @param language - the language
 * @param file - the file's name
 * @returns its texts
 */
function textsIn(language: InterfaceLanguage, file: string): Record<string, unknown> {
  return JSON.parse(readFileSync(`src/locales/${language}/${file}.json`, 'utf8')) as Record<string, unknown>;
}

describe('the link cards in every language', () => {
  it.each(interfaceLanguages)('repeat the words of the editor and of Together as those pages write them: %s', (language) => {
    const { piece } = cardWordsByLanguage[language].card;
    // The editor's line ends with an ellipsis; a picture ends it with a full stop.
    const plain = (text: unknown) => String(text).replace(/\s?[….]$/u, '');
    const editor = textsIn(language, 'editor');
    expect(piece.chapterTitle).toBe(editor.titleLabel);
    expect(plain(piece.startWriting)).toBe(plain(editor.bodyPlaceholder));
    const together = textsIn(language, 'forums').together as Record<string, { title: string }>;
    expect([piece.sayHello, piece.swapChapter, piece.nowReading]).toEqual(
      [together.hello, together.swap, together.reading].map((box) => box?.title),
    );
  });

  it.each(interfaceLanguages)('have every word filled in: %s', (language) => {
    const words = cardWordsByLanguage[language];
    for (const details of siteWordCards(language)) {
      const drawn = [...textsOf(cardTreeFor(details, words, brand)), cardAltText(details, words, brand.name)];
      expect(drawn.join(' ')).not.toMatch(/\{\{|undefined/);
    }
  });

  it.each(interfaceLanguages)('say in full that a story is for adults: %s', (language) => {
    const words = cardWordsByLanguage[language];
    const drawn = textsOf(cardTreeFor(matureStory(language), words, brand)).join(' ');
    expect(drawn.toLocaleLowerCase(language)).toContain(
      words.card.forMatureReaders.toLocaleLowerCase(language),
    );
  });

  it('are not English in any other language', () => {
    const inviteLines = interfaceLanguages.map((language) => cardWordsByLanguage[language].card.inviteLine);
    expect(new Set(inviteLines).size).toBeGreaterThanOrEqual(9);
    expect(inviteLines.filter((line) => line === cardWordsByLanguage.en.card.inviteLine)).toHaveLength(1);
  });

  it('read a landing page’s hero in the card’s language, else in English', () => {
    const landing: LandingCardDetails = {
      kind: 'landing',
      language: 'sv',
      page_type: 'information',
      hero: { ro: { title: 'Aplicațiile' }, en: { title: 'The apps' }, sv: { title: 'Apparna', intro: 'Läs mer.' } },
      tool: null,
      covers: null,
    };
    const cardIn = (language: InterfaceLanguage) =>
      pageCardOf({ ...landing, language }, cardWordsByLanguage[language], brand.name);
    expect(cardIn('sv')).toMatchObject({ title: ['Apparna'], line: 'Läs mer.' });
    expect(cardIn('de').title).toEqual(['The apps']);
  });
});
