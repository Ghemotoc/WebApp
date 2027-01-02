/**
 * build-english-dictionary: makes the reader's English word files from Open English WordNet
 * (story S1-E4-18a; licence CC BY 4.0, Laura, 1 Jan 2027).
 *
 * Run by hand when a new edition comes out, then commit the result:
 *   1. download english-wordnet-<year>-json.zip from https://en-word.net/downloads
 *      (the publisher's release files at github.com/globalwordnet/english-wordnet) and unzip it
 *   2. node scripts/dictionary/build-english-dictionary.ts <the unzipped folder>
 * It writes public/dictionary/en/00.bin … ff.bin (gzipped JSON, the shape in
 * src/lib/dictionary-block.ts), which server/word-meaning.ts reads. Only the word, its kind, its
 * first three definitions and its irregular forms are kept: no example sentences (Laura).
 */
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';

import {
  dictionaryBlockCount,
  dictionaryBlockName,
  type DictionaryBlock,
  type WordKind,
} from '../../src/lib/dictionary-block.ts';

/** The parts of an entry this script reads. */
type SourceEntries = Record<
  string,
  Record<string, { form?: string[]; sense?: { synset: string }[] }>
>;

/** Where the files go. */
const outputFolder = 'public/dictionary/en';
/** The card shows at most three meanings in all, so no word needs more per kind. */
const meaningsPerKind = 3;

/**
 * Reads every definition, by the meaning's id.
 *
 * @param folder - the unzipped download
 * @returns id to its first definition
 */
function readDefinitions(folder: string): Map<string, string> {
  const definitions = new Map<string, string>();
  const meaningFiles = readdirSync(folder).filter((name) => /^(noun|verb|adj|adv)\./.test(name));
  for (const name of meaningFiles) {
    const meanings = JSON.parse(readFileSync(join(folder, name), 'utf8')) as Record<
      string,
      { definition: string[] }
    >;
    for (const [id, meaning] of Object.entries(meanings)) {
      definitions.set(id, meaning.definition[0] ?? '');
    }
  }
  return definitions;
}

/**
 * Adds one word's kinds and irregular forms to the files' contents.
 *
 * @param blocks - every file's contents, filled here
 * @param headword - the word as written ("Rome", "run")
 * @param kinds - the source's entry for it, by kind ("n", "v-1", "s")
 * @param definitions - from readDefinitions
 */
function addWord(
  blocks: Map<string, DictionaryBlock>,
  headword: string,
  kinds: SourceEntries[string],
  definitions: Map<string, string>,
): void {
  const key = headword.toLowerCase();
  for (const [sourceKind, entry] of Object.entries(kinds)) {
    // "s" is WordNet's second sort of adjective; "n-1" is a noun with its own pronunciation.
    const kind = (sourceKind[0] === 's' ? 'a' : sourceKind[0]) as WordKind;
    const meanings = (entry.sense ?? [])
      .map((sense) => definitions.get(sense.synset) ?? '')
      .filter((meaning) => meaning !== '')
      .slice(0, meaningsPerKind);
    if (meanings.length > 0) (wordIn(blocks, key).e ??= []).push([headword, kind, meanings]);
    for (const form of entry.form ?? []) {
      (wordIn(blocks, form.toLowerCase()).f ??= []).push([key, kind]);
    }
  }
}

/** The key's record in its file, made when it isn't there yet. */
function wordIn(blocks: Map<string, DictionaryBlock>, key: string) {
  const name = dictionaryBlockName(key);
  let block = blocks.get(name);
  if (block === undefined) {
    // No prototype, so a word such as "constructor" is an ordinary key.
    block = Object.create(null) as DictionaryBlock;
    blocks.set(name, block);
  }
  return (block[key] ??= {});
}

/** Reads the download and writes the files. */
function main(): void {
  const folder = process.argv[2];
  if (folder === undefined) throw new Error('Name the unzipped WordNet folder.');
  const definitions = readDefinitions(folder);
  const blocks = new Map<string, DictionaryBlock>();
  for (const name of readdirSync(folder)
    .filter((file) => file.startsWith('entries-'))
    .sort()) {
    const entries = JSON.parse(readFileSync(join(folder, name), 'utf8')) as SourceEntries;
    for (const [headword, kinds] of Object.entries(entries)) {
      // Phrases ("ice cream") can't be pressed as one word.
      if (!headword.includes(' ')) addWord(blocks, headword, kinds, definitions);
    }
  }
  if (blocks.size !== dictionaryBlockCount) throw new Error(`Only ${String(blocks.size)} files.`);
  mkdirSync(outputFolder, { recursive: true });
  for (const [name, block] of blocks) {
    writeFileSync(join(outputFolder, `${name}.bin`), gzipSync(JSON.stringify(block), { level: 9 }));
  }
  console.log(`Wrote ${String(blocks.size)} files to ${outputFolder}.`);
}

main();
