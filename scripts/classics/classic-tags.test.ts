/**
 * classic-tags: guards the genres and tags list for every classic (CLASSICS-TAGS; Robert,
 * 12 Dec 2026: "add tags to every classic book that we currently have").
 *
 * What it checks: every line of content/classics/tags/classic-tags.jsonl follows the rules in
 * content/classics/tags/README.md (1 to 3 seeded genres, no 18+ genre, 1 to 6 tags from
 * vocabulary.txt, at most one period tag, no work twice), and the SQL that loads it
 * (scripts/classics/tag-classic.sql and build-tags-sql.py) never names the chapters table, so a
 * tags run can't change a word of a classic (Robert, 30 Nov 2026: text word for word as the source).
 * Who runs it: Vitest (npm test, the "scripts" project). What it reads: the files above and the
 * genres migration.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** Reads one repository file (Vitest runs from the repository root). */
function readRepositoryFile(relativePath: string): string {
  return readFileSync(join(process.cwd(), relativePath), 'utf8');
}

/** One line of the tag list. */
interface ClassicTagLine {
  id: string;
  author: string;
  title: string;
  genres: string[];
  tags: string[];
}

/** Genres only an 18+ story may carry (rule 18). */
const adultGenres = new Set(['erotic_romance', 'erotica', 'erotic_poetry']);

/** The period tags; a work carries at most one (README, "Vocabulary"). */
const periodTags = new Set([
  'ancient world',
  'middle ages',
  '16th century',
  '17th century',
  '18th century',
  '19th century',
  '20th century',
]);

/** The song kinds (Robert, 25 Dec 2026); a work with one of them may carry 7 tags. */
const kindTags = new Set(['hymn', 'anthem', 'carol']);

/** The genre slugs the genres migration seeds: rows read (position, 'group_key', 'slug', ...). */
function seededGenreSlugs(): Set<string> {
  const migration = readRepositoryFile('supabase/migrations/20270205100814_s1_e3_01_genres.sql');
  const slugs = [...migration.matchAll(/\(\d+,\s*'[a-z_]+',\s*'([a-z_]{2,40})'/g)].map(
    (match) => match[1] ?? '',
  );
  return new Set(slugs);
}

/** Every line of a tag list (the main list by default), parsed. */
function tagLines(path = 'content/classics/tags/classic-tags.jsonl'): ClassicTagLine[] {
  return readRepositoryFile(path)
    .split('\n')
    .filter((line) => line.trim() !== '')
    .map((line) => JSON.parse(line) as ClassicTagLine);
}

/** One vocabulary line: the key the list uses, and the tag's English and Romanian names. */
interface VocabularyLine {
  key: string;
  english: string;
  romanian: string;
}

/** Every line of vocabulary.txt ("key<TAB>English name<TAB>Romanian name"), parsed. */
function vocabularyLines(): VocabularyLine[] {
  return readRepositoryFile('content/classics/tags/vocabulary.txt')
    .split('\n')
    .filter((line) => line.trim() !== '')
    .map((line) => {
      const [key = '', english = '', romanian = ''] = line
        .split('\t')
        .map((column) => column.trim());
      return { key, english, romanian };
    });
}

/** The allowed tag keys, the first column of vocabulary.txt. */
function vocabulary(): Set<string> {
  return new Set(vocabularyLines().map((line) => line.key));
}

/** The genre rules one line breaks (empty when its genres are fine). */
function genreProblems(line: ClassicTagLine, genres: Set<string>): string[] {
  const problems: string[] = [];
  if (line.genres.length < 1 || line.genres.length > 3) problems.push('needs 1 to 3 genres');
  for (const genre of line.genres) {
    if (!genres.has(genre)) problems.push(`unknown genre ${genre}`);
    if (adultGenres.has(genre)) problems.push(`18+ genre ${genre}`);
  }
  return problems;
}

/** The tag rules one line breaks (empty when its tags are fine). */
function tagProblems(line: ClassicTagLine, allowedTags: Set<string>): string[] {
  const problems: string[] = [];
  // Robert, 25 Dec 2026: a hymn, anthem or carol may carry a 7th tag, its kind, so none is dropped.
  const limit = line.tags.some((tag) => kindTags.has(tag)) ? 7 : 6;
  if (line.tags.length < 1 || line.tags.length > limit) problems.push(`needs 1 to ${limit} tags`);
  if (new Set(line.tags).size !== line.tags.length) problems.push('a tag is listed twice');
  const unknown = line.tags.filter((tag) => !allowedTags.has(tag));
  problems.push(...unknown.map((tag) => `tag not in vocabulary.txt: ${tag}`));
  if (line.tags.filter((tag) => periodTags.has(tag)).length > 1) problems.push('two period tags');
  return problems;
}

/** Every rule one line breaks, as short sentences (empty when the line is fine). */
function problemsIn(line: ClassicTagLine, genres: Set<string>, allowedTags: Set<string>): string[] {
  return [...genreProblems(line, genres), ...tagProblems(line, allowedTags)];
}

describe('the classics tag list (CLASSICS-TAGS)', () => {
  it('gives every work 1 to 3 seeded genres and 1 to 6 tags from the vocabulary', () => {
    // Step 1: read the rules' sources once.
    const genres = seededGenreSlugs();
    const allowedTags = vocabulary();
    expect(genres.size).toBe(170);
    // Step 2: collect every line that breaks a rule, so a failure names them all.
    const broken = tagLines()
      .map((line) => ({ id: line.id, problems: problemsIn(line, genres, allowedTags) }))
      .filter((line) => line.problems.length > 0);
    expect(broken).toEqual([]);
  });

  it('keeps the hymn, anthem and carol list for live works within the same rules', () => {
    // Robert, 25 Dec 2026: the live works get their kind without losing a tag or a genre.
    const genres = seededGenreSlugs();
    const allowedTags = vocabulary();
    const lines = tagLines('content/classics/tags/classic-tags-hac.jsonl');
    expect(lines.length).toBeGreaterThan(0);
    const broken = lines
      .map((line) => ({ id: line.id, problems: problemsIn(line, genres, allowedTags) }))
      .filter((line) => line.problems.length > 0);
    expect(broken).toEqual([]);
    for (const line of lines) expect(line.tags.some((tag) => kindTags.has(tag))).toBe(true);
  });

  it('lists each work once, with the author and title the loader finds it by', () => {
    const lines = tagLines();
    const ids = lines.map((line) => line.id);
    expect(new Set(ids).size).toBe(ids.length);
    for (const line of lines) {
      expect(line.author.trim()).not.toBe('');
      expect(line.title.trim()).not.toBe('');
    }
  });

  it('names every tag in English and Romanian, with the Romanian letters ș and ț (rule 4)', () => {
    // CMS-1e (Robert, 30 Oct 2026): one tag, a name in each interface language, so a Romanian
    // reader sees "Dragoste" where an English reader sees "Love".
    for (const line of vocabularyLines()) {
      expect(line.english.toLowerCase()).toBe(line.key);
      expect(line.romanian).not.toBe('');
      expect(line.romanian).not.toMatch(/[şţŞŢ]/);
    }
  });

  it('keeps every period tag in the vocabulary, so the README and the list agree', () => {
    const allowedTags = vocabulary();
    for (const tag of periodTags) expect(allowedTags.has(tag)).toBe(true);
  });

  it('never touches chapter text: the tags SQL and its builder never name the chapters table', () => {
    // Robert, 30 Nov 2026: a classic's text is a word-for-word copy of its source, so a tags run
    // may change genres and tags only.
    const tagger = readRepositoryFile('scripts/classics/tag-classic.sql');
    const builder = readRepositoryFile('scripts/classics/build-tags-sql.py');
    expect(tagger).not.toMatch(/chapters/i);
    expect(builder).not.toMatch(/chapters/i);
    expect(tagger).toContain('create or replace function pg_temp.tag_classic(work jsonb)');
  });

  it('runs from Actions › Load classics in its tags mode only', () => {
    const workflow = readRepositoryFile('.github/workflows/load-classics.yml');
    expect(workflow).toMatch(/options:\s*\n\s*- texts\s*\n\s*- tags/);
    expect(workflow).toContain('if [ "$MODE" = "tags" ]; then');
    expect(workflow).toContain('python3 scripts/classics/build-tags-sql.py');
  });

  it('gives moods only from known genres and tags, each to one of the twelve moods (CLASSICMOODS-1)', () => {
    // Robert, 17 Dec 2026 (proposal 6 of the genres and tags doc): classics are labelled first.
    // The moods come from fixed rules, never by hand or by AI, so every rule must name a seeded
    // genre or a vocabulary tag and one of the moods MOODS-1 seeds.
    const moodsMigration = readRepositoryFile(
      'supabase/migrations/20270205101220_moods1_story_moods.sql',
    );
    const moodSlugs = new Set(
      [...moodsMigration.matchAll(/\(\d+, '([a-z_]+)', '[^']+', '[^']+'\)/g)].map(
        (match) => match[1],
      ),
    );
    expect(moodSlugs.size).toBe(12);
    const genres = seededGenreSlugs();
    const allowedTags = vocabulary();
    const seen = new Set<string>();
    const rules = readRepositoryFile('content/classics/tags/mood-rules.tsv')
      .split('\n')
      .filter((line) => line.trim() !== '' && !line.startsWith('#'));
    expect(rules.length).toBeGreaterThan(0);
    for (const rule of rules) {
      const [kind = '', key = '', mood = ''] = rule.split('\t');
      expect(['genre', 'tag']).toContain(kind);
      expect(kind === 'genre' ? genres.has(key) : allowedTags.has(key)).toBe(true);
      expect(moodSlugs.has(mood)).toBe(true);
      expect(seen.has(`${kind}:${key}`)).toBe(false);
      seen.add(`${kind}:${key}`);
    }
  });
});
