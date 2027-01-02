/**
 * What the link pictures of the app's own pages show (S1-E18-65; Robert, 2 January 2027; Sasha's page
 * table, section 3): Read, Classics, Together, the prompts, the names, Spaces, Help and Contact.
 *
 * These pages have no words in the staff editor, so their pictures are drawn beforehand, one for each
 * page and language, and go out as files of the website. A title and its line are what the page's own
 * first HTML says, so a picture can't say something else than its page. The books, names and prompts are
 * fixed examples: free classics for every age that are open in every country, names with a plain meaning
 * and prompts of the library (Sasha's section 6).
 *
 * Who calls it: draw-page-pictures.ts and page-pictures.test.ts. What it calls: the heads in server/, the
 * text files in src/locales/ and the prompts and name meanings in content/.
 */
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';

import { appPageHead, type AppPage } from '../../server/app-page-head.ts';
import { linkPreviewPalette as palette } from '../../server/link-preview-palette.ts';
import { helpHomeHead } from '../../server/help-home-head.ts';
import type { PageWithPicture, PagePictures } from '../../server/page-pictures.ts';
import { namesMainWords } from '../../src/lib/characterNames.ts';
import { sentencesOf } from '../../src/lib/sentences.ts';
import {
  interfaceLanguages,
  type InterfaceLanguage,
} from '../../src/schemas/interfaceLanguages.ts';
import { cardWordsByLanguage } from '../../supabase/functions/link-cards/card-words.ts';
import { fillIn } from '../../supabase/functions/link-cards/cards.ts';
import type { PageCard } from '../../supabase/functions/link-cards/page-card.ts';
import { heroLook, type HeroTint } from '../../supabase/functions/link-cards/page-look.ts';
import type { PagePiece } from '../../supabase/functions/link-cards/page-pieces.ts';

/** Raise this number when the drawing itself changes, so every picture gets a new address. */
const DRAWING_NUMBER = 1;

/** Where the pictures lie, and the list the heads read. */
export const PICTURES_FOLDER = 'public/link-previews/pages';
export const PICTURES_LIST = 'server/page-pictures.json';

/** The numbers of the four example prompts in content/prompts/prompts.jsonl. */
const examplePrompts = { main: 12, story: 11, poem: 904, play: 71 } as const;

/** The example names; the one in the middle has its meaning (content/names/). */
const exampleNames = ['Oleksandr', 'Felipe', 'Mariña', 'Paavo', 'Llúcia'];
const exampleMeaning = 'sea';

/** A text in each language. */
type TextByLanguage = Partial<Record<string, string>>;

/** One prompt of the library. */
interface LibraryPrompt {
  number: number;
  names: TextByLanguage;
  words: TextByLanguage;
}

/**
 * Reads a file with one JSON object a line.
 *
 * @param path - the file
 * @returns the objects
 */
function jsonLines<Row>(path: string): Row[] {
  return readFileSync(path, 'utf8')
    .split('\n')
    .filter((line) => line.trim() !== '')
    .map((line) => JSON.parse(line) as Row);
}

/**
 * Reads one text of the interface.
 *
 * @param language - the language
 * @param file - the text file's name
 * @param key - the key, with dots
 * @returns the text, in English when the language doesn't have it yet
 * @throws when no such text exists
 */
function interfaceText(language: string, file: string, key: string): string {
  for (const code of [language, 'en']) {
    const texts: unknown = JSON.parse(readFileSync(`src/locales/${code}/${file}.json`, 'utf8'));
    const found = key
      .split('.')
      .reduce<unknown>(
        (part, name) => (part as Record<string, unknown> | undefined)?.[name],
        texts,
      );
    if (typeof found === 'string') return found;
  }
  throw new Error(`There is no text ${file}:${key}.`);
}

/**
 * The first whole sentence of a text.
 *
 * @param text - the text under a page's heading
 * @param place - which sentence, counted from 0
 * @returns the sentence; empty when it names the site, because a picture never does
 */
function sentenceOf(text: string, place = 0): string {
  const sentence = sentencesOf(text)[place]?.text ?? '';
  return sentence.includes('{{') ? '' : sentence;
}

/**
 * The title and the line of one of the pages that server/app-page-head.ts writes.
 *
 * @param page - the page
 * @param language - the language
 * @param sentence - which sentence under the title, counted from 0
 * @returns the title and the line
 */
function appPageWords(page: AppPage, language: InterfaceLanguage, sentence = 0): PageWords {
  const visible = appPageHead(page, language).visible;
  return {
    title: visible?.heading ?? '',
    line: sentenceOf(visible?.paragraphs[0] ?? '', sentence),
  };
}

/** The words at the top of a page. */
interface PageWords {
  title: string;
  line: string;
}

/**
 * Puts a page's picture together.
 *
 * @param tint - the color of the page's hero
 * @param words - its title and line
 * @param button - the words on its button
 * @param piece - the piece of the page beside them, or null
 * @returns what the picture shows
 */
function cardOf(
  tint: HeroTint,
  words: PageWords,
  button: string,
  piece: PagePiece | null,
): PageCard {
  return {
    look: heroLook(tint),
    title: [words.title],
    titleAccent: '',
    line: words.line,
    button,
    piece,
  };
}

/**
 * One prompt of the library as a piece.
 *
 * @param number - its number in the library
 * @param language - the language
 * @returns the piece
 * @throws when the library doesn't have the prompt in this language
 */
function promptPiece(number: number, language: string): PagePiece {
  const prompt = jsonLines<LibraryPrompt>('content/prompts/prompts.jsonl').find(
    (row) => row.number === number,
  );
  const name = prompt?.names[language];
  const text = prompt?.words[language];
  if (name === undefined || text === undefined)
    throw new Error(`Prompt ${number} has no words in ${language}.`);
  return { kind: 'prompt', name, text };
}

/**
 * The five example names with the meaning of the middle one.
 *
 * @param language - the language
 * @returns the piece
 * @throws when the word isn't in content/names/meaning-words.jsonl
 */
function namesPiece(language: string): PagePiece {
  const word = jsonLines<TextByLanguage>('content/names/meaning-words.jsonl').find(
    (row) => row.en === exampleMeaning,
  );
  const meaning = word?.[language];
  if (meaning === undefined)
    throw new Error(`The word "${exampleMeaning}" is missing in ${language}.`);
  // The page writes a meaning with a capital, as it stands alone.
  const capital = meaning.charAt(0).toLocaleUpperCase(language) + meaning.slice(1);
  return { kind: 'names', names: exampleNames, meaning: capital };
}

/** The three bubbles of Together: the headings of the three boxes on the page. */
function talkPiece(language: string): PagePiece {
  const boxes = ['hello', 'swap', 'reading'];
  return {
    kind: 'talk',
    lines: boxes.map((name) => interfaceText(language, 'forums', `together.${name}.title`)),
  };
}

/** The title of a names page. Its line holds a number that changes, so the picture leaves it out. */
function namesWords(kind: 'first' | 'last', language: InterfaceLanguage): PageWords {
  const { heading } = namesMainWords(language, { kind, languageCount: 20, hasMeanings: true });
  return { title: heading, line: '' };
}

/** A page with the prompts of one kind. */
function promptListCard(
  kind: 'story' | 'poem' | 'play',
  tint: HeroTint,
  language: string,
): PageCard {
  const words = {
    title: interfaceText(language, 'prompts', `band.${kind}`),
    // Two short sentences that only make sense together.
    line: interfaceText(language, 'prompts', 'topic.line'),
  };
  const button = interfaceText(language, 'prompts', `start.${kind}`);
  return cardOf(tint, words, button, promptPiece(examplePrompts[kind], language));
}

/** The example books: free classics for every age, open in every country. */
const exampleBooks = {
  discover: [
    { title: 'Treasure Island', colour: palette.orange },
    { title: 'The Wonderful Wizard of Oz', colour: palette.turquoise },
  ],
  classics: [
    { title: 'The Secret Garden', colour: palette.green },
    { title: 'A Christmas Carol', colour: palette.sky },
  ],
};

/** What each page's picture shows in a language. */
const cardMakers: Record<PageWithPicture, (language: InterfaceLanguage) => PageCard> = {
  // The site's headline, one sentence a line, as the sign-up page says it to search engines.
  general: (language) => {
    const headline = sentencesOf(interfaceText(language, 'pageHeads', 'signUp.description'));
    const [first = '', second = '', third = ''] = headline.map(({ text }) => text);
    return {
      ...cardOf(
        'lilac',
        { title: first, line: '' },
        cardWordsByLanguage[language].card.joinFree,
        null,
      ),
      title: [first, second],
      titleAccent: third,
    };
  },
  discover: (language) =>
    cardOf(
      'sky',
      // Its line says almost the same as the title in some languages, so it stays away (Sasha).
      { ...appPageWords('discover', language), line: '' },
      cardWordsByLanguage[language].card.actions.startReading,
      {
        kind: 'covers',
        covers: exampleBooks.discover,
      },
    ),
  classics: (language) =>
    cardOf(
      'lilac',
      appPageWords('classics', language),
      cardWordsByLanguage[language].card.actions.readFree,
      {
        kind: 'covers',
        covers: exampleBooks.classics,
      },
    ),
  forums: (language) =>
    cardOf(
      'pink',
      appPageWords('forums', language),
      cardWordsByLanguage[language].card.actions.joinTalk,
      talkPiece(language),
    ),
  spaces: (language) =>
    cardOf(
      'lilac',
      appPageWords('spaces', language),
      cardWordsByLanguage[language].card.actions.landing.information ?? '',
      null,
    ),
  // The first sentence of Contact is a question; the one that helps in a chat is the second.
  contact: (language) =>
    cardOf(
      'lilac',
      appPageWords('contact', language, 1),
      interfaceText(language, 'contact', 'form.send'),
      null,
    ),
  prompts: (language) => {
    const words = {
      title: interfaceText(language, 'prompts', 'main.title'),
      // The page's line says "below", and under a link there is nothing below (Sasha).
      line: '',
    };
    return cardOf(
      'yellow',
      words,
      interfaceText(language, 'prompts', 'start.story'),
      promptPiece(examplePrompts.main, language),
    );
  },
  earlierPrompts: (language) =>
    cardOf(
      'yellow',
      appPageWords('earlierPrompts', language),
      interfaceText(language, 'prompts', 'start.story'),
      promptPiece(examplePrompts.main, language),
    ),
  storyPrompts: (language) => promptListCard('story', 'pink', language),
  poemPrompts: (language) => promptListCard('poem', 'green', language),
  playPrompts: (language) => promptListCard('play', 'sky', language),
  firstNames: (language) =>
    cardOf(
      'pink',
      namesWords('first', language),
      interfaceText(language, 'names', 'card.surprise'),
      namesPiece(language),
    ),
  // No last name stands on a picture, because a last name belongs to real families (section 6).
  lastNames: (language) =>
    cardOf(
      'pink',
      namesWords('last', language),
      interfaceText(language, 'names', 'card.surprise'),
      null,
    ),
  help: (language) => {
    const { visible } = helpHomeHead({ country: 'ro', language });
    const words = { title: visible.heading, line: sentenceOf(visible.paragraphs[0] ?? '') };
    return cardOf('lilac', words, cardWordsByLanguage[language].card.actions.readAnswers, null);
  },
};

/**
 * A picture's text for screen readers. "{{site}}" stays in it, because the page's head puts the name in.
 *
 * @param card - what the picture shows
 * @param language - its language
 * @returns "Together on {{site}}.", or "{{site}}: How can we help?" when the title is a whole sentence
 */
function altTextOf(card: PageCard, language: InterfaceLanguage): string {
  const { alt } = cardWordsByLanguage[language];
  const title = [...card.title, card.titleAccent].filter((part) => part !== '').join(' ');
  const isSentence = /[.?!…]$/u.test(title);
  return isSentence ? fillIn(alt.site, { headline: title }) : fillIn(alt.landing, { title });
}

/** A picture to draw: what it shows, its file and its text for screen readers. */
export interface WantedPicture {
  page: PageWithPicture;
  language: InterfaceLanguage;
  card: PageCard;
  file: string;
  alt: string;
}

/**
 * Every picture of the app's own pages, in every language.
 *
 * @returns the pictures; a file's name changes with what the picture shows, so an app that kept the
 *   older picture asks for the new one
 */
export function wantedPictures(): WantedPicture[] {
  const pages = Object.keys(cardMakers) as PageWithPicture[];
  return pages.flatMap((page) =>
    interfaceLanguages.map((language) => {
      const card = cardMakers[page](language);
      const shown = JSON.stringify([DRAWING_NUMBER, card]);
      const mark = createHash('sha256').update(shown).digest('hex').slice(0, 10);
      const alt = altTextOf(card, language);
      return { page, language, card, file: `${page}-${language}-${mark}.png`, alt };
    }),
  );
}

/**
 * The list the heads read.
 *
 * @param pictures - the pictures
 * @returns each page's file and text by language
 */
export function picturesList(pictures: WantedPicture[]): PagePictures {
  const list: Partial<Record<PageWithPicture, Record<string, { file: string; alt: string }>>> = {};
  for (const { page, language, file, alt } of pictures) {
    list[page] = { ...list[page], [language]: { file, alt } };
  }
  // wantedPictures() gives every page in every language, which the types can't see.
  return list as PagePictures;
}
