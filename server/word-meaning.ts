/**
 * word-meaning: finds what a pressed word means (story S1-E4-18a).
 *
 * Who uses it: functions/api/word-meaning.ts on Cloudflare and server/pages-functions-plugin.ts
 * locally. What it calls: the word files (public/dictionary/en/, made from Open English WordNet).
 * Privacy (Vera, 1 Jan 2027): the word is read from the body, and is never logged, counted,
 * stored or cached; errors don't carry it.
 */
import {
  dictionaryBlockName,
  type DictionaryBlock,
  type StoredEntry,
  type WordKind,
} from '../src/lib/dictionary-block.ts';
import { heldBackMeanings, heldBackWords } from './held-back-words.ts';
import { wordMeaningRequestSchema, type WordMeaningAnswer } from '../src/schemas/wordMeaning.ts';

/** Reads one word file's bytes (gzipped JSON) by its name, "00" to "ff". */
export type ReadBlock = (name: string) => Promise<Uint8Array>;

/** The card shows at most three meanings in all (board B30). */
const meaningsShown = 3;
/** A request is one short word; anything longer than this is not one. */
const longestBody = 500;

/** Words whose last letters only look like an ending ("his" is not more than one "hi"). */
const neverSplit: ReadonlySet<string> = new Set(
  'his hers its ours yours theirs this thus us as yes whose'.split(' '),
);

const kindNames = { n: 'noun', v: 'verb', a: 'adjective', r: 'adverb' } as const;

/** Endings of regular forms, with what stands in their place and the kind they can be. */
const endings: readonly (readonly [ending: string, put: string, kinds: string])[] = [
  ['ies', 'y', 'nv'],
  ['es', '', 'nv'],
  ['s', '', 'nv'],
  ['men', 'man', 'n'],
  ['ied', 'y', 'v'],
  ['ed', '', 'v'],
  ['ed', 'e', 'v'],
  ['ing', '', 'v'],
  ['ing', 'e', 'v'],
  ['er', '', 'a'],
  ['er', 'e', 'a'],
  ['est', '', 'a'],
  ['est', 'e', 'a'],
  ['ier', 'y', 'a'],
  ['iest', 'y', 'a'],
];

/**
 * The word as the dictionary is asked for it: no punctuation at either end, straight apostrophe.
 *
 * @param pressed - the words as the reader chose them
 * @returns the word, which may be empty
 */
export function plainWord(pressed: string): string {
  return pressed
    .normalize('NFC')
    .replaceAll('’', "'")
    .replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$/gu, '');
}

/**
 * Whether an entry may answer the word as written: a word in small letters never shows a name or
 * an abbreviation ("hum" is not HUM).
 */
function mayShow(entry: StoredEntry, written: string): boolean {
  const isSmall = written === written.toLowerCase();
  return !isSmall || entry[0] === entry[0].toLowerCase();
}

/** One word file, unpacked with the web's own gzip reader (no Node library on Cloudflare). */
async function openBlock(bytes: Uint8Array): Promise<DictionaryBlock> {
  const unpacked = new Blob([bytes as BlobPart])
    .stream()
    .pipeThrough(new DecompressionStream('gzip'));
  return (await new Response(unpacked).json()) as DictionaryBlock;
}

/** Looks words up, reading each file at most once for a request. */
function wordReader(readBlock: ReadBlock) {
  const files = new Map<string, Promise<DictionaryBlock>>();
  return async (key: string) => {
    const name = dictionaryBlockName(key);
    let file = files.get(name);
    if (file === undefined) {
      file = readBlock(name).then(openBlock);
      files.set(name, file);
    }
    const block = await file;
    // Object.hasOwn: "constructor" and friends are ordinary words, not the object's own.
    return Object.hasOwn(block, key) ? block[key] : undefined;
  };
}

type FindWord = ReturnType<typeof wordReader>;

/** The entry without the meanings that stay out (server/held-back-words.ts). */
function withoutHeldBack([headword, kind, meanings]: StoredEntry): StoredEntry {
  const starts = heldBackMeanings
    .filter(([word, heldKind]) => word === headword.toLowerCase() && heldKind === kind)
    .map(([, , start]) => start);
  const shown = meanings.filter((meaning) => !starts.some((start) => meaning.startsWith(start)));
  return [headword, kind, shown];
}

/** A key's own entries that the card may show, before any meaning is chosen. */
async function shownEntries(key: string, find: FindWord): Promise<StoredEntry[]> {
  const entries = (await find(key))?.e ?? [];
  return entries.map(withoutHeldBack).filter(([, , meanings]) => meanings.length > 0);
}

/** The base words a form may come from: the irregular ones first, then by its ending. */
async function basesOf(key: string, find: FindWord): Promise<[base: string, kinds: string][]> {
  const irregular: [string, string][] = (await find(key))?.f ?? [];
  const regular = (neverSplit.has(key) ? [] : endings)
    .filter(([ending]) => key.length > ending.length + 1 && key.endsWith(ending))
    .map(([ending, put, kinds]): [string, string] => [key.slice(0, -ending.length) + put, kinds]);
  return [...irregular, ...regular];
}

/** The entries for the word itself or, when it has none, for the first base word that has some. */
async function entriesFor(written: string, find: FindWord): Promise<StoredEntry[]> {
  const key = written.toLowerCase();
  const own = (await shownEntries(key, find)).filter((entry) => mayShow(entry, written));
  if (own.length > 0) return own;
  for (const [base, kinds] of await basesOf(key, find)) {
    const entries = (await shownEntries(base, find)).filter(
      (entry) => kinds.includes(entry[1]) && mayShow(entry, written),
    );
    if (entries.length > 0) return entries;
  }
  return [];
}

/**
 * At most three meanings in all: one of each kind in turn, then kept under their kinds, in the
 * source's order.
 */
function answerFrom(entries: StoredEntry[]): WordMeaningAnswer {
  // A word in small letters comes before the same letters as a name ("rose" before "Rose").
  const sorted = [...entries].sort(
    (first, second) =>
      Number(first[0] !== first[0].toLowerCase()) - Number(second[0] !== second[0].toLowerCase()),
  );
  const headword = sorted[0]?.[0];
  if (headword === undefined) return { word: null, groups: [] };
  const same = sorted.filter((entry) => entry[0] === headword);
  const taken = new Map<WordKind, string[]>();
  let total = 0;
  for (let place = 0; place < meaningsShown; place += 1) {
    for (const [, kind, meanings] of same) {
      const meaning = meanings[place];
      if (meaning === undefined || total === meaningsShown) continue;
      taken.set(kind, [...(taken.get(kind) ?? []), meaning]);
      total += 1;
    }
  }
  const groups = [...taken].map(([kind, meanings]) => ({ kind: kindNames[kind], meanings }));
  return { word: headword, groups };
}

/**
 * Looks one pressed word up.
 *
 * @param pressed - the word as chosen
 * @param readBlock - reads one word file
 * @returns the base word with up to three meanings, or word null
 */
export async function lookUpWord(
  pressed: string,
  readBlock: ReadBlock,
): Promise<WordMeaningAnswer> {
  const find = wordReader(readBlock);
  let written = plainWord(pressed);
  let entries = written === '' ? [] : await entriesFor(written, find);
  // "Anna's" and "the dog's": ask without the ending.
  if (entries.length === 0 && /'s$/i.test(written)) {
    written = written.slice(0, -2);
    entries = await entriesFor(written, find);
  }
  const answer = answerFrom(entries);
  const isHeldBack = answer.word !== null && heldBackWords.has(answer.word.toLowerCase());
  return isHeldBack ? { word: null, groups: [] } : answer;
}

/** A JSON answer nobody keeps. */
function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/** The question in the body, or null when it isn't one. */
async function questionOf(request: Request) {
  const text = await request.text();
  if (text.length > longestBody) return null;
  try {
    const checked = wordMeaningRequestSchema.safeParse(JSON.parse(text));
    return checked.success ? checked.data : null;
  } catch {
    return null;
  }
}

/**
 * Answers POST /api/word-meaning.
 *
 * @param request - the request, with { language, word } as its body
 * @param readBlock - reads one word file
 * @returns 200 with the answer, 400 for anything else, 503 when a word file can't be read
 */
export async function handleWordMeaning(request: Request, readBlock: ReadBlock): Promise<Response> {
  const question = await questionOf(request);
  if (question === null) return json(400, { error: 'invalid' });
  try {
    return json(200, await lookUpWord(question.word, readBlock));
  } catch {
    // Says nothing about the word: only that the files could not be read.
    console.error('word-meaning: a word file could not be read');
    return json(503, { error: 'unavailable' });
  }
}
