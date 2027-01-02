/**
 * The addresses, the topics and the search words of the pages with writing prompts (S1-E11-129):
 * /prompts, a page for each kind of writing and each topic, and the page of one prompt.
 *
 * Why it is here and not in the feature: the server writes the same title, description and links
 * into the first HTML (server/prompts-head.ts) as the screens show once the app starts, so a search
 * result and the browser tab agree.
 * Where the words live: src/locales/<language>/prompts.json. The server and the screen hand in their
 * own way to read it, because only the browser has i18next.
 * Who calls it: src/features/prompts, server/prompts-head.ts and server/start-data.ts. What it
 * calls: shortenForDescription, which is free of React.
 */
import { shortenForDescription } from './story-statement';

/** What people write from a prompt, as the database names it. */
export type WritingKind = 'story' | 'poem' | 'play';

/** The kinds in the page's order. */
export const writingKinds: readonly WritingKind[] = ['story', 'poem', 'play'];

/** The part of the address for each kind. */
const kindAddresses: Readonly<Record<WritingKind, string>> = {
  story: 'stories',
  poem: 'poems',
  play: 'plays',
};

/**
 * The topics of each kind in the page's order: what people search for most stands first (SEO,
 * 31 Dec 2026). scripts/prompts/check-prompts.test.ts compares them with the prompts themselves.
 */
export const topicsOfKind = {
  story: [
    'fantasy',
    'romance',
    'dialogue',
    'comedy',
    'mystery',
    'horror',
    'sci-fi',
    'characters',
    'first-lines',
    'your-novel',
    'adventure',
    'fairy-tales',
    'family',
    'friends',
    'school',
    'history',
    'animals',
    'twists',
    'everyday-life',
  ],
  poem: [
    'love',
    'sad',
    'nature',
    'friendship',
    'family',
    'short-poems',
    'feelings',
    'missing-you',
    'for-somebody',
    'animals',
    'childhood',
    'home',
    'food',
    'city',
    'night',
    'time',
    'small-things',
    'people',
    'work',
    'the-world',
  ],
  play: [
    'two-people',
    'monologue',
    'short-plays',
    'comedy',
    'love',
    'mystery',
    'family',
    'friends',
    'school',
    'work',
    'strangers',
    'one-room',
    'fantasy',
    'history',
    'film-scenes',
    'for-the-ear',
  ],
} as const satisfies Record<WritingKind, readonly string[]>;

/**
 * The topics that need a genre so the story starts in the layout that fits (S1-E11-138): film
 * scenes as a film script, "for the ear" as an audio drama. The database picks the layout from
 * the genre (chapters_start_layout, S1-E3-25 and S1-E3-26).
 */
const genresOfTopics: ReadonlyMap<string, string> = new Map([
  ['film-scenes', 'screenplays'],
  ['for-the-ear', 'audio_drama'],
]);

/**
 * The genre a story from a prompt of this topic starts with.
 *
 * @param topic - the prompt's topic
 * @returns the genre's slug, or null when the topic needs none
 */
export function genreOfPromptTopic(topic: string): string | null {
  return genresOfTopics.get(topic) ?? null;
}

/**
 * Keeps a genre from an address only when a prompt could have put it there.
 *
 * @param value - what ?genre= holds, or null
 * @returns the genres the new story starts with
 */
export function genresFromPromptAddress(value: string | null): string[] {
  const isFromAPrompt = value !== null && [...genresOfTopics.values()].includes(value);
  return isFromAPrompt ? [value] : [];
}

/** One page of the prompts. */
export type PromptsAddress =
  /** "/prompts" */
  | { page: 'main' }
  /** "/prompts/earlier": the prompts of the past weeks and the campaigns. */
  | { page: 'earlier' }
  /** "/prompts/poems" (topic null) or "/prompts/poems/nature". */
  | { page: 'list'; kind: WritingKind; topic: string | null }
  /** "/prompts/the-quiet-dragon-2": the number finds the prompt, the name is for people. */
  | { page: 'prompt'; number: number; address: string };

/** The page with every prompt. */
export const promptsPath = '/prompts';

/** The page with the prompts of the past weeks and their stories. */
export const earlierPromptsPath = '/prompts/earlier';

/**
 * The address of a kind or a topic, without a language in front.
 *
 * @param kind - what people write
 * @param topic - the topic, or null for the kind's own page
 * @returns "/prompts/poems/nature"
 */
export function promptListPath(kind: WritingKind, topic: string | null = null): string {
  const kindPath = `${promptsPath}/${kindAddresses[kind]}`;
  return topic === null ? kindPath : `${kindPath}/${topic}`;
}

/**
 * The address of one prompt, without a language in front.
 *
 * @param address - its name and number as the database writes them ("the-quiet-dragon-2")
 * @returns "/prompts/the-quiet-dragon-2"
 */
export function onePromptPath(address: string): string {
  return `${promptsPath}/${address}`;
}

/**
 * Says whether a kind has a topic.
 *
 * @param kind - what people write
 * @param topic - the last part of an address
 * @returns true for a topic in the list above
 */
function isTopicOf(kind: WritingKind, topic: string): boolean {
  return (topicsOfKind[kind] as readonly string[]).includes(topic);
}

/** One prompt's address: a name of a to z, digits and hyphens (or none), then its number. */
const onePromptPattern = /^(?:[a-z0-9-]{0,80}-)?([1-9]\d{0,5})$/;

/**
 * Reads the part after "/prompts/" when it has no second part.
 *
 * @param part - "earlier", "poems" or "the-quiet-dragon-2"
 * @returns the page, or null when no page has such an address
 */
function pageOfOnePart(part: string): PromptsAddress | null {
  if (part === 'earlier') return { page: 'earlier' };
  const kind = writingKinds.find((known) => kindAddresses[known] === part);
  if (kind !== undefined) return { page: 'list', kind, topic: null };
  const number = onePromptPattern.exec(part)?.[1];
  return number === undefined ? null : { page: 'prompt', number: Number(number), address: part };
}

/**
 * Reads an address.
 *
 * @param path - the page's own path, without a language in front
 * @returns which page it is, or null for an address no page can have
 */
export function parsePromptsPath(path: string): PromptsAddress | null {
  const [, area, first, second, ...others] = path.replace(/\/+$/, '').split('/');
  if (area !== 'prompts' || others.length > 0) return null;
  if (first === undefined) return { page: 'main' };
  const page = pageOfOnePart(first);
  if (second === undefined) return page;
  // Only a kind has pages under it, one for each of its topics.
  if (page?.page !== 'list' || !isTopicOf(page.kind, second)) return null;
  return { ...page, topic: second };
}

/** One question to the database, as the server and the screen both ask it. */
export interface PromptsRead {
  /** The function's address in the database's API. */
  target: string;
  body: Record<string, string | number | null>;
}

/**
 * The question a page's first screen asks. The server asks the same one, so its answer, with the
 * random prompt in it, serves the first HTML and the screen.
 *
 * @param address - which page
 * @param language - the page's language
 * @returns the database function and its input
 */
export function promptsReadOf(address: PromptsAddress, language: string): PromptsRead {
  const inLanguage = { wanted_language: language };
  switch (address.page) {
    case 'main':
      return { target: 'rpc/prompt_library_page', body: inLanguage };
    case 'earlier':
      return { target: 'rpc/prompts_page', body: inLanguage };
    case 'list':
      return {
        target: 'rpc/prompt_library_list',
        body: { ...inLanguage, wanted_kind: address.kind, wanted_topic: address.topic },
      };
    case 'prompt':
      return {
        target: 'rpc/library_prompt_page',
        body: { ...inLanguage, prompt_number: address.number },
      };
  }
}

/** How many prompts each topic of each kind has, as the database counts them. */
export type TopicCounts = Partial<Record<WritingKind, Partial<Record<string, number>>>>;

/**
 * The topics of a kind that have a prompt in the page's language, in the page's order.
 *
 * @param counts - the database's count
 * @param kind - what people write
 * @returns the topics, as their addresses write them
 */
export function topicsWithPrompts(counts: TopicCounts, kind: WritingKind): string[] {
  return topicsOfKind[kind].filter((topic) => (counts[kind]?.[topic] ?? 0) > 0);
}

/** Reads a text of prompts.json by its place ("google.main") and fills its gaps. */
export type PromptsSay = (key: string, values?: Record<string, string | number>) => string;

/** A page's search words and its heading. */
export interface PromptsHeadWords {
  title: string;
  description: string;
  heading: string;
}

/**
 * The words of /prompts.
 *
 * @param say - reads a text in the page's language
 * @returns the title, the description and the heading
 */
export function promptsMainWords(say: PromptsSay): PromptsHeadWords {
  const heading = say('main.title');
  return {
    title: say('google.main'),
    description: `${heading}. ${say('main.intro')}`,
    heading,
  };
}

/** The heading over the prompts of one kind. */
export function kindHeading(say: PromptsSay, kind: WritingKind): string {
  return say(`band.${kind}`);
}

/**
 * The words of a kind's page or a topic's.
 *
 * @param say - reads a text in the page's language
 * @param place - the kind, the topic (null for the kind's own page) and how many prompts it has
 * @returns the title, the description and the heading
 */
export function promptListWords(
  say: PromptsSay,
  place: { kind: WritingKind; topic: string | null; total: number },
): PromptsHeadWords {
  const { kind, topic, total } = place;
  // Step 1: a kind has one title and one description of its own.
  if (topic === null) {
    return {
      title: say(`google.${kind}.title`),
      description: say(`google.${kind}.description`),
      heading: kindHeading(say, kind),
    };
  }
  // Step 2: a topic's say its heading and how many prompts there are.
  const heading = say(`topics.${kind}.${topic}.heading`);
  const values = { heading, count: total };
  return {
    title: say('google.topic.title', values),
    description: say(`google.topic.${kind}`, values),
    heading,
  };
}

/** The longest description a search result shows whole (SEO, 1 Jan 2027). */
const descriptionLength = 155;

/**
 * The words of one prompt's page.
 *
 * @param say - reads a text in the page's language
 * @param prompt - its name and its words
 * @returns the title, the description (the prompt's words, cut after a whole word) and the heading
 */
export function onePromptWords(
  say: PromptsSay,
  prompt: { name: string; words: string },
): PromptsHeadWords {
  return {
    title: say('one.googleTitle', { title: prompt.name }),
    description: shortenForDescription(prompt.words, descriptionLength),
    heading: prompt.name,
  };
}
