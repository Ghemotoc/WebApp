/**
 * Unit tests for the website's link preview cards of NEWLOOK-13b part 3 (board P05): the site's
 * own card, a help page, a writing guide, a landing page, the sign-up page and an invite link,
 * their alt texts, and the P05 rule that the sign-up and invite cards carry no offer line. The
 * drawing library only runs in the Edge Function, so these read the plain trees the drawings build.
 */
import { describe, expect, it } from 'vitest';

import englishWords from '../../../src/locales/en/linkCards.json';
import romanianWords from '../../../src/locales/ro/linkCards.json';

import {
  canDrawCard,
  cardColours,
  type CardBrand,
  type CardChild,
  type CardNode,
  type CardWords,
  type GuideCardDetails,
  type HelpCardDetails,
  type HomeWords,
  type LandingCardDetails,
  type SiteCardDetails,
  type StoryCardDetails,
} from './cards';
import { cardAltText, cardTreeFor } from './drawings';
import { landingCardColour } from './website-drawings';

/** A stand-in brand: tests never type the product's real name (CLAUDE.md, names are settings). */
const brand: CardBrand = { name: 'Example', mark: 'data:image/svg+xml;base64,AC==', markOnDark: 'data:image/svg+xml;base64,AD==' };
const english: CardWords = englishWords;
const romanian: CardWords = romanianWords;

/** The home page's words, as the home page holds them. */
const home: HomeWords = {
  headlineFirst: 'Read more. Write more.',
  headlineSecond: 'Talk about it.',
  lede: 'A free home for stories: classics and new writers, a calm editor and kind notes chapter by chapter.',
};

/** An Everyone classic for the site card's covers. */
function classic(title: string): StoryCardDetails {
  return {
    kind: 'classic',
    language: 'en',
    title,
    writer: 'Lewis Carroll',
    blurb: null,
    rating: 'all_ages',
    category_slug: 'fiction',
    genre: null,
    completion: 'completed',
    chapter_count: 12,
    year: 1865,
    cover: { kind: 'drawn', background: 'sky', style: 'label' },
  };
}

/** The site card with two classics. */
function site(overrides: Partial<SiteCardDetails> = {}): SiteCardDetails {
  const covers = [classic('Alice’s Adventures in Wonderland'), classic('A Christmas Carol')];
  return { kind: 'site', language: 'en', home, covers, ...overrides };
}

/** A help page. */
function help(overrides: Partial<HelpCardDetails> = {}): HelpCardDetails {
  return {
    kind: 'help',
    language: 'en',
    title: 'Before you join',
    body: '## Who it is for\n\nWhat the site is, who it is for and how the age rules work in each country.',
    search: null,
    ...overrides,
  };
}

/** A writing guide. */
function guide(overrides: Partial<GuideCardDetails> = {}): GuideCardDetails {
  return {
    kind: 'guide',
    language: 'en',
    title: 'Beating writer’s block',
    summary: 'Small habits that get a stuck chapter moving again.',
    minutes: 6,
    search: null,
    area: 'Getting started',
    ...overrides,
  };
}

/** A contest's landing page with a raspberry theme. */
function landing(overrides: Partial<LandingCardDetails> = {}): LandingCardDetails {
  return {
    kind: 'landing',
    language: 'en',
    page_type: 'contest',
    theme: 'raspberry',
    hero: {
      ro: { title: 'Concursul de povești de iarnă', intro: 'Scrie o poveste de iarnă.' },
      en: { title: 'The Winter Story Contest', intro: 'Write a winter story of up to 3,000 words.' },
    },
    search: null,
    ...overrides,
  };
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
 * Every node of a card, depth first.
 *
 * @param node - the card
 * @returns the nodes
 */
function nodesOf(node: CardChild): CardNode[] {
  if (typeof node === 'string') return [];
  const children = node.props.children;
  let list: CardChild[] = [];
  if (Array.isArray(children)) list = children;
  else if (children !== undefined) list = [children];
  return [node, ...list.flatMap((child) => nodesOf(child))];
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

describe('the site card (board P05 "Home")', () => {
  it('keeps a long button on one line, in smaller words', () => {
    const german = { ...english, card: { ...english.card, joinFree: 'Kostenlos Mitglied werden' } };
    const button = nodesOf(cardTreeFor(site(), german, brand)).find((node) => node.props.children === 'Kostenlos Mitglied werden');
    expect(button?.props.style?.whiteSpace).toBe('nowrap');
    expect(Number(button?.props.style?.fontSize)).toBeLessThan(36);
  });

  it('keeps the title of the cover at the back above the cover in front', () => {
    const long = 'Nils Holgerssons underbara resa';
    const nodes = nodesOf(cardTreeFor(site({ covers: [classic(long), classic('Emma')] }), english, brand));
    const size = Number(nodes.find((node) => node.props.children === long)?.props.style?.fontSize);
    // Three lines from 46 px down end above the front cover, which starts at 140 px.
    expect(46 + 3 * size * 1.25).toBeLessThan(140);
  });

  it('shows the home page headline and Join free, with no wordmark (Version 48)', () => {
    const texts = wordsOf(cardTreeFor(site(), english, brand));
    expect(texts).toContain('Read more. Write more. Talk about it. Join free');
    expect(texts).not.toContain('A free home for stories');
    expect(texts).not.toContain('Example');
  });

  it('draws two classics’ covers beside the words', () => {
    const texts = wordsOf(cardTreeFor(site(), english, brand));
    expect(texts).toContain('Alice’s Adventures in Wonderland');
    expect(texts).toContain('A Christmas Carol');
  });

  it('leaves out a cover the fonts can’t draw and keeps the card', () => {
    const covers = [classic('ألف ليلة وليلة'), classic('A Christmas Carol')];
    const card = cardTreeFor(site({ covers }), english, brand);
    expect(wordsOf(card)).not.toContain('ألف');
    expect(wordsOf(card)).toContain('A Christmas Carol');
    expect(canDrawCard(site({ covers }))).toBe(true);
  });

  it('carries the big cat in the corner as its brand (Version 48)', () => {
    const card = cardTreeFor(site(), english, brand);
    const pictures = nodesOf(card).filter((node) => node.type === 'img');
    expect(pictures.map((picture) => picture.props.src)).toEqual([brand.mark]);
  });

  it('gives the words the whole card when there is no cover', () => {
    expect(wordsOf(cardTreeFor(site({ covers: null }), english, brand))).toContain('Read more. Write more.');
  });

  it('puts the headline on three lines, one sentence a line (Robert, 12 Dec 2026)', () => {
    const lines = textsOf(cardTreeFor(site(), english, brand));
    const first = lines.indexOf('Read more.');
    expect(first).toBeGreaterThanOrEqual(0);
    expect(lines.slice(first, first + 3)).toEqual(['Read more.', 'Write more.', 'Talk about it.']);
  });

  it('reads "Example: read more, write more, talk about it." as alt text (Version 57)', () => {
    expect(cardAltText(site(), english, 'Example')).toBe('Example: read more, write more, talk about it.');
  });

  it('reads one sentence as it is, its first letter small, after the colon', () => {
    const oneSentence = { ...home, headlineFirst: 'Read and write stories', headlineSecond: 'with readers who care.' };
    expect(cardAltText(site({ home: oneSentence }), english, 'Example')).toBe(
      'Example: read and write stories with readers who care.',
    );
  });

  it('reads the Romanian headline as one phrase too', () => {
    const romanianHome = { ...home, headlineFirst: 'Citește mai mult. Scrie mai mult.', headlineSecond: 'Discută cu lumea.' };
    expect(cardAltText(site({ home: romanianHome, language: 'ro' }), romanian, 'Example')).toContain(
      'citește mai mult, scrie mai mult, discută cu lumea.',
    );
  });
});

describe('the help page card (board P05, lilac)', () => {
  it('shows the title and the first words of the page, without Markdown marks', () => {
    const card = cardTreeFor(help(), english, brand);
    const texts = wordsOf(card);
    expect(card.props.style?.background).toBe(cardColours.lilac);
    expect(texts).toContain('Read answers');
    expect(texts).not.toContain('Help');
    expect(texts).toContain('Before you join');
    expect(texts).toContain('Who it is for. What the site is');
    expect(texts).not.toContain('##');
  });

  it('uses staff’s search description when there is one', () => {
    const search = { description: 'How joining works in each country.' };
    expect(wordsOf(cardTreeFor(help({ search }), english, brand))).toContain('How joining works in each country.');
  });

  it('has its title in the alt text, in Romanian too', () => {
    expect(cardAltText(help(), english, 'Example')).toBe('Before you join, a help page on Example.');
    const romanianHelp = help({ language: 'ro', title: 'Înainte să te înscrii' });
    expect(cardAltText(romanianHelp, romanian, 'Example')).toBe('Înainte să te înscrii, o pagină de ajutor pe Example.');
  });
});

describe('the writing guide card (board P05, pink)', () => {
  it('shows the title, the summary, Read guide and the reading time, with no small label (S1-E18-42)', () => {
    const card = cardTreeFor(guide(), english, brand);
    const texts = wordsOf(card);
    expect(card.props.style?.background).toBe(cardColours.pink);
    expect(texts).toContain('6 min read · Small habits');
    expect(texts).not.toContain('Writing guide');
    expect(texts).toContain('Beating writer’s block');
    // Two lines of 36 px beside the circle, clear of the cat: the summary is cut at a word.
    expect(texts).toContain('Small habits that get a stuck chapter');
    expect(texts).toContain('Read guide');
    expect(texts).not.toContain('Getting started');
  });

  it('leaves the reading time out when the guide gives none', () => {
    const texts = wordsOf(cardTreeFor(guide({ minutes: null }), english, brand));
    expect(texts).toContain('Read guide');
    expect(texts).not.toContain('min');
  });

  it('has its title in the alt text', () => {
    expect(cardAltText(guide(), english, 'Example')).toBe('Beating writer’s block, a writing guide on Example.');
  });
});

describe('the landing page card (board P05, the page’s colour)', () => {
  it('shows the whole headline, with its colored end, and no small label on an information page', () => {
    const hero = { en: { title: 'Every story starts', title_accent: 'tangled.', intro: 'A free website.' } };
    const page = landing({ hero, page_type: 'information' });
    const card = wordsOf(cardTreeFor(page, english, brand));
    expect(card).toContain('Every story starts tangled.');
    expect(card).not.toContain('Information');
    expect(cardAltText(page, english, 'Example')).toBe('Every story starts tangled on Example.');
  });

  it('draws a contest on its theme’s colour with white words', () => {
    const card = cardTreeFor(landing(), english, brand);
    expect(card.props.style?.background).toBe('#CA064B');
    expect(card.props.style?.color).toBe(cardColours.white);
    expect(wordsOf(card)).toContain('Enter contest');
    expect(wordsOf(card)).not.toContain('Writing contest');
    expect(wordsOf(card)).toContain('The Winter Story Contest');
  });

  it('falls back to the Romanian hero when the English one has no title', () => {
    const hero = { ro: { title: 'Concursul de iarnă', intro: 'Scrie.' }, en: { title: '', intro: '' } };
    expect(wordsOf(cardTreeFor(landing({ hero }), english, brand))).toContain('Concursul de iarnă');
  });

  it('takes plum for a theme outside the palette', () => {
    expect(landingCardColour('neon')).toBe('#481C5F');
    expect(landingCardColour(undefined)).toBe('#481C5F');
  });

  it('has its title in the alt text', () => {
    expect(cardAltText(landing(), english, 'Example')).toBe('The Winter Story Contest on Example.');
  });

  it('leaves the title’s own full stop out of the alt text', () => {
    const hero = { ro: { title: 'Un loc pentru scris și citit.', intro: '' }, en: { title: 'A home for writing.', intro: '' } };
    expect(cardAltText(landing({ hero }), english, 'Example')).toBe('A home for writing on Example.');
    expect(cardAltText(landing({ hero, language: 'ro' }), romanian, 'Example')).toBe(
      'Un loc pentru scris și citit pe Example.',
    );
  });
});

describe('the sign-up and invite cards (board P05)', () => {
  it('asks people to join, with the site’s headline and the button', () => {
    const card = cardTreeFor({ kind: 'join', language: 'en', home }, english, brand);
    const texts = wordsOf(card);
    expect(card.props.style?.background).toBe('#CA064B');
    expect(texts).toContain('Join free');
    expect(texts).toContain('Read more. Write more. Talk about it.');
  });

  it('puts the sign-up card’s headline on three lines, in Romanian too (Robert, 12 Dec 2026)', () => {
    const lines = textsOf(cardTreeFor({ kind: 'join', language: 'en', home }, english, brand));
    const first = lines.indexOf('Read more.');
    expect(lines.slice(first, first + 3)).toEqual(['Read more.', 'Write more.', 'Talk about it.']);
    const romanianHome = { ...home, headlineFirst: 'Citește mai mult. Scrie mai mult.', headlineSecond: 'Discută cu lumea.' };
    const romanianLines = textsOf(cardTreeFor({ kind: 'join', language: 'ro', home: romanianHome }, romanian, brand));
    const romanianFirst = romanianLines.indexOf('Citește mai mult.');
    expect(romanianLines.slice(romanianFirst, romanianFirst + 3)).toEqual([
      'Citește mai mult.',
      'Scrie mai mult.',
      'Discută cu lumea.',
    ]);
  });

  it('says a member invited you on the invite card, with no offer (Robert, 12 Dec 2026)', () => {
    expect(wordsOf(cardTreeFor({ kind: 'invite', language: 'en' }, english, brand))).toContain(
      'A member invited you to join.',
    );
    expect(wordsOf(cardTreeFor({ kind: 'invite', language: 'ro' }, romanian, brand))).toContain(
      'Un membru te-a invitat să te înscrii.',
    );
  });

  it('carries no offer line: no "No card needed", no free months, no plan, no age', () => {
    const join = wordsOf(cardTreeFor({ kind: 'join', language: 'en', home }, english, brand));
    const invite = wordsOf(cardTreeFor({ kind: 'invite', language: 'en' }, english, brand));
    for (const texts of [join, invite]) {
      expect(texts).not.toMatch(/card needed|free for|months|\b1[36]\b/iu);
      // No plan or early-member offer either (Robert, 12 Dec 2026: "Join by 31 January: Pro free").
      expect(texts).not.toMatch(/\bPro\b|\b31\b|January|plan/iu);
    }
  });

  it('invites in the card’s language on deep plum', () => {
    const card = cardTreeFor({ kind: 'invite', language: 'ro' }, romanian, brand);
    expect(card.props.style?.background).toBe(cardColours.ink);
    expect(wordsOf(card)).toContain('Citește și scrie pe Example.');
    expect(wordsOf(card)).toContain('Acceptă invitația');
  });

  it('has the board’s alt texts', () => {
    expect(cardAltText({ kind: 'join', language: 'en', home }, english, 'Example')).toBe(
      'Join Example free: read more, write more, talk about it.',
    );
    expect(cardAltText({ kind: 'invite', language: 'en' }, english, 'Example')).toBe('An invitation to join Example.');
  });
});
