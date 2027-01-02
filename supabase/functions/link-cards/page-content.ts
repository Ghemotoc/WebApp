/**
 * What the link picture of a page from the staff editor shows (S1-E18-65; Sasha's page table, 2 January
 * 2027): the home page, sign-up, a help page, a writing guide and a landing page. Every word is the page's
 * own, and the piece beside it comes from the tool or the box at the top of the same page.
 *
 * CMS values may hold anything, so every field goes through textOf(). A page that is new gets its hero's
 * color, its title and its button without a change here; only a new kind of piece needs one.
 *
 * Who calls it: website-drawings.ts.
 * What it calls: the word helpers in src/lib/, the looks in page-look.ts and a cover's color in cards.ts.
 */
import { sentencesOf } from '../../../src/lib/sentences.ts';
import { plainWordsOf, textOf } from '../../../src/lib/searchWords.ts';

import { withoutEndStop } from './card-parts.ts';
import {
  coverColourFor,
  type CardLanguage,
  type CardWords,
  type GuideCardDetails,
  type HelpCardDetails,
  type HomeWords,
  type LandingBlock,
  type LandingCardDetails,
  type StoryCardDetails,
} from './cards.ts';
import type { PageCard } from './page-card.ts';
import { buttonHasRoom, narrowColumn, wideColumn } from './page-fit.ts';
import { guideLook, heroLook } from './page-look.ts';
import type { PagePiece } from './page-pieces.ts';

/** How staff write the site's name in a text. */
const SITE_NAME_TOKEN = '{{productName}}';

/** One block's texts in one language. */
type BlockWords = Record<string, unknown>;

/**
 * A text with the site's name filled in.
 *
 * @param value - the text as stored
 * @param siteName - the site's name
 * @returns the text; empty when another "{{...}}" is left that a picture can't fill in
 */
function namedText(value: unknown, siteName: string): string {
  // The space that holds a French "?" at its word is a plain one for plainWordsOf(), so it goes in again.
  const text = plainWordsOf(textOf(value))
    .replace(/ (?=[?!:;»])/gu, '\u00A0')
    .replaceAll(SITE_NAME_TOKEN, siteName);
  return text.includes('{{') ? '' : text;
}

/**
 * The first whole sentence of a text. It is never cut; the drawing leaves it out when it is too long.
 *
 * @param text - the text under a page's title
 * @returns the sentence, or an empty text
 */
function firstSentence(text: string): string {
  return text === '' ? '' : (sentencesOf(text)[0]?.text ?? '');
}

/**
 * The lines of a field that holds one thing a line.
 *
 * @param value - the field
 * @returns its lines without the empty ones
 */
function linesOf(value: unknown): string[] {
  return textOf(value)
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line !== '');
}

/**
 * The parts of a line that staff write with bars between them ("300 | g | dried white beans").
 *
 * @param line - the line
 * @returns its parts
 */
function partsOf(line: string): string[] {
  return line.split('|').map((part) => part.trim());
}

/**
 * A block's texts in the page's language, else in English, else in Romanian, as the page itself does.
 *
 * @param block - the block
 * @param language - the picture's language
 * @param needed - the field that has to be there
 * @returns the texts; nothing in them when no language has the field
 */
function wordsOfBlock(block: LandingBlock | null | undefined, language: CardLanguage, needed: string): BlockWords {
  const found = [block?.[language], block?.en, block?.ro].find((words) => textOf(words?.[needed]) !== '');
  return found ?? {};
}

/**
 * The home page's picture, and the sign-up page's, which carries the same headline: one sentence a line,
 * the last part in raspberry italics, as on the page.
 *
 * @param home - the home page's words
 * @param cardWords - the words of the picture's language
 * @returns what the picture shows
 */
export function homePageCard(home: HomeWords, cardWords: CardWords): PageCard {
  const first = textOf(home.headlineFirst);
  return {
    look: heroLook('lilac'),
    title: first === '' ? [] : sentencesOf(first).map(({ text }) => text),
    titleAccent: textOf(home.headlineSecond),
    line: '',
    button: cardWords.card.joinFree,
    piece: null,
  };
}

/**
 * A help page's picture: its title and its first sentence.
 *
 * @param details - the help page
 * @param cardWords - the words of the picture's language
 * @param siteName - the site's name
 * @returns what the picture shows
 */
export function helpPageCard(details: HelpCardDetails, cardWords: CardWords, siteName: string): PageCard {
  // A heading above the first paragraph is not a sentence of the page.
  const body = details.body.replace(/^\s{0,3}#{1,6}\s.*$/gmu, '');
  return {
    look: heroLook('lilac'),
    title: [namedText(details.title, siteName)],
    titleAccent: '',
    line: firstSentence(namedText(body, siteName)),
    button: cardWords.card.actions.readAnswers,
    piece: null,
  };
}

/**
 * A writing guide's picture: the color of its area, and the first two steps of "In this guide".
 *
 * @param details - the guide
 * @param cardWords - the words of the picture's language
 * @param siteName - the site's name
 * @returns what the picture shows
 */
export function guidePageCard(details: GuideCardDetails, cardWords: CardWords, siteName: string): PageCard {
  const subtitle = namedText(details.subtitle, siteName);
  // A step named "Start late: the first line" shows the part before the colon.
  const headings = (Array.isArray(details.headings) ? details.headings : [])
    .map((heading) => namedText(heading, siteName).split(':')[0]?.trim() ?? '')
    .filter((heading) => heading !== '');
  return {
    look: guideLook(textOf(details.area)),
    title: [namedText(details.title, siteName)],
    titleAccent: '',
    line: firstSentence(subtitle === '' ? namedText(details.summary, siteName) : subtitle),
    button: cardWords.card.actions.readGuide,
    piece: headings.length === 0 ? null : { kind: 'guide', headings: headings.slice(0, 2) },
  };
}

/** The page of a story on Read, with the bookmark of its tool. */
function readerPiece(words: BlockWords): PagePiece | null {
  const title = textOf(words.heading);
  const text = linesOf(words.passage_lines)[0] ?? '';
  return title === '' || text === '' ? null : { kind: 'page', title, text, mark: 'bookmark' };
}

/** The first lines of the play; a line in brackets is a direction and has no speaker. */
function playPiece(words: BlockWords): PagePiece | null {
  const lines = linesOf(words.scene).map((line) => {
    const spoken = /^([^(:]{1,40}):\s*(.+)$/u.exec(line);
    return { speaker: spoken?.[1] ?? '', text: spoken?.[2] ?? line };
  });
  return lines.length === 0 ? null : { kind: 'play', lines };
}

/** The recipe's name and what it needs: "300 | g | dried white beans" is "300 g" and the beans. */
function recipePiece(words: BlockWords): PagePiece | null {
  const name = textOf(words.heading);
  const rows = linesOf(words.ingredients).map((line) => {
    const [count = '', unit = '', what = ''] = partsOf(line);
    return { amount: `${count} ${unit}`.trim(), what };
  });
  return name === '' || rows.length === 0 ? null : { kind: 'recipe', name, rows };
}

/** The class's task, its last day and the page's invented students. */
function classPiece(words: BlockWords): PagePiece | null {
  const task = textOf(words.task_title);
  const students = linesOf(words.student_lines).map((line) => {
    const [name = '', state = ''] = partsOf(line);
    // "Draft, 640 words" says enough with its first part.
    return { name, state: state.split(',')[0]?.trim() ?? '' };
  });
  return task === '' ? null : { kind: 'class', task, due: textOf(words.task_due), students };
}

/**
 * Three people of the Story Atlas who are tied to each other, from the main character on: a tie is
 * followed when the person stands at its start ("Mara Rus | friend_of | Teo Stan").
 */
function peoplePiece(words: BlockWords): PagePiece | null {
  const people = linesOf(words.people).map(partsOf);
  const ties = linesOf(words.ties).map(partsOf);
  const main = people.find((person) => person[2] === 'protagonist') ?? people[0];
  const names = [main?.[0] ?? ''];
  while (names.length < 3) {
    const last = names.at(-1);
    const next = ties.find(([from, , to]) => from === last && to !== undefined && !names.includes(to))?.[2];
    if (next === undefined) return null;
    names.push(next);
  }
  return { kind: 'people', names };
}

/** The reading club's name and what it does. */
function clubPiece(words: BlockWords): PagePiece | null {
  const name = textOf(words.heading);
  return name === '' ? null : { kind: 'club', name, text: textOf(words.body) };
}

/** The tools at the top of a landing page: the field each needs and the piece it gives. */
const toolPieces: Readonly<
  Record<string, { needs: string; make: (words: BlockWords, cardWords: CardWords) => PagePiece | null }>
> = {
  try_reader: { needs: 'heading', make: readerPiece },
  try_play: { needs: 'scene', make: playPiece },
  try_recipe: { needs: 'heading', make: recipePiece },
  class_room: { needs: 'task_title', make: classPiece },
  try_atlas: { needs: 'people', make: peoplePiece },
  try_space: { needs: 'heading', make: clubPiece },
  // The editor's tool is empty, so the piece shows the words that wait in every empty chapter.
  try_editor: {
    needs: '',
    make: (_words, { card }) => ({
      kind: 'page',
      title: card.piece.chapterTitle,
      text: card.piece.startWriting,
      mark: 'cursor',
    }),
  },
  // Members' notes stand in this tool, so the piece shows the three boxes of Together instead.
  try_comments: {
    needs: '',
    make: (_words, { card }) => ({
      kind: 'talk',
      lines: [card.piece.sayHello, card.piece.swapChapter, card.piece.nowReading],
    }),
  },
};

/**
 * Two books as a piece. Only books that a visitor may see come from the database.
 *
 * @param covers - the books
 * @returns the piece, or null for none
 */
function coversPiece(covers: StoryCardDetails[] | null | undefined): PagePiece | null {
  const shown = (covers ?? []).slice(0, 2).map((book) => ({ title: book.title, colour: coverColourFor(book) }));
  return shown.length === 0 ? null : { kind: 'covers', covers: shown };
}

/**
 * The piece of a landing page: what stands in its hero.
 *
 * @param details - the landing page
 * @param hero - the hero's words in the picture's language
 * @param cardWords - the words of the picture's language
 * @returns the piece, or null when the page has nothing to show; the title is big then
 */
function landingPiece(details: LandingCardDetails, hero: BlockWords, cardWords: CardWords): PagePiece | null {
  switch (details.hero.showcase) {
    case 'cover_wall':
      return coversPiece(details.covers);
    case 'who_can_read': {
      const choices = linesOf(hero.showcase_lines);
      return choices.length === 0 ? null : { kind: 'readers', title: textOf(hero.showcase_title), choices };
    }
    case 'editor': {
      const text = firstSentence(textOf(hero.showcase_text));
      return text === '' ? null : { kind: 'page', title: textOf(hero.showcase_title), text, mark: null };
    }
    case 'tool': {
      const tool = toolPieces[textOf(details.tool?.kind)];
      if (tool === undefined) return null;
      const words = tool.needs === '' ? {} : wordsOfBlock(details.tool, details.language, tool.needs);
      return tool.make(words, cardWords);
    }
    default:
      return null;
  }
}

/** The tools whose page says under its title how to use them ("Press a line"). Nobody can press a picture. */
const toolsWithSteps: ReadonlySet<string> = new Set(['try_reader', 'try_play', 'try_recipe', 'try_comments']);

/**
 * The line under a landing page's title.
 *
 * @param details - the landing page
 * @param intro - the text under its title
 * @returns its first sentence; empty when that sentence belongs to a tool that only works on the page
 */
function landingLine(details: LandingCardDetails, intro: string): string {
  const isAboutTool = details.hero.showcase === 'tool' && toolsWithSteps.has(textOf(details.tool?.kind));
  return isAboutTool ? '' : firstSentence(intro);
}

/**
 * The pages whose hero says what plans offer today. Offers change and no picture carries one (Robert,
 * 12 December 2026), so these show the first part of their title alone (Sasha, 2 January 2027).
 */
const pagesWithOffers: ReadonlySet<string> = new Set(['plans']);

/**
 * The words at the top of a landing page's picture.
 *
 * @param details - the landing page
 * @param hero - the hero's words in the picture's language
 * @param siteName - the site's name
 * @returns the title, its colored end and the line under it
 */
function landingTop(
  details: LandingCardDetails,
  hero: BlockWords,
  siteName: string,
): Pick<PageCard, 'title' | 'titleAccent' | 'line'> {
  const title = namedText(hero.title, siteName);
  if (pagesWithOffers.has(textOf(details.page))) {
    return { title: [withoutEndStop(title)], titleAccent: '', line: '' };
  }
  return {
    title: [title],
    titleAccent: namedText(hero.title_accent, siteName),
    line: landingLine(details, namedText(hero.intro, siteName)),
  };
}

/**
 * A landing page's picture: its hero's color, title, first sentence and button, and the piece.
 *
 * @param details - the landing page
 * @param cardWords - the words of the picture's language
 * @param siteName - the site's name
 * @returns what the picture shows
 */
export function landingPageCard(details: LandingCardDetails, cardWords: CardWords, siteName: string): PageCard {
  const hero = wordsOfBlock(details.hero, details.language, 'title');
  const { landing } = cardWords.card.actions;
  const piece = landingPiece(details, hero, cardWords);
  // The page's own button, unless it is so long that it would touch the cat.
  const ownButton = namedText(hero.button_label, siteName);
  const isOwnButton = ownButton !== '' && buttonHasRoom(ownButton, piece === null ? wideColumn : narrowColumn);
  // A campaign without a color of its own is pink, the other pages lilac (Sasha's table).
  const plainTint = details.page_type === 'campaign' ? 'pink' : 'lilac';
  const tint = textOf(details.hero.tint);
  return {
    look: heroLook(tint === '' ? plainTint : tint),
    ...landingTop(details, hero, siteName),
    button: isOwnButton ? ownButton : (landing[details.page_type] ?? landing.information ?? ''),
    piece,
  };
}
