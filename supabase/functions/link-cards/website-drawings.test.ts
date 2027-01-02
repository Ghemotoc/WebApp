/**
 * Unit tests for the link pictures of the website's pages from the staff editor (board P05; new look
 * S1-E18-65): the home page, sign-up, a help page, a writing guide, a landing page and an invite link, and
 * their alt texts. The drawing library only runs in the Edge Function, so these read the plain trees that
 * the drawings build.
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
  type GuideCardDetails,
  type HelpCardDetails,
  type HomeWords,
  type JoinCardDetails,
  type LandingBlock,
  type LandingCardDetails,
  type SiteCardDetails,
  type StoryCardDetails,
} from './cards';
import { cardAltText, cardTreeFor } from './drawings';
import { guideLooks, heroColours, otherGuideLook } from './page-look';
import { pageCardOf } from './website-drawings';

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
const romanianHome: HomeWords = {
  ...home,
  headlineFirst: 'Citește mai mult. Scrie mai mult.',
  headlineSecond: 'Discută cu lumea.',
};

/** The home page. */
function site(overrides: Partial<SiteCardDetails> = {}): SiteCardDetails {
  return { kind: 'site', language: 'en', home, ...overrides };
}

/** The sign-up page. */
const join: JoinCardDetails = { kind: 'join', language: 'en', home };

/** An Everyone classic for the wall of covers. */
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

/** A help page. */
function help(overrides: Partial<HelpCardDetails> = {}): HelpCardDetails {
  return {
    kind: 'help',
    language: 'en',
    title: 'Before you join',
    body: '## Who it is for\n\nWhat the site is and how it works. The rules follow.',
    ...overrides,
  };
}

/** A writing guide. */
function guide(overrides: Partial<GuideCardDetails> = {}): GuideCardDetails {
  return {
    kind: 'guide',
    language: 'en',
    title: 'How to start a story',
    subtitle: 'Five ways into the first page. Pick one.',
    summary: 'Small habits that get a stuck chapter moving again.',
    area: 'start',
    headings: ['Start late: the first line', 'Ask a question'],
    ...overrides,
  };
}

/** A landing page with a green hero and the words of its hero in English. */
function landing(hero: Record<string, unknown> = {}, overrides: Partial<LandingCardDetails> = {}): LandingCardDetails {
  const { showcase, tint = 'green', ...words } = hero;
  return {
    kind: 'landing',
    language: 'en',
    page_type: 'information',
    hero: {
      kind: 'hero',
      tint,
      showcase,
      ro: { title: 'Unde să publici' },
      en: { title: 'Where to post', intro: 'Write here. Keep it all.', button_label: 'Start writing', ...words },
    },
    tool: null,
    covers: null,
    ...overrides,
  };
}

/**
 * The piece that a landing page shows for one of its tools.
 *
 * @param kind - the tool's block
 * @param words - its words in English
 * @returns the piece, or null
 */
function pieceOfTool(kind: string, words: Record<string, unknown>) {
  const tool: LandingBlock = { kind, en: words };
  return pageCardOf(landing({ showcase: 'tool' }, { tool }), english, brand.name).piece;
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

describe('the pictures of the home page and of sign-up', () => {
  it.each([site(), join])('show the headline, one sentence a line, and Join free: $kind', (details) => {
    expect(pageCardOf(details, english, brand.name)).toMatchObject({
      title: ['Read more.', 'Write more.'],
      titleAccent: 'Talk about it.',
      line: '',
      button: 'Join free',
      piece: null,
    });
    const card = cardTreeFor(details, english, brand);
    expect(card.props.style?.background).toBe(heroColours.lilac);
    expect(wordsOf(card)).not.toContain('Example');
  });

  it('read the headline as one phrase in their alt texts', () => {
    expect(cardAltText(site(), english, 'Example')).toBe('Example: read more, write more, talk about it.');
    expect(cardAltText(site({ home: romanianHome, language: 'ro' }), romanian, 'Example')).toContain(
      'citește mai mult, scrie mai mult, discută cu lumea.',
    );
    expect(cardAltText(join, english, 'Example')).toBe('Join Example free: read more, write more, talk about it.');
  });

  it('read one sentence as it is, its first letter small, after the colon', () => {
    const oneSentence = { ...home, headlineFirst: 'Read and write stories', headlineSecond: 'with readers who care.' };
    expect(cardAltText(site({ home: oneSentence }), english, 'Example')).toBe(
      'Example: read and write stories with readers who care.',
    );
  });
});

describe('a help page’s picture', () => {
  it('shows the title, the first whole sentence without the heading above it, and Read answers', () => {
    const card = pageCardOf(help(), english, brand.name);
    expect(card).toMatchObject({
      title: ['Before you join'],
      line: 'What the site is and how it works.',
      button: 'Read answers',
      piece: null,
    });
    expect(card.look.background).toBe(heroColours.lilac);
  });

  it('puts the site’s name in, and leaves a line out that holds something else to fill in', () => {
    expect(pageCardOf(help({ body: 'Here is how {{productName}} works.' }), english, 'Example').line).toBe(
      'Here is how Example works.',
    );
    expect(pageCardOf(help({ body: 'Write to {{email}} today.' }), english, 'Example').line).toBe('');
  });

  it('has its title in the alt text, in Romanian too', () => {
    expect(cardAltText(help(), english, 'Example')).toBe('Before you join, a help page on Example.');
    const romanianHelp = help({ language: 'ro', title: 'Înainte să te înscrii' });
    expect(cardAltText(romanianHelp, romanian, 'Example')).toBe('Înainte să te înscrii, o pagină de ajutor pe Example.');
  });
});

describe('a writing guide’s picture', () => {
  it('has the color of its area, and the first two steps without what follows their colon', () => {
    const card = pageCardOf(guide(), english, brand.name);
    expect(card.look).toBe(guideLooks.start);
    expect(card.line).toBe('Five ways into the first page.');
    expect(card.button).toBe('Read guide');
    expect(card.piece).toEqual({ kind: 'guide', headings: ['Start late', 'Ask a question'] });
  });

  it('is ink and yellow for an area without a color yet', () => {
    expect(pageCardOf(guide({ area: 'a-new-area' }), english, brand.name).look).toBe(otherGuideLook);
    expect(pageCardOf(guide({ area: null }), english, brand.name).look).toBe(otherGuideLook);
  });

  it('takes the line from the lists when the guide has no line of its own', () => {
    const line = pageCardOf(guide({ subtitle: null }), english, brand.name).line;
    expect(line).toBe('Small habits that get a stuck chapter moving again.');
  });

  it('has its title in the alt text', () => {
    expect(cardAltText(guide(), english, 'Example')).toBe('How to start a story, a writing guide on Example.');
  });
});

describe('a landing page’s picture', () => {
  it('has the hero’s color, title, first sentence and button', () => {
    const card = pageCardOf(landing({ title_accent: 'online' }), english, brand.name);
    expect(card.look.background).toBe(heroColours.green);
    expect(card).toMatchObject({
      title: ['Where to post'],
      titleAccent: 'online',
      line: 'Write here.',
      button: 'Start writing',
      piece: null,
    });
  });

  it('is pink for a campaign without a color, and lilac for any other page', () => {
    const plain = landing({ tint: '' });
    expect(pageCardOf(plain, english, brand.name).look.background).toBe(heroColours.lilac);
    const campaign: LandingCardDetails = { ...plain, page_type: 'campaign' };
    expect(pageCardOf(campaign, english, brand.name).look.background).toBe(heroColours.pink);
  });

  it('takes the button of its kind of page when the hero has none', () => {
    const contest = landing({ button_label: '' }, { page_type: 'contest' });
    expect(pageCardOf(contest, english, brand.name).button).toBe('Enter contest');
  });

  it('takes that button too when the page’s own one would touch the cat', () => {
    const long = landing({ button_label: 'Se renseigner sur les espaces de classe', showcase: 'editor', showcase_text: 'It rained.' });
    expect(pageCardOf(long, english, brand.name).button).toBe(english.card.actions.landing.information);
  });

  it('falls back to the Romanian hero when the English one has no title', () => {
    expect(pageCardOf(landing({ title: '' }), english, brand.name).title).toEqual(['Unde să publici']);
  });

  it('names the page in its alt text, without the title’s own full stop', () => {
    const page = landing({ title: 'A home', title_accent: 'for writing.' });
    expect(cardAltText(page, english, 'Example')).toBe('A home for writing on Example.');
  });

  it('leaves the offers of the plans page out: only the first part of its title stands there', () => {
    const words = { title: 'Free, Pro and Premium plans.', title_accent: 'Pro is coming soon.', intro: 'Premium is open to everyone.' };
    const card = pageCardOf(landing(words, { page: 'plans' }), english, brand.name);
    expect(card).toMatchObject({ title: ['Free, Pro and Premium plans'], titleAccent: '', line: '' });
  });

  it('draws straight quotation marks curly', () => {
    const card = pageCardOf(landing({ title: "A writer's \"no\"" }), english, brand.name);
    expect(card.title).toEqual(['A writer’s “no”']);
  });

  it('shows two books for a wall of covers, and none when the books can’t be drawn', () => {
    const wall = (covers: StoryCardDetails[]) =>
      pageCardOf(landing({ showcase: 'cover_wall' }, { covers }), english, brand.name).piece;
    expect(wall([classic('Emma'), classic('Persuasion'), classic('Alice')])).toMatchObject({
      kind: 'covers',
      covers: [{ title: 'Emma' }, { title: 'Persuasion' }],
    });
    expect(wall([classic('ألف ليلة وليلة')])).toBeNull();
    expect(wall([])).toBeNull();
  });

  it('shows who can read, or the editor, as the hero does', () => {
    const readers = landing({
      showcase: 'who_can_read',
      showcase_title: 'Who can read this?',
      showcase_lines: 'Only me\nFriends\nEveryone',
    });
    expect(pageCardOf(readers, english, brand.name).piece).toEqual({
      kind: 'readers',
      title: 'Who can read this?',
      choices: ['Only me', 'Friends', 'Everyone'],
    });
    const editor = landing({ showcase: 'editor', showcase_title: 'Chapter 1', showcase_text: 'It rained. We ran.' });
    expect(pageCardOf(editor, english, brand.name).piece).toEqual({
      kind: 'page',
      title: 'Chapter 1',
      text: 'It rained.',
      mark: null,
    });
  });

  it('shows a piece of the tool at its top', () => {
    expect(pieceOfTool('try_reader', { heading: 'Emma', passage_lines: 'A clever girl.\nMore.' })).toEqual({
      kind: 'page',
      title: 'Emma',
      text: 'A clever girl.',
      mark: 'bookmark',
    });
    expect(pieceOfTool('try_play', { scene: 'ANA: Who is there?\n(A door opens.)' })).toEqual({
      kind: 'play',
      lines: [
        { speaker: 'ANA', text: 'Who is there?' },
        { speaker: '', text: '(A door opens.)' },
      ],
    });
    expect(pieceOfTool('try_recipe', { heading: 'Bean soup', ingredients: '300 | g | beans\n1 | | onion' })).toEqual({
      kind: 'recipe',
      name: 'Bean soup',
      rows: [
        { amount: '300 g', what: 'beans' },
        { amount: '1', what: 'onion' },
      ],
    });
    const room = { task_title: 'A ghost story', task_due: 'Friday', student_lines: 'Ana | Draft, 640 words' };
    expect(pieceOfTool('class_room', room)).toEqual({
      kind: 'class',
      task: 'A ghost story',
      due: 'Friday',
      students: [{ name: 'Ana', state: 'Draft' }],
    });
    expect(pieceOfTool('try_space', { heading: 'Sea readers', body: 'We read at sea.' })).toMatchObject({ kind: 'club' });
    expect(pieceOfTool('try_editor', {})).toMatchObject({ kind: 'page', title: 'Chapter title', mark: 'cursor' });
  });

  it('follows the ties from the main character to three people, and shows none without them', () => {
    const people = 'Ion Pop | 40 | minor\nMara Rus | 17 | protagonist\nTeo Stan | 17 | minor';
    const ties = 'Mara Rus | friend_of | Teo Stan\nTeo Stan | child_of | Ion Pop';
    expect(pieceOfTool('try_atlas', { people, ties })).toEqual({
      kind: 'people',
      names: ['Mara Rus', 'Teo Stan', 'Ion Pop'],
    });
    expect(pieceOfTool('try_atlas', { people, ties: '' })).toBeNull();
  });

  it('never shows a member’s note: the notes tool gives the boxes of Together', () => {
    expect(pieceOfTool('try_comments', { note: 'A note by somebody' })).toEqual({
      kind: 'talk',
      lines: ['Say hello', 'Swap a first chapter', 'What are you reading?'],
    });
  });

  it('leaves the line out when it says how to use a tool, because nobody can press a picture', () => {
    const page = landing({ showcase: 'tool', intro: 'Press a line.' }, { tool: { kind: 'try_reader', en: { heading: 'Emma' } } });
    expect(pageCardOf(page, english, brand.name).line).toBe('');
    const atlas: LandingCardDetails = { ...page, tool: { kind: 'try_atlas' } };
    expect(pageCardOf(atlas, english, brand.name).line).toBe('Press a line.');
  });

  it('shows no piece for a new kind of tool, and keeps the title', () => {
    expect(pieceOfTool('try_something_new', { heading: 'New' })).toBeNull();
  });
});

describe('letters that the fonts don’t have', () => {
  it('leave the line out, and stop the picture only when they stand in the title', () => {
    const line = help({ body: 'Write 故事 here.' });
    expect(canDrawCard(line)).toBe(true);
    expect(pageCardOf(line, english, brand.name).line).toBe('');
    expect(canDrawCard(help({ title: '帮助' }))).toBe(false);
    expect(canDrawCard(landing({ title: '帮助' }))).toBe(false);
  });
});

describe('the invite link’s picture', () => {
  it('says a member invited you, with no offer (Robert, 12 Dec 2026)', () => {
    expect(wordsOf(cardTreeFor({ kind: 'invite', language: 'en' }, english, brand))).toContain(
      'A member invited you to join.',
    );
    expect(wordsOf(cardTreeFor({ kind: 'invite', language: 'ro' }, romanian, brand))).toContain(
      'Un membru te-a invitat să te înscrii.',
    );
  });

  it('carries no offer line: no "No card needed", no free months, no plan, no age', () => {
    const signUp = wordsOf(cardTreeFor(join, english, brand));
    const invite = wordsOf(cardTreeFor({ kind: 'invite', language: 'en' }, english, brand));
    for (const texts of [signUp, invite]) {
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

  it('has the board’s alt text', () => {
    expect(cardAltText({ kind: 'invite', language: 'en' }, english, 'Example')).toBe('An invitation to join Example.');
  });
});
