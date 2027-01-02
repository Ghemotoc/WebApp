/**
 * Turns a manuscript's HTML into editor blocks, cut at each Heading 1 (stories S1-E3-31 and S1-E3-32).
 *
 * The same rules hold as for a paste (Sam's point 1): cleanPastedHtml() first, then the editor's own
 * schema, which knows only the blocks and links a chapter may have. The file's HTML is only ever
 * parsed into a detached document: it is never put on the page, and nothing in it loads.
 * Runs on the page, because a worker has no HTML parser. Who calls it: hooks/useManuscriptFile.ts.
 * What it calls: cleanPastedHtml, the editor's extensions, pagesHtml.ts for web pages and
 * books, footnotePlaces.ts and sectionBlocks.ts.
 * Text files are cut in the worker (textSections.ts).
 */
import { getSchema } from '@tiptap/core';
import { DOMParser as SchemaParser } from '@tiptap/pm/model';

import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { chapterEditorExtensions } from '@/features/writing/lib/editorExtensions';
import { cleanPastedHtml } from '@/features/writing/lib/pasteCleaning';

import { insertFootnotes, markFootnotes, withoutPlaceSigns } from './footnotePlaces';
import type { LeftOut, ManuscriptText } from './manuscriptFile';
import { pagesHtml } from './pagesHtml';
import type { Rest } from './restingPoints';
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

/** A file's HTML as sections, with a rest between two chapters. */
async function htmlSections(html: string, rest: Rest): Promise<ManuscriptSection[]> {
  const document = new DOMParser().parseFromString(withoutPlaceSigns(html), 'text/html');
  const notes = markFootnotes(document);
  const parser = SchemaParser.fromSchema(
    getSchema(chapterEditorExtensions({ openLinkDialog: () => undefined })),
  );
  const sections: ManuscriptSection[] = [];
  for (const piece of htmlPieces(document)) {
    await rest();
    const clean = new DOMParser().parseFromString(cleanPastedHtml(piece.html), 'text/html');
    const parsed = parser.parse(clean.body).toJSON() as EditorNode;
    const blocks = (parsed.content ?? []).map((block) => insertFootnotes(block, notes));
    sections.push({ heading: piece.heading, blocks: tidyBlocks(blocks) });
  }
  return sections;
}

/**
 * The sections of a manuscript. The worker has cut a text file already; the other kinds are cut here.
 *
 * @param manuscript - the text from readManuscript()
 * @param leftOut - what the worker left out
 * @param rest - called between two chapters, so the page doesn't stand still
 * @param keepsLines - for a PDF: every line stays a line, for poems
 * @returns the sections in order, and what was left out in the end
 */
export async function manuscriptSections(
  manuscript: ManuscriptText,
  leftOut: LeftOut,
  rest: Rest,
  keepsLines = false,
): Promise<{ sections: ManuscriptSection[]; leftOut: LeftOut }> {
  if (manuscript.form === 'sections') return { sections: manuscript.sections, leftOut };
  if (manuscript.form === 'pdf') {
    return { sections: keepsLines ? manuscript.kept : manuscript.joined, leftOut };
  }
  if (manuscript.form === 'html') {
    return { sections: await htmlSections(manuscript.html, rest), leftOut };
  }
  // Web pages are counted here, because the worker can't read them.
  const book = pagesHtml(manuscript.pages, manuscript.styles);
  await rest();
  return { sections: await htmlSections(book.html, rest), leftOut: book.leftOut };
}
