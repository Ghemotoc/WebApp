/**
 * Turns a Word file's HTML into editor blocks, cut at each Heading 1 (story S1-E3-31).
 *
 * The same rules hold as for a paste (Sam's point 1): cleanPastedHtml() first, then the editor's own
 * schema, which knows only the blocks and links a chapter may have. The file's HTML is only ever
 * parsed into a detached document: it is never put on the page, and nothing in it loads.
 * Runs on the page, because a worker has no HTML parser. Who calls it: hooks/useManuscriptFile.ts.
 * What it calls: cleanPastedHtml, the editor's extensions, footnotePlaces.ts and sectionBlocks.ts.
 * Text files are cut in the worker (textSections.ts).
 */
import { getSchema } from '@tiptap/core';
import { DOMParser as SchemaParser } from '@tiptap/pm/model';

import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { chapterEditorExtensions } from '@/features/writing/lib/editorExtensions';
import { cleanPastedHtml } from '@/features/writing/lib/pasteCleaning';

import { insertFootnotes, markFootnotes, withoutPlaceSigns } from './footnotePlaces';
import type { ManuscriptText } from './manuscriptFile';
import { headingWords, tidyBlocks, type ManuscriptSection } from './sectionBlocks';

/** Cuts the parsed HTML at its top Heading 1 elements. */
function htmlPieces(document: Document): { heading: string | null; html: string }[] {
  let current: { heading: string | null; html: string } = { heading: null, html: '' };
  const pieces = [current];
  for (const element of document.body.children) {
    const heading = element.tagName === 'H1' ? headingWords(element.textContent ?? '') : '';
    // A chapter's title can't hold a footnote, so its notes move to the top of the chapter.
    const notes = element.textContent?.match(/\uE000\d+\uE001/g) ?? [];
    const html = notes.length === 0 ? '' : `<p>${notes.join('')}</p>`;
    if (heading === '') {
      current.html += element.outerHTML;
    } else {
      current = { heading, html };
      pieces.push(current);
    }
  }
  return pieces;
}

/** A Word file's HTML as sections. */
function htmlSections(html: string): ManuscriptSection[] {
  const document = new DOMParser().parseFromString(withoutPlaceSigns(html), 'text/html');
  const notes = markFootnotes(document);
  const parser = SchemaParser.fromSchema(
    getSchema(chapterEditorExtensions({ openLinkDialog: () => undefined })),
  );
  return htmlPieces(document).map((piece) => {
    const clean = new DOMParser().parseFromString(cleanPastedHtml(piece.html), 'text/html');
    const parsed = parser.parse(clean.body).toJSON() as EditorNode;
    const blocks = (parsed.content ?? []).map((block) => insertFootnotes(block, notes));
    return { heading: piece.heading, blocks: tidyBlocks(blocks) };
  });
}

/**
 * The sections of a manuscript. The worker has cut a text file already; a Word file is cut here.
 *
 * @param manuscript - the text from readManuscript()
 * @returns the sections in order
 */
export function manuscriptSections(manuscript: ManuscriptText): ManuscriptSection[] {
  return manuscript.form === 'html' ? htmlSections(manuscript.html) : manuscript.sections;
}
