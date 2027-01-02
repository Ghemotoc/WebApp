/**
 * Unit tests for the link preview cards of NEWLOOK-13b part 2 (boards P02, P04 and P07): the
 * chapter card, the public space and thread cards, the two cards that name nothing (a private
 * space and a class), their alt texts, and the zero counts the cards leave out. The drawing
 * library itself only runs in the Edge Function, so these read the plain trees the drawings build.
 */
import { describe, expect, it } from 'vitest';

import englishWords from '../../../src/locales/en/linkCards.json';
import romanianWords from '../../../src/locales/ro/linkCards.json';

import { canDrawCard } from './can-draw';
import {
  cardColours,
  type CardBrand,
  type CardChild,
  type CardNode,
  type CardWords,
  type ChapterCardDetails,
  type SpaceCardDetails,
  type StoryCardDetails,
  type ThreadCardDetails,
  type WriterCardDetails,
} from './cards';
import { cardAltText, cardTreeFor } from './drawings';
import { chapterPlace } from './more-drawings';

/** A stand-in brand: tests never type the product's real name (CLAUDE.md, names are settings). */
const brand: CardBrand = { name: 'Example', mark: 'data:image/svg+xml;base64,AC==', markOnDark: 'data:image/svg+xml;base64,AD==' };
const english: CardWords = englishWords;
const romanian: CardWords = romanianWords;

/** Chapter 15 of 15 of an Everyone story. */
function chapter(overrides: Partial<ChapterCardDetails> = {}): ChapterCardDetails {
  return {
    kind: 'chapter',
    language: 'en',
    story_title: 'The Lantern Keeper',
    writer: 'Mara Ilie',
    genre: 'Fantasy',
    rating: 'all_ages',
    cover: { kind: 'drawn', background: 'violet', style: 'label' },
    chapter_kind: 'chapter',
    kind_number: 15,
    last_kind_number: 15,
    is_poem: false,
    title: 'The Harbour',
    minutes: 9,
    ...overrides,
  };
}

/** A public space where members post. */
function space(overrides: Partial<SpaceCardDetails> = {}): SpaceCardDetails {
  return { kind: 'space', language: 'en', name: 'Sea stories', posting: 'members', ...overrides };
}

/** A thread in that space. */
function thread(overrides: Partial<ThreadCardDetails> = {}): ThreadCardDetails {
  return { kind: 'thread', language: 'en', title: 'Who keeps the last lantern?', space_name: 'Sea stories', ...overrides };
}

/**
 * Every word a card draws, in order.
 *
 * @param child - a card or part of one
 * @returns the texts
 */
function textsOf(child: CardChild | CardChild[] | undefined): string[] {
  if (child === undefined) return [];
  if (Array.isArray(child)) return child.flatMap((part) => textsOf(part));
  if (typeof child === 'string') return [child];
  return textsOf(child.props.children);
}

/**
 * The words of a card, joined.
 *
 * @param card - the card
 * @returns the words
 */
function wordsOf(card: CardNode): string {
  return textsOf(card).join(' ');
}

describe('where a chapter sits', () => {
  it('says "Chapter 15 of 15" once the writer marked a last chapter', () => {
    expect(chapterPlace(chapter(), english)).toBe('Chapter 15 of 15');
  });

  it('leaves out "of N" while no last chapter is marked (CALM-6)', () => {
    expect(chapterPlace(chapter({ last_kind_number: null }), english)).toBe('Chapter 15');
  });

  it('names a prologue by its kind and a poem as a poem', () => {
    expect(chapterPlace(chapter({ chapter_kind: 'prologue', kind_number: null }), english)).toBe('Prologue');
    expect(chapterPlace(chapter({ is_poem: true, kind_number: 3, last_kind_number: null }), english)).toBe('Poem 3');
  });

  it('writes the place in Romanian', () => {
    expect(chapterPlace(chapter({ language: 'ro' }), romanian)).toBe('Capitolul 15 din 15');
  });
});

describe('the chapter card, in its story’s colors', () => {
  it('shows the title, the story, by the writer on its own line, the place and Read chapter', () => {
    const card = cardTreeFor(chapter(), english, brand);
    const texts = wordsOf(card);
    expect(card.props.style?.background).toBe('#FFE98A');
    // The place stands last, just above the button; nothing stands above the title.
    expect(texts).toContain('by Mara Ilie Chapter 15 of 15 Read chapter');
    expect(texts).toContain('The Harbour');
    // Version 95 (Robert, 12 Dec 2026): the story's name on one line, "by …" on its own line under it.
    expect(texts).toContain('The Lantern Keeper');
    expect(texts).toContain('by Mara Ilie');
    expect(texts).not.toContain('The Lantern Keeper · by Mara Ilie');
    expect(texts).toContain('Read chapter');
    expect(texts).not.toContain('min read');
    expect(texts).not.toContain('Fantasy');
  });

  it('uses the place as the title when the chapter has none', () => {
    const texts = wordsOf(cardTreeFor(chapter({ title: null }), english, brand));
    expect(texts.match(/Chapter 15/g)).toHaveLength(1);
  });

  it('names the chapter, its story and writer in the alt text', () => {
    const alt = cardAltText(chapter(), english, brand.name);
    expect(alt).toContain('The Harbour');
    expect(alt).toContain('The Lantern Keeper');
    expect(alt).toContain('Mara Ilie');
  });

  it('refuses a chapter title the fonts can’t draw', () => {
    expect(canDrawCard(chapter({ title: '港口' }))).toBe(false);
  });
});

describe('the space and thread cards (board P04, green)', () => {
  it('shows a public space’s name and who may post above Open space, never a post or its writer', () => {
    const card = cardTreeFor(space(), english, brand);
    const texts = wordsOf(card);
    expect(card.props.style?.background).toBe(cardColours.green);
    expect(texts).toContain('Sea stories');
    // Version 97: who may post is the line above the button, whole, and nothing sits beside it.
    expect(texts).toContain('Sea stories Anyone can read. Members post. Open space');
  });

  it('says anyone can post when the space lets anyone post', () => {
    const texts = wordsOf(cardTreeFor(space({ posting: 'anyone' }), english, brand));
    expect(texts).toContain('Anyone can read and post.');
  });

  it('shows a thread’s title, its space and Join the talk', () => {
    const texts = wordsOf(cardTreeFor(thread(), english, brand));
    expect(texts).toContain('lantern? Thread · Sea stories Join the talk');
    expect(texts).toContain('Join the talk');
    expect(cardAltText(thread(), english, brand.name)).toContain('Sea stories');
  });
});

describe('the cards that name nothing (board P04, P07)', () => {
  it('draws a private space on the box colour with no name', () => {
    const card = cardTreeFor({ kind: 'private_space', language: 'en' }, english, brand);
    expect(card.props.style?.background).toBe(cardColours.box);
    expect(wordsOf(card)).toContain('Members only');
    expect(wordsOf(card)).not.toContain('Private space');
    expect(wordsOf(card)).toContain('Log in to open');
  });

  it('keeps a long space name on one line: "Thread" drops, the name is cut', () => {
    const name = 'The very long circle of fantasy writers who meet on Thursdays';
    const texts = wordsOf(cardTreeFor(thread({ space_name: name }), english, brand));
    expect(texts).not.toContain('Thread ·');
    expect(texts).toContain('The very long circle of fantasy writers…');
  });

  it('draws a class on pink with no school, teacher or pupil', () => {
    const card = cardTreeFor({ kind: 'class', language: 'ro' }, romanian, brand);
    expect(card.props.style?.background).toBe(cardColours.pink);
    expect(wordsOf(card)).toContain('O clasă pe Example');
  });
});

describe('zero counts (render check, 11 Dec)', () => {
  it('leaves "0 chapters" off a story card', () => {
    const story: StoryCardDetails = {
      kind: 'story',
      language: 'ro',
      title: 'Stația meteo',
      writer: 'Lia Scrie',
      blurb: null,
      rating: 'all_ages',
      category_slug: 'fiction',
      genre: null,
      completion: 'ongoing',
      chapter_count: 0,
      year: null,
      cover: { kind: 'auto', background: null, style: null },
    };
    expect(wordsOf(cardTreeFor(story, romanian, brand))).not.toMatch(/0 capitole/);
  });

  it('leaves the counts off a writer card with no stories', () => {
    const writer: WriterCardDetails = { kind: 'writer', language: 'en', name: 'Lia', line: null, story_count: 0, chapter_count: 0 };
    expect(wordsOf(cardTreeFor(writer, english, brand))).not.toMatch(/0 (stories|chapters)/);
  });
});
