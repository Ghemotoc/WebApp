/**
 * Splits a stored legal text into the parts the Legal centre shows (story S1-E14-01).
 *
 * Who calls it: LegalDocumentView (src/features/legal/components/), after fetching a version, and
 * server/legal-head.ts (withoutDraftingNotes), for the words in the first HTML.
 * What it reads: body_markdown from public.legal_document_versions, written by
 * scripts/build-legal-migration.ts from the drafts in content/legal/. Every draft has the same shape:
 *   ## In short / ## Pe scurt           the whole document in a few bullets
 *   ## What we believe                   a part without a number, shown as it stands (S1-E14-10)
 *   ## 1. Who can join                   a numbered section, then inside it:
 *   **In short** (as on the board)       the short version (a 13-year-old can follow it, DSA Art 14(3))
 *   **Full text**                        the full text
 *   ## Proposed additional sections …   a drafting note about sections not on the board yet
 * A section heading ending in {{afterTheInvitedTest}} applies only after the invited test; the
 * marker is a drafting note, so it is dropped from the title (AUDIT-1: no drafting notes on the page).
 * What it returns: plain data; the Markdown inside each part is rendered by LegalMarkdown.
 */
import { afterTheInvitedTestMarker } from './legalMarks';

/** One part of a document: a numbered section, an unnumbered part or a drafting note. */
export interface LegalSection {
  /** The section number from the heading ("## 6. Ads and sponsors" → 6); null without a number. */
  number: number | null;
  title: string;
  /** Markdown of the short version (empty when the part has none). */
  shortMarkdown: string;
  /** Markdown of the full text. */
  fullMarkdown: string;
  /** True for a note of the drafters, which readers never see (AUDIT-1, 28 Nov 2026). */
  isDraftingNote: boolean;
}

/** A whole document, ready to show. */
export interface ParsedLegalDocument {
  /** Markdown of the document's own "In short" list. */
  summaryMarkdown: string;
  sections: LegalSection[];
}

/** The lines that start the short version and the full text, in each language of the drafts. */
const shortVersionStarts = [
  '**In short**',
  '**Pe scurt**',
  '**I korthet**',
  '**Kort sagt**',
  '**Kort fortalt**',
  '**Kurz gesagt**',
  '**En bref**',
  '**En resumen**',
  '**In breve**',
  '**Em resumo**',
];
const fullTextStarts = [
  '**Full text**',
  '**Text complet**',
  '**Textul complet**',
  '**Hela texten**',
  '**Hele teksten**',
  '**Vollständiger Text**',
  '**Texte complet**',
  '**Texto completo**',
  '**Testo completo**',
];

/** How the drafts' only drafting note begins, in each language of the drafts. */
const draftingNoteStarts = ['Proposed additional sections', 'Secțiuni suplimentare propuse'];

/**
 * Says whether a "## " heading starts a drafting note. Any other heading without a number is part
 * of the approved text ("What we believe" in Terms 1.0), so readers must see it (S1-E14-10).
 *
 * @param heading - the heading without "## "
 * @returns true for a note that stays off the page
 */
function isDraftingNoteHeading(heading: string): boolean {
  return draftingNoteStarts.some((start) => heading.startsWith(start));
}

/**
 * Cuts the body into blocks, one per "## " heading.
 *
 * @param bodyMarkdown - the stored text
 * @returns each heading (without "## ") with the lines under it
 */
function splitIntoBlocks(bodyMarkdown: string): { heading: string; lines: string[] }[] {
  const blocks: { heading: string; lines: string[] }[] = [];
  for (const line of bodyMarkdown.split('\n')) {
    if (line.startsWith('## ')) {
      blocks.push({ heading: line.slice(3).trim(), lines: [] });
    } else {
      blocks.at(-1)?.lines.push(line);
    }
  }
  return blocks;
}

/**
 * Reads a numbered heading such as "6. Ads and sponsors {{afterTheInvitedTest}}".
 *
 * @param heading - the heading text
 * @returns the number (or null) and the title, without the drafting marker
 */
function readHeading(heading: string): { number: number | null; title: string } {
  // Step 1: drop the "after the invited test" marker, a note for the drafters only (AUDIT-1).
  const withoutMarker = heading.replace(afterTheInvitedTestMarker, '').trim();
  // Step 2: split "6. Ads and sponsors" into its number and title.
  const numbered = /^(\d+)\.\s+(.*)$/.exec(withoutMarker);
  if (numbered === null) return { number: null, title: withoutMarker };
  return { number: Number(numbered[1]), title: numbered[2] ?? '' };
}

/**
 * Turns one block into a section: the short version, then the full text.
 *
 * @param block - a heading and its lines
 * @returns the section
 */
function readSection(block: { heading: string; lines: string[] }): LegalSection {
  const { number, title } = readHeading(block.heading);
  const isDraftingNote = isDraftingNoteHeading(block.heading);
  const shortIndex = block.lines.findIndex((line) =>
    shortVersionStarts.some((start) => line.startsWith(start)),
  );
  const fullIndex = block.lines.findIndex((line) =>
    fullTextStarts.some((start) => line.startsWith(start)),
  );
  // A block without the two markers has no short version: all of it is the full text.
  if (shortIndex === -1 || fullIndex === -1) {
    return {
      number,
      title,
      shortMarkdown: '',
      fullMarkdown: block.lines.join('\n').trim(),
      isDraftingNote,
    };
  }
  return {
    number,
    title,
    shortMarkdown: block.lines
      .slice(shortIndex + 1, fullIndex)
      .join('\n')
      .trim(),
    fullMarkdown: block.lines
      .slice(fullIndex + 1)
      .join('\n')
      .trim(),
    isDraftingNote,
  };
}

/**
 * Leaves the drafting notes and markers out of a stored text and keeps every other word, for the
 * plain words the server writes into the first HTML (S1-E14-10).
 *
 * @param bodyMarkdown - body_markdown from the database
 * @returns the same Markdown without the drafters' notes
 */
export function withoutDraftingNotes(bodyMarkdown: string): string {
  let isInsideNote = false;
  const keptLines = bodyMarkdown.split('\n').filter((line) => {
    // A note runs from its own heading to the next one.
    if (line.startsWith('## ')) isInsideNote = isDraftingNoteHeading(line.slice(3).trim());
    return !isInsideNote;
  });
  return keptLines.join('\n').replaceAll(afterTheInvitedTestMarker, '');
}

/**
 * Parses a stored legal text.
 *
 * @param bodyMarkdown - body_markdown from the database
 * @returns the document's summary and its sections, in order
 * Errors: none; a text without sections gives an empty list, and the screen shows the summary only.
 */
export function parseLegalDocument(bodyMarkdown: string): ParsedLegalDocument {
  const [summaryBlock, ...sectionBlocks] = splitIntoBlocks(bodyMarkdown);
  return {
    summaryMarkdown: (summaryBlock?.lines ?? []).join('\n').trim(),
    sections: sectionBlocks.map(readSection),
  };
}
