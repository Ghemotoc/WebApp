/**
 * Writes bold and italic words as Markdown that every reader understands (story S1-E3-17).
 *
 * Why it exists: Markdown reads `**bold **x` as plain text with asterisks, because a mark may not
 * have a space on its inside, and `***a****b*` doesn't say which stars belong together. Writers make
 * both all the time: a double click often takes the space after a word with it.
 *
 * What it does, one step after the other:
 * 1. a space at the edge of bold or italic words moves outside the mark (nobody sees a bold space);
 * 2. a sign such as "!" moves outside too, but only where a letter touches the mark from the
 *    other side, because Markdown can't read `**Stop!**x`;
 * 3. bold and italic that cross each other are cut, so one always sits inside the other;
 * 4. the marks are written once around the longest run: `***a**b*`, never `***a****b*`.
 * The words themselves never change.
 *
 * Who calls it: chapterMarkdown.ts on every save. What it calls: nothing. It imports nothing, so
 * the contract scripts can run it. The cases it must pass are in contracts/rule-cases/chapter-marks.json,
 * which the apps' editor runs too.
 */

/** Words that share one look. The text is Markdown already: its special characters are escaped. */
export interface StyledWords {
  text: string;
  isBold: boolean;
  isItalic: boolean;
}

/** One character (an escaped one counts as one) with its look. */
interface StyledCharacter {
  text: string;
  isBold: boolean;
  isItalic: boolean;
}

/** Which of the two looks a step is about. */
type Look = 'isBold' | 'isItalic';

/** A run of characters with one look: from `start` up to, not including, `end`. */
interface Span {
  look: Look;
  start: number;
  end: number;
}

/** The stars of each look. */
const stars: Record<Look, string> = { isBold: '**', isItalic: '*' };

/** A backslash with the character after it, or one character. */
const oneCharacter = /\\.|./gsu;

/** Splits the words into characters that each know their look. */
function charactersOf(words: StyledWords[]): StyledCharacter[] {
  return words.flatMap(({ text, isBold, isItalic }) =>
    (text.match(oneCharacter) ?? []).map((character) => ({ text: character, isBold, isItalic })),
  );
}

/** A space, or the edge of the text, which Markdown counts as one. */
function isGap(character: StyledCharacter | undefined): boolean {
  return character === undefined || /^\s$/u.test(character.text);
}

/** Inside a mark: anything that isn't a letter, a digit or an accent on one, such as "!" or "😀". */
function isSign(character: StyledCharacter | undefined): boolean {
  return !isGap(character) && !/^[\p{L}\p{N}\p{M}]$/u.test(character?.text ?? '');
}

/**
 * Outside a mark: a character that stops Markdown from reading a mark with a sign on its inside.
 * An emoji counts as one, because the website's Markdown reader sees it as a letter.
 */
function touchesLikeALetter(character: StyledCharacter | undefined): boolean {
  if (character === undefined || isGap(character)) return false;
  const isEscaped = character.text.startsWith('\\');
  const isEmoji = (character.text.codePointAt(0) ?? 0) > 0xffff;
  return !isEscaped && (isEmoji || !/^[\p{P}\p{S}]$/u.test(character.text));
}

/** Every run of characters with one look, from left to right. */
function spansOf(characters: StyledCharacter[], look: Look): Span[] {
  const spans: Span[] = [];
  characters.forEach((character, index) => {
    if (!character[look]) return;
    const last = spans.at(-1);
    if (last?.end === index) last.end = index + 1;
    else spans.push({ look, start: index, end: index + 1 });
  });
  return spans;
}

/** Takes a look off the spaces at the edges of its runs, and off a sign that a letter touches. */
function trimEdges(characters: StyledCharacter[], look: Look): void {
  /** Whether the character at the edge can't stay inside, given the one next to it outside. */
  const mustLeave = (inside: number, outside: number) =>
    isGap(characters[inside]) ||
    (isSign(characters[inside]) && touchesLikeALetter(characters[outside]));
  for (const span of spansOf(characters, look)) {
    let { start, end } = span;
    while (start < end && mustLeave(start, start - 1)) start += 1;
    while (start < end && mustLeave(end - 1, end)) end -= 1;
    characters.slice(span.start, start).forEach((character) => (character[look] = false));
    characters.slice(end, span.end).forEach((character) => (character[look] = false));
  }
}

/**
 * Cuts italic where it crosses the edge of bold ("**one *two** three*"), because Markdown can only
 * put one inside the other. The cut falls on the space beside the edge; when the edge is inside a
 * word, the rest of that word loses its italic.
 */
function cutCrossings(characters: StyledCharacter[]): void {
  const boldSpans = spansOf(characters, 'isBold');
  for (const italic of spansOf(characters, 'isItalic')) {
    for (const bold of boldSpans) {
      if (italic.start < bold.start && bold.start < italic.end && italic.end < bold.end)
        cutItalicAt(characters, bold.start, italic.end);
      if (bold.start < italic.start && italic.start < bold.end && bold.end < italic.end)
        cutItalicAt(characters, bold.end, italic.end);
    }
  }
}

/** Takes italic off the space beside `edge`, or from `edge` to the next space (`end` at the latest). */
function cutItalicAt(characters: StyledCharacter[], edge: number, end: number): void {
  const before = characters[edge - 1];
  if (before !== undefined && isGap(before)) {
    before.isItalic = false;
    return;
  }
  for (const character of characters.slice(edge, end)) {
    character.isItalic = false;
    if (isGap(character)) return;
  }
}

/** Writes the characters with their stars; the longer run goes on the outside, bold when equal. */
function writeWithStars(characters: StyledCharacter[]): string {
  const spans = [...spansOf(characters, 'isBold'), ...spansOf(characters, 'isItalic')];
  const open: Span[] = [];
  let result = '';
  for (let index = 0; index <= characters.length; index += 1) {
    // Close what ends here, the inner mark first.
    while (open.at(-1)?.end === index) result += stars[open.pop()?.look ?? 'isBold'];
    // Open what starts here, the longer one first.
    const starting = spans
      .filter((span) => span.start === index)
      .sort((one, other) => other.end - one.end);
    open.push(...starting);
    result += starting.map((span) => stars[span.look]).join('');
    result += characters[index]?.text ?? '';
  }
  return result;
}

/**
 * Writes words that follow each other on one line, with nothing between them but words.
 *
 * @param words - the words with their look, already escaped for Markdown
 * @returns Markdown that reads back as the same words with the same look (spaces and touching signs
 *   at an edge lose theirs)
 */
export function writeStyledWords(words: StyledWords[]): string {
  const characters = charactersOf(words);
  trimEdges(characters, 'isBold');
  cutCrossings(characters);
  trimEdges(characters, 'isItalic');
  return writeWithStars(characters);
}

/** One marked piece as chapters were written before S1-E3-17: the same stars on both sides. */
const oldMarkedPiece = /(?<stars>\*{1,3})(?<text>(?:\\.|[^*\\\n])+)\k<stars>/gu;

/** A star that no backslash makes ordinary. */
const bareStar = /(?<!\\)(?:\\\\)*\*/u;

/**
 * Rewrites a paragraph that was saved before S1-E3-17, when each piece got its own stars.
 *
 * @param markdown - the paragraph as stored
 * @returns the same words with marks that read right, or the text unchanged when it isn't written the
 *   old way (a star is left over, a star stands alone between spaces, or a link's address holds one)
 */
export function repairOldMarks(markdown: string): string {
  if (/\]\([^)\s]*\*|(?:^|\s)\*{1,3}\s/u.test(markdown)) return markdown;
  const words: StyledWords[] = [];
  let readTo = 0;
  for (const piece of markdown.matchAll(oldMarkedPiece)) {
    words.push({ text: markdown.slice(readTo, piece.index), isBold: false, isItalic: false });
    const count = piece.groups?.stars?.length ?? 0;
    words.push({ text: piece.groups?.text ?? '', isBold: count >= 2, isItalic: count !== 2 });
    readTo = piece.index + piece[0].length;
  }
  words.push({ text: markdown.slice(readTo), isBold: false, isItalic: false });
  const hasLeftOver = words.some((part) => bareStar.test(part.text));
  return hasLeftOver ? markdown : writeStyledWords(words);
}
