/**
 * landing-words: a landing page's own text, block by block, for its first HTML (S1-E11-92). A
 * crawler or an AI search tool that never runs JavaScript then reads the whole page: headings,
 * paragraphs, cards, steps, the starting text of a try box and every question with its answer,
 * the closed ones included. Until S1-E11-92 only the hero's title and introduction were there.
 *
 * It reads the fields that hold prose, the same in every block kind, and leaves out what the page
 * doesn't show as text on its own: picture descriptions, the drawings' words (showcase_*) and
 * button labels. Nothing here is hidden text: the app draws the same words when it starts.
 * Who calls it: server/landing-preview.ts. What it calls: parsePictureCards,
 * parseIconCards, parseMoreLinks, parseAtlasPeople,
 * the recipe blocks' and the sample plan's readers, localPath and plainWordsOf, so the lines are read exactly as the page reads them.
 */
import { parseAtlasPeople } from '../src/features/landing-pages/lib/atlasSample.ts';
import {
  parsePointedChapters,
  parseStudents,
} from '../src/features/landing-pages/lib/classLines.ts';
import { parseIconCards } from '../src/features/landing-pages/lib/iconCardLines.ts';
import { parseSampleThreads } from '../src/features/landing-pages/lib/spaceLines.ts';
import {
  parseListLink,
  parseListRows,
  parseTalkLines,
} from '../src/features/landing-pages/lib/talkLines.ts';
import { parseMoreLinks } from '../src/features/landing-pages/lib/moreLinkLines.ts';
import { parsePictureCards } from '../src/features/landing-pages/lib/pictureCardLines.ts';
import { planLines } from '../src/features/landing-pages/lib/planBlocks.ts';
import {
  parsePlanActs,
  parsePlanIdeas,
  parsePlanPeople,
  parsePlanSheet,
  parseSharedPeople,
} from '../src/features/landing-pages/lib/planSample.ts';
import { parseClassicOpenings } from '../src/features/landing-pages/lib/readingSample.ts';
import {
  parseGuideParts,
  parseSampleIngredients,
  parseSampleSteps,
} from '../src/features/landing-pages/lib/recipeSample.ts';
import {
  landingBlocksOf,
  plainWordsOf,
  textOf,
  type LandingLanguage,
} from '../src/lib/searchWords.ts';
import { escapeHtml } from './link-preview.ts';
import { localPath } from './link-parts.ts';

/** One piece of the page's text and the element it goes into. */
export interface LandingTextPart {
  tag: 'h2' | 'h3' | 'p';
  text: string;
  /** The page of ours these words open, without a language, when they are a link (S1-E5-37). */
  address?: string;
}

/** One language's words of a block, as stored: texts by field, and lists of small objects. */
type StoredWords = Record<string, unknown>;

/** The names of the steps of "From notes app to chapter one", in order (S1-E11-93). */
const stepNameFields = ['notes_label', 'editor_label', 'published_label'] as const;

/** The prose fields under a block's heading, in the order the page shows them. */
const proseFields = ['intro', 'body', 'quote', 'passage', 'note'] as const;

/**
 * A part, or none when its text is empty.
 *
 * @param tag - the element
 * @param text - the text, Markdown marks included
 * @returns a list of one or no parts
 */
function part(tag: LandingTextPart['tag'], text: unknown): LandingTextPart[] {
  const words = plainWordsOf(textOf(text));
  return words === '' ? [] : [{ tag, text: words }];
}

/**
 * A stored list of small objects (questions, cards, steps).
 *
 * @param value - whatever the content holds there
 * @returns the objects that can be read
 */
function listOf(value: unknown): StoredWords[] {
  if (!Array.isArray(value)) return [];
  return value.filter((item): item is StoredWords => typeof item === 'object' && item !== null);
}

/**
 * The words of a sample recipe and of a how-to guide's card (S1-E11-99). The cook view shows the
 * same steps again, so its steps are left out.
 *
 * @param words - the block's words
 * @returns the ingredients in one line, the steps, and the guide's name with its parts
 */
function recipeParts(words: StoredWords): LandingTextPart[] {
  const ingredients = parseSampleIngredients(textOf(words.ingredients));
  const steps = ingredients.length === 0 ? [] : parseSampleSteps(textOf(words.recipe_steps)).steps;
  const guideParts = parseGuideParts(textOf(words.parts));
  return [
    ...part('p', ingredients.map((ingredient) => ingredient.item).join(', ')),
    ...steps.flatMap((step) => part('p', step.text)),
    ...(guideParts.length === 0 ? [] : part('h3', words.title)),
    ...guideParts.flatMap((guidePart) => part('p', `${guidePart.name}: ${guidePart.words}`)),
  ];
}

/**
 * A name and what goes with it, in one line.
 *
 * @param name - the first words
 * @param words - what goes with them
 * @returns one paragraph
 */
function namedPart(name: string, words: string): LandingTextPart[] {
  return part('p', `${name}: ${words}`);
}

/**
 * The words of the Story Atlas page's own blocks (S1-E11-97), the parts behind closed tabs
 * included, in the order of the tabs.
 *
 * @param words - the block's words
 * @returns the cast and the open character, the world, the chapters, the notes and who is shared
 */
function planParts(words: StoredWords): LandingTextPart[] {
  const acts = parsePlanActs(textOf(words.act_chapters));
  const people = [
    ...parsePlanPeople(textOf(words.cast_lines)),
    ...parseSharedPeople(textOf(words.shared_cast)),
  ];
  return [
    ...people.flatMap((person) => namedPart(person.name, person.words)),
    ...parsePlanSheet(textOf(words.sheet_lines)).flatMap((line) => part('p', line.words)),
    ...part('p', planLines(textOf(words.world_names)).join(', ')),
    ...part('p', words.entry_text),
    ...planLines(textOf(words.world_rules)).flatMap((rule) => part('p', rule)),
    ...acts.flatMap((act) => [
      ...part('h3', act.name),
      ...part('p', act.chapters.map((chapter) => chapter.title).join(', ')),
    ]),
    ...parsePlanIdeas(textOf(words.idea_lines)).flatMap((idea) => part('p', idea.words)),
  ];
}

/**
 * The words of the Classes page's own blocks (S1-E11-96).
 *
 * @param words - the block's words
 * @returns the assignment, the students, the chapters with points and what the certificate says
 */
function classParts(words: StoredWords): LandingTextPart[] {
  return [
    ...part('p', words.room_meta),
    ...part('h3', words.task_title),
    ...part('p', words.task_due),
    ...part('p', words.task_reminder),
    ...parseStudents(textOf(words.student_lines)).flatMap((student) =>
      namedPart(student.name, student.state),
    ),
    ...parsePointedChapters(textOf(words.point_lines)).flatMap((chapter) =>
      namedPart(chapter.title, chapter.writer),
    ),
    ...part('p', words.person_name),
    ...part('p', words.programme_name),
    ...part('p', words.class_name),
    ...part('p', words.teacher_name),
  ];
}

/**
 * The words of the Book clubs page's space (S1-E11-98).
 *
 * @param words - the block's words
 * @returns the owner, the threads with who started them, and the space's rules
 */
function spaceParts(words: StoredWords): LandingTextPart[] {
  return [
    ...part('p', words.owner_name),
    ...parseSampleThreads(textOf(words.thread_lines)).flatMap((thread) =>
      namedPart(thread.title, `${thread.starter}, ${thread.state}`),
    ),
    ...planLines(textOf(words.space_rules)).flatMap((rule) => part('p', rule)),
  ];
}

/**
 * The words of the Together page's own blocks (S1-E11-95), the comments of every line included.
 *
 * @param words - the block's words
 * @returns each line of the story and its comments, then each list with its rows and link
 */
function togetherParts(words: StoredWords): LandingTextPart[] {
  return [
    ...parseTalkLines(textOf(words.talk_lines)).flatMap((line) => [
      ...part('p', line.words),
      ...line.comments.flatMap((comment) => namedPart(comment.name, comment.words)),
    ]),
    ...(['left', 'right'] as const).flatMap((side) => [
      ...part('h3', words[`${side}_title`]),
      ...part('p', words[`${side}_intro`]),
      ...parseListRows(textOf(words[`${side}_lines`])).flatMap((row) =>
        namedPart(row.title, row.words),
      ),
      ...part('p', parseListLink(textOf(words[`${side}_link`]))?.name),
    ]),
  ];
}

/**
 * The words of the cards with an icon (S1-E20-22), each with its links, so a crawler can follow them.
 *
 * @param words - the block's words
 * @returns each card's title, its words and its links
 */
function iconCardParts(words: StoredWords): LandingTextPart[] {
  return parseIconCards(textOf(words.icon_lines)).flatMap((card) => [
    ...part('h3', card.title),
    ...part('p', card.words),
    ...card.links.flatMap((link) =>
      part('p', link.name).map((name) => ({ ...name, address: link.address })),
    ),
  ]);
}

/**
 * The text of one block in one language.
 *
 * @param words - the block's words
 * @returns its parts, in reading order
 */
function blockParts(words: StoredWords): LandingTextPart[] {
  return [
    // Step 1: the heading and the prose under it.
    ...part('h2', words.heading),
    ...proseFields.flatMap((field) => part('p', words[field])),
    ...stepNameFields.flatMap((field) => part('h3', words[field])),
    // Step 2: cards and steps, then questions with their answers.
    ...listOf(words.entries).flatMap((entry) => [
      ...part('h3', entry.title),
      ...part('p', entry.body),
    ]),
    ...listOf(words.items).flatMap((item) => [
      ...part('h3', item.question),
      ...part('p', item.answer),
    ]),
    // Step 3: the product pages' picture cards, with the words in their small notes.
    ...parsePictureCards(textOf(words.cards)).flatMap((card) => [
      ...part('h3', card.title),
      ...part('p', card.words),
      ...part('p', card.items.join(', ')),
    ]),
    // Step 4: the links to other pages, each with what waits there.
    ...parseMoreLinks(textOf(words.links)).flatMap((link) => [
      ...part('h3', link.name).map((name) => ({ ...name, address: link.address })),
      ...part('p', link.words),
    ]),
    // Step 5: the people of the Story Atlas's sample story, each with who they are.
    ...parseAtlasPeople(textOf(words.people)).flatMap((person) =>
      part('p', `${person.name}, ${person.words}`),
    ),
    // Step 6: the scene a try box starts with, one paragraph a line.
    ...textOf(words.scene)
      .split('\n')
      .flatMap((line) => part('p', line)),
    // Step 7: a sample recipe and a guide's card.
    ...recipeParts(words),
    // Step 8: the sample plan and what a reader sees of it.
    ...planParts(words),
    // Step 9: the passage to try the reader with, and the classics behind every language tab.
    ...planLines(textOf(words.passage_lines)).flatMap((line) => part('p', line)),
    ...parseClassicOpenings(textOf(words.classic_lines)).flatMap((opening) => [
      ...part('p', opening.words),
      ...part('p', opening.book),
    ]),
    // Step 10: a story's lines with every comment, and the two lists.
    ...togetherParts(words),
    // Step 11: the class, its points and the certificate's words.
    ...classParts(words),
    // Step 12: the space to name, with its threads and rules.
    ...spaceParts(words),
    // Step 13: the cards with an icon and their links.
    ...iconCardParts(words),
  ];
}

/**
 * The text of every block after the hero, in one language.
 *
 * @param blocks - the content's blocks, as stored
 * @param language - the page's language
 * @returns the parts, in the page's order
 */
export function landingTextParts(blocks: unknown, language: LandingLanguage): LandingTextPart[] {
  return landingBlocksOf(blocks)
    .filter((block) => block.kind !== 'hero')
    .flatMap((block) => blockParts((block[language] ?? {}) as StoredWords));
}

/**
 * The parts as HTML, every word escaped. A link to another page is an ordinary link, in the page's
 * language as the app writes it, so a crawler can follow it (S1-E5-37).
 *
 * @param parts - the page's text
 * @param language - the page's language
 * @returns the HTML
 */
export function landingPartsHtml(
  parts: readonly LandingTextPart[],
  language: LandingLanguage,
): string {
  return parts
    .map(({ tag, text, address }) => {
      const words = escapeHtml(text);
      if (address === undefined) return `<${tag}>${words}</${tag}>`;
      return `<${tag}><a href="${escapeHtml(localPath(language, address))}">${words}</a></${tag}>`;
    })
    .join('');
}
