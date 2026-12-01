/**
 * The plan builder for PDF: one story's plan from Story Atlas as one PDF file, beside its Word
 * file (bundle ADMIN-2, part d; Robert, 2 Nov 2026: a PDF for every download that includes the
 * plan).
 *
 * What the file holds is the same as planToWord(): the title ("The plan of …"), the byline and
 * the user ID, then each part of the plan as a heading on a new page, and in it each entry with
 * its labelled lines and its longer text. The Atlas PDF (PREMIUM-3, board E43) uses it too: it
 * leaves the user ID out and draws each character's face (its checked picture, or its initials).
 * Who calls it: src/features/data-export/ (Download my data and Download my stories), staff
 * copies and src/features/atlas/lib/makeAtlasPdf.ts. What it calls: chapterTextToPdf() for the writer's longer text, and pdfDefinition() and
 * pdfDocumentBytes() so a plan looks like its story.
 */
import type { Column, Content } from 'pdfmake/interfaces';

import type {
  WordLabels,
  WordPicture,
  WordPlan,
  WordPlanEntry,
  WordPlanPart,
} from '@/lib/word/wordTypes';

import {
  chapterTextToPdf,
  pictureDataAddress,
  PDF_STYLES,
  type PdfChapterConversion,
} from './chapterTextToPdf';
import { pdfDocumentBytes } from './loadPdfMake';
import { pdfDefinition, pdfDetailLine } from './storyToPdf';

/** What planToPdf() needs besides the plan: the story builder's labels, for links and lists. */
export interface PlanToPdfOptions {
  labels: WordLabels;
  /**
   * Pictures drawn beside the entries that have a face (the Atlas PDF's characters, PREMIUM-3),
   * by their picture key; an entry whose picture isn't here shows its initials instead.
   */
  pictures?: Map<string, WordPicture>;
}

/** A face's size on the page, in points: about the size of the screen's circle. */
const FACE_SIZE = 32;

/** The initials' fill: the brand's plum, the one the PDF's links use too. */
const INITIALS_FILL = '#481C5F';

/**
 * The opening lines: the title, the byline and the user ID. The Atlas PDF may go to an editor, so
 * it leaves the user ID out by giving an empty one (CLAUDE.md rule 15: never shown to others).
 */
function planOpening(plan: WordPlan, labels: WordLabels): Content[] {
  const opening: Content[] = [
    { text: plan.title, style: PDF_STYLES.title },
    { text: labels.byLine(plan.writerName), italics: true, margin: [0, 0, 0, 12] },
  ];
  if (plan.userId !== '') opening.push(pdfDetailLine(labels.userId, plan.userId));
  return opening;
}

/** A face: the picture when it is here, else the initials on a plum square. */
function faceContent(
  face: NonNullable<WordPlanEntry['face']>,
  conversion: PdfChapterConversion,
): Column {
  const picture = conversion.assets.pictures.get(face.pictureKey);
  if (picture !== undefined) {
    return { image: pictureDataAddress(picture), fit: [FACE_SIZE, FACE_SIZE], width: FACE_SIZE };
  }
  return {
    width: FACE_SIZE,
    table: {
      widths: [FACE_SIZE - 8],
      body: [
        [
          {
            text: face.initials,
            bold: true,
            color: '#FFFFFF',
            alignment: 'center',
            fillColor: INITIALS_FILL,
            margin: [0, 6, 0, 6],
          },
        ],
      ],
    },
    layout: 'noBorders',
  };
}

/** An entry's heading, with its face beside it when it has one. */
function entryHeading(entry: WordPlanEntry, conversion: PdfChapterConversion): Content {
  const heading: Content = {
    text: entry.title ?? '',
    style: PDF_STYLES.heading2,
    headlineLevel: 1,
  };
  if (entry.face === undefined) return heading;
  return {
    columns: [
      faceContent(entry.face, conversion),
      { ...heading, width: '*', margin: [8, 6, 0, 0] },
    ],
    columnGap: 0,
    headlineLevel: 1,
  };
}

/** One entry: its heading, its lines, then its longer text. */
function entryContent(entry: WordPlanEntry, conversion: PdfChapterConversion): Content[] {
  const content: Content[] = [];
  if (entry.title !== null) content.push(entryHeading(entry, conversion));
  for (const detail of entry.details) content.push(pdfDetailLine(detail.label, detail.value));
  if (entry.markdown !== null) content.push(...chapterTextToPdf(entry.markdown, conversion));
  return content;
}

/** One part: its heading on a new page, then every entry. */
function partContent(part: WordPlanPart, conversion: PdfChapterConversion): Content[] {
  return [
    { text: part.heading, style: PDF_STYLES.heading1, pageBreak: 'before' },
    ...part.entries.flatMap((entry) => entryContent(entry, conversion)),
  ];
}

/**
 * Builds one story's plan as a PDF file.
 *
 * @param plan - the plan's parts, already in the writer's language
 * @param options - the story builder's translated labels
 * @returns the .pdf file's bytes
 * @throws when pdfmake can't load or can't build the file (the caller shows its plain message)
 */
export async function planToPdf(plan: WordPlan, options: PlanToPdfOptions): Promise<Uint8Array> {
  // Step 1: the writer's longer text goes through the chapter converter; the only pictures are
  // the characters' faces in the Atlas PDF.
  const conversion: PdfChapterConversion = {
    assets: { pictures: options.pictures ?? new Map(), embeds: new Map() },
    labels: options.labels,
  };
  // Step 2: the opening, then every part, or one line when nothing is planned yet.
  const body: Content[] =
    plan.parts.length === 0
      ? [{ text: plan.emptyNote }]
      : plan.parts.flatMap((part) => partContent(part, conversion));
  // Step 3: the file, with the same look as the story's own.
  return pdfDocumentBytes(
    pdfDefinition({
      title: plan.title,
      creator: plan.writerName,
      languageCode: plan.languageCode,
      content: [...planOpening(plan, options.labels), ...body],
    }),
  );
}
