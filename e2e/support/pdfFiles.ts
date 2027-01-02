/**
 * Small PDF files for the import's browser tests (story S1-E3-41), written by hand so that every
 * word in them is invented.
 *
 * Who calls it: import-manuscript.spec.ts. What it calls: nothing.
 */

/** A line of a page; 11 points high unless another size is given. */
export interface PdfTestLine {
  text: string;
  size?: number;
}

/** A file as Playwright hands it to a file field. */
export interface PdfTestFile {
  name: string;
  mimeType: string;
  buffer: Buffer;
}

/** Puts numbered objects together, with the table of where each one starts. */
function document(name: string, objects: string[], trailer = ''): PdfTestFile {
  let text = '%PDF-1.7\n';
  const places = objects.map((object, index) => {
    const place = text.length;
    text += `${String(index + 1)} 0 obj\n${object}\nendobj\n`;
    return place;
  });
  const table = places.map((place) => `${String(place).padStart(10, '0')} 00000 n \n`).join('');
  const size = String(objects.length + 1);
  const start = String(text.length);
  text += `xref\n0 ${size}\n0000000000 65535 f \n${table}`;
  text += `trailer\n<< /Size ${size} /Root 1 0 R ${trailer}>>\nstartxref\n${start}\n%%EOF\n`;
  return { name, mimeType: 'application/pdf', buffer: Buffer.from(text, 'latin1') };
}

/** The drawing orders of one page: a line of text every 14 points from the top. */
function pageText(lines: PdfTestLine[]): string {
  const orders = lines.map(({ text, size = 11 }, index) => {
    const height = String(780 - index * 14 - (index > 0 ? 10 : 0));
    return `BT /F1 ${String(size)} Tf 72 ${height} Td (${text}) Tj ET`;
  });
  const stream = orders.join('\n');
  return `<< /Length ${String(stream.length)} >>\nstream\n${stream}\nendstream`;
}

/**
 * A PDF with one page for each list of lines.
 *
 * @param name - the file's name
 * @param pages - the lines of each page; an empty list is a page without text
 * @param options - "script" adds a script that runs on opening and a link to another site
 * @returns the file
 */
export function pdfFile(
  name: string,
  pages: PdfTestLine[][],
  options: { script?: boolean } = {},
): PdfTestFile {
  // Objects 1 to 3 are the catalogue, the list of pages and the font; each page takes two more.
  const pageNumbers = pages.map((_, index) => 4 + index * 2);
  const action = options.script
    ? '/OpenAction << /S /JavaScript /JS (app.launchURL\\("https://example.com/opened"\\)) >>'
    : '';
  const link = options.script
    ? '/Annots [<< /Type /Annot /Subtype /Link /Rect [0 0 595 842] /A << /S /URI /URI (https://example.com/link) >> >>]'
    : '';
  const objects = [
    `<< /Type /Catalog /Pages 2 0 R ${action} >>`,
    `<< /Type /Pages /Count ${String(pages.length)} /Kids [${pageNumbers.map((n) => `${String(n)} 0 R`).join(' ')}] >>`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
  ];
  pages.forEach((lines, index) => {
    objects.push(
      `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents ${String(5 + index * 2)} 0 R ${link} >>`,
      pageText(lines),
    );
  });
  return document(name, objects);
}

/** A PDF that asks for a password before it shows anything. */
export function lockedPdf(name: string): PdfTestFile {
  const key = '0123456789abcdef'.repeat(4);
  return document(
    name,
    ['<< /Type /Catalog /Pages 2 0 R >>', '<< /Type /Pages /Count 0 /Kids [] >>'],
    `/ID [<00> <00>] /Encrypt << /Filter /Standard /V 1 /R 2 /P -4 /O <${key}> /U <${key}> >> `,
  );
}
