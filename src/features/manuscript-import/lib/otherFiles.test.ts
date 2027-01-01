// @vitest-environment node
/**
 * Tests for reading .odt, .rtf and .epub files in the background, with the broken and hostile files
 * Sam asked for (story S1-E3-32).
 */
import JSZip from 'jszip';
import { beforeAll, describe, expect, it, vi } from 'vitest';

import type { ManuscriptAnswer } from './manuscriptFile';
import type { ManuscriptOrder } from './manuscriptWorker';

const KINDS = {
  odt: 'application/vnd.oasis.opendocument.text',
  epub: 'application/epub+zip',
};

let readOrder: (order: ManuscriptOrder) => Promise<ManuscriptAnswer>;

beforeAll(async () => {
  // A worker's own "self", which Node doesn't have.
  vi.stubGlobal('self', { addEventListener: vi.fn(), postMessage: vi.fn() });
  ({ readOrder } = await import('./manuscriptWorker'));
});

/** Puts parts into a zip file. */
async function zipOf(parts: Record<string, string>) {
  const zip = new JSZip();
  for (const [name, text] of Object.entries(parts)) zip.file(name, text);
  return zip.generateAsync({ type: 'uint8array', compression: 'DEFLATE' });
}

/** An OpenDocument text with this body; other parts can be added or replaced. */
function odtFile(body: string, styles = '', otherParts: Record<string, string> = {}) {
  return zipOf({
    mimetype: KINDS.odt,
    'content.xml': `<office:document-content><office:automatic-styles>${styles}</office:automatic-styles><office:body><office:text>${body}</office:text></office:body></office:document-content>`,
    ...otherParts,
  });
}

/** A book with these pages in order; other parts can be added or replaced. */
function epubFile(pages: string[], otherParts: Record<string, string> = {}) {
  const names = pages.map((_, index) => `p${index + 1}.xhtml`);
  const items = names.map(
    (name) => `<item id="${name}" href="${name}" media-type="application/xhtml+xml"/>`,
  );
  const order = names.map((name) => `<itemref idref="${name}"/>`);
  return zipOf({
    mimetype: KINDS.epub,
    'META-INF/container.xml':
      '<container><rootfiles><rootfile full-path="OEBPS/book.opf"/></rootfiles></container>',
    'OEBPS/book.opf': `<package><metadata><dc:creator>Secret Author</dc:creator></metadata><manifest><item id="css" href="a.css" media-type="text/css"/>${items.join('')}</manifest><spine>${order.join('')}</spine></package>`,
    'OEBPS/a.css': '.b { font-weight: bold }',
    ...Object.fromEntries(
      pages.map((page, index) => [
        `OEBPS/p${index + 1}.xhtml`,
        `<html><body>${page}</body></html>`,
      ]),
    ),
    ...otherParts,
  });
}

const bytesOf = (text: string) => new TextEncoder().encode(text);

/** Reads bytes as a file with this ending. */
const read = (bytes: Uint8Array, ending: string) =>
  readOrder({ bytes, ending, languageCode: 'en' });

/** The HTML of a file that was read, or the problem. */
async function htmlOf(bytes: Uint8Array, ending: string) {
  const answer = await read(bytes, ending);
  if (answer.result === 'problem') return answer.problem;
  return answer.manuscript.form === 'html' ? answer.manuscript.html : answer.manuscript.form;
}

/** The HTML of an RTF file with this text. */
const rtfHtml = (text: string) => htmlOf(bytesOf(`{\\rtf1\\ansi ${text}}`), '.rtf');

/** A paragraph of an OpenDocument text. */
const line = (words: string, style = '') => `<text:p text:style-name="${style}">${words}</text:p>`;

describe('reading an OpenDocument file', () => {
  it('keeps headings, bold, italic, quotes, lists, links and lines between scenes', async () => {
    const styles =
      '<style:style style:name="B" style:family="text"><style:text-properties fo:font-weight="bold"/></style:style>' +
      '<style:style style:name="I" style:family="text"><style:text-properties fo:font-style="italic"/></style:style>' +
      '<style:style style:name="Quotations" style:family="paragraph"/>' +
      '<style:style style:name="Horizontal_20_Line" style:family="paragraph"/>';
    const body =
      '<text:h text:outline-level="1">Rain</text:h>' +
      line(
        'A <text:span text:style-name="B">bold</text:span> <text:span text:style-name="I">cat</text:span> &amp; <text:a xlink:href="https://example.com/">a link</text:a>',
      ) +
      line('Said', 'Quotations') +
      `<text:list><text:list-item>${line('one')}</text:list-item></text:list>` +
      line('', 'Horizontal_20_Line');
    expect(await htmlOf(await odtFile(body, styles), '.odt')).toBe(
      '<h1>Rain</h1><p>A <strong>bold</strong> <em>cat</em> &amp; <a href="https://example.com/">a link</a></p>' +
        '<blockquote><p>Said</p></blockquote><ul><li><p>one</p></li></ul><p>* * *</p>',
    );
  });

  it('keeps the line that LibreOffice makes from --- as a scene break', async () => {
    const styles =
      '<style:style style:name="P1" style:family="paragraph" style:parent-style-name="Standard">' +
      '<style:paragraph-properties fo:padding="0.05cm" fo:border-left="none" fo:border-right="none" fo:border-top="none" fo:border-bottom="0.5pt solid #000000"/>' +
      '</style:style>';
    const body = line('It rained.', 'P1') + line('It stopped.');
    expect(await htmlOf(await odtFile(body, styles), '.odt')).toBe(
      '<p>It rained.</p><p>* * *</p><p>It stopped.</p>',
    );
  });

  it('leaves out deleted words, hidden words, comments, pictures and the contents list', async () => {
    const styles =
      '<style:style style:name="H" style:family="text"><style:text-properties text:display="none"/></style:style>';
    const body =
      `<text:tracked-changes><text:changed-region><text:deletion>${line('deleted')}</text:deletion></text:changed-region></text:tracked-changes>` +
      `<text:table-of-content>${line('contents')}</text:table-of-content>` +
      line(
        `Kept<office:annotation><dc:creator>A name</dc:creator>${line('a remark')}</office:annotation>` +
          '<text:span text:style-name="H">hidden</text:span><draw:frame><draw:image xlink:href="https://example.com/a.png"/><svg:title>a picture</svg:title></draw:frame>',
      );
    expect(await read(await odtFile(body, styles), '.odt')).toEqual({
      result: 'read',
      manuscript: { form: 'html', html: '<p>Kept</p>' },
      leftOut: { pictures: 1, comments: 1, hasDeletedText: true },
    });
  });

  it('leaves out a hidden paragraph with its note, and a section that a condition hides', async () => {
    const note = (words: string) =>
      `<text:note><text:note-citation>1</text:note-citation><text:note-body><text:p>${words}</text:p></text:note-body></text:note>`;
    const section = (isHidden: string) =>
      `<text:section text:display="condition" text:is-hidden="${isHidden}">${line(`Section ${isHidden}`)}</text:section>`;
    const body =
      line('Kept') +
      line(`Secret${note('Secret note')}<text:hidden-paragraph text:is-hidden="true"/>`) +
      line(`Shown${note('A note')}<text:hidden-paragraph text:is-hidden="false"/>`) +
      section('true') +
      section('false');
    expect(await htmlOf(await odtFile(body), '.odt')).toBe(
      '<p>Kept</p><p>Shown<sup><a href="#footnote-2" id="footnote-ref-2">2</a></sup></p>' +
        '<p>Section false</p><ol><li id="footnote-2"><p>A note</p></li></ol>',
    );
  });

  it("keeps italics when the file's next style is a list's bullet", async () => {
    const styles =
      '<style:style style:name="T1" style:family="text"><style:text-properties fo:font-style="italic"/></style:style>' +
      '<text:list-style style:name="L1"><text:list-level-style-bullet text:level="1"><style:text-properties style:font-name="OpenSymbol" fo:font-weight="bold"/></text:list-level-style-bullet></text:list-style>';
    const body = '<text:p>We <text:span text:style-name="T1">never</text:span> left.</text:p>';
    expect(await htmlOf(await odtFile(body, styles), '.odt')).toBe(
      '<p>We <em>never</em> left.</p>',
    );
  });

  it('puts a footnote where the Word reader puts it', async () => {
    const note = `<text:note><text:note-citation>1</text:note-citation><text:note-body>${line('A note.')}</text:note-body></text:note>`;
    expect(await htmlOf(await odtFile(line(`Words${note}.`)), '.odt')).toBe(
      '<p>Words<sup><a href="#footnote-1" id="footnote-ref-1">1</a></sup>.</p><ol><li id="footnote-1"><p>A note.</p></li></ol>',
    );
  });

  it('drops the address of a link that could run something', async () => {
    const body = line('<text:a xlink:href="javascript:alert(1)">words</text:a>');
    expect(await htmlOf(await odtFile(body), '.odt')).toBe('<p>words</p>');
  });

  it('with a password says so', async () => {
    const locked = await odtFile('', '', {
      'META-INF/manifest.xml':
        '<manifest:file-entry><manifest:encryption-data/></manifest:file-entry>',
    });
    expect(await htmlOf(locked, '.odt')).toBe('password');
  });

  it('refuses its own entities, and tags that do not fit into each other', async () => {
    const entities = await odtFile('', '', {
      'content.xml': '<!DOCTYPE x [<!ENTITY a "aa">]><x/>',
    });
    expect(await htmlOf(entities, '.odt')).toBe('broken');
    expect(await htmlOf(await odtFile('<text:p>Words</text:h>'), '.odt')).toBe('broken');
  });

  it('stops at a file that unpacks to more than the limit', async () => {
    const huge = await odtFile(line('a'.repeat(26 * 1024 * 1024)));
    expect(huge.length).toBeLessThan(200_000);
    expect(await htmlOf(huge, '.odt')).toBe('tooLong');
  }, 30_000);

  it('stops when one long link would be written again and again', async () => {
    const styles =
      '<style:style style:name="B" style:family="text"><style:text-properties fo:font-weight="bold"/></style:style>';
    const words = 'a<text:span text:style-name="B">b</text:span>'.repeat(150);
    const link = `<text:a xlink:href="https://example.com/${'a'.repeat(100_000)}">${words}</text:a>`;
    const small = await odtFile(line(link), styles);
    expect(small.length).toBeLessThan(10_000);
    expect(await htmlOf(small, '.odt')).toBe('tooLong');
  }, 30_000);
});

describe('reading an RTF file', () => {
  it('keeps headings, bold, italic, links and line breaks', async () => {
    const styles = '{\\stylesheet{\\s1\\outlinelevel0 heading 1;}}';
    const link = '{\\field{\\*\\fldinst HYPERLINK "https://example.com/"}{\\fldrslt a link}}';
    expect(
      await rtfHtml(
        `${styles}\\pard\\s1 Rain\\par\\pard\\plain A {\\b bold} {\\i cat}\\line ${link}\\par`,
      ),
    ).toBe(
      '<h1>Rain</h1><p>A <strong>bold</strong> <em>cat</em><br><a href="https://example.com/">a link</a></p>',
    );
  });

  it('reads letters of every alphabet', async () => {
    // The fonts say: Cyrillic (204) and Japanese (128). "\uc1" gives one "?" for older programs.
    const fonts = '{\\fonttbl{\\f1\\fcharset204 A;}{\\f2\\fcharset128 B;}}';
    expect(
      await rtfHtml(
        `${fonts}caf\\'e9 {\\f1 \\'ea\\'ee\\'f2} {\\f2 \\'94\\'4c} \\uc1\\u537?i \\u-10179?\\u-8704?\\par`,
      ),
    ).toBe('<p>café кот 猫 și 😀</p>');
  });

  it('leaves out deleted words, hidden words, comments, pictures, headers and the author', async () => {
    const text =
      '{\\info{\\author Secret Author}}{\\header Top\\par}{\\footer Bottom\\par}' +
      'Kept{\\deleted deleted}{\\v hidden}{\\*\\atnid AB}{\\*\\annotation a remark}{\\pict ffd8ff}\\par';
    expect(await read(bytesOf(`{\\rtf1 ${text}}`), '.rtf')).toEqual({
      result: 'read',
      manuscript: { form: 'html', html: '<p>Kept</p>' },
      leftOut: { pictures: 1, comments: 1, hasDeletedText: true },
    });
  });

  it('drops the address of a link that could run something, and writes "<" as a letter', async () => {
    const link = '{\\field{\\*\\fldinst HYPERLINK "javascript:alert(1)"}{\\fldrslt <b>words</b>}}';
    expect(await rtfHtml(`${link}\\par`)).toBe('<p>&lt;b&gt;words&lt;/b&gt;</p>');
  });

  it('puts a footnote where the Word reader puts it', async () => {
    expect(await rtfHtml('Words{\\footnote A note.}.\\par')).toBe(
      '<p>Words<sup><a href="#footnote-1" id="footnote-ref-1">1</a></sup>.</p><ol><li id="footnote-1"><p>A note.</p></li></ol>',
    );
  });

  it('is read by what it is, also under the name of a Word file', async () => {
    expect(await htmlOf(bytesOf('{\\rtf1 Words\\par}'), '.doc')).toBe('<p>Words</p>');
  });

  it('stops at groups inside groups without an end', async () => {
    expect(await rtfHtml('{'.repeat(100_000))).toBe('broken');
  });

  it('counts the marks around the words too', async () => {
    // 24 MB of letters fit, and with their marks they would become 29 MB of HTML. Long pieces keep
    // the test short: the time goes to the number of pieces.
    const answer = await rtfHtml(`a{\\b ${'a'.repeat(80)}}`.repeat(300_000));
    expect(answer.slice(0, 20)).toBe('tooLong');
    // A busy computer may need more than the usual five seconds for so long a text.
  }, 20_000);
});

describe('reading an EPUB book', () => {
  it('gives its pages in reading order and its styles, never the author', async () => {
    const answer = await read(await epubFile(['<p>One<a id="x"/></p>', '<p>Two</p>']), '.epub');
    expect(answer).toMatchObject({
      result: 'read',
      manuscript: {
        form: 'pages',
        pages: [
          { name: 'OEBPS/p1.xhtml', html: '<html><body><p>One<a id="x"></a></p></body></html>' },
          { name: 'OEBPS/p2.xhtml' },
        ],
        styles: ['.b { font-weight: bold }'],
      },
    });
    expect(JSON.stringify(answer)).not.toContain('Secret Author');
  });

  it('that is locked against copying stays locked', async () => {
    const method = (name: string) =>
      `<encryption><enc:EncryptedData><enc:EncryptionMethod Algorithm="${name}"/></enc:EncryptedData></encryption>`;
    const withPart = (name: string, text: string) => epubFile(['<p>One</p>'], { [name]: text });
    const aes = method('http://www.w3.org/2001/04/xmlenc#aes128-cbc');
    expect(await htmlOf(await withPart('META-INF/encryption.xml', aes), '.epub')).toBe('locked');
    expect(await htmlOf(await withPart('META-INF/rights.xml', '<r/>'), '.epub')).toBe('locked');
    // A scrambled font doesn't lock the text.
    const font = method('http://www.idpf.org/2008/embedding');
    expect(await htmlOf(await withPart('META-INF/encryption.xml', font), '.epub')).toBe('pages');
  });

  it('opens no part outside its own pages', async () => {
    const list =
      '<package><manifest><item id="a" href="../../../etc/passwd" media-type="application/xhtml+xml"/><item id="b" href="https://example.com/b.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="a"/><itemref idref="b"/></spine></package>';
    const fetchSpy = vi.spyOn(globalThis, 'fetch');
    expect(await htmlOf(await epubFile([], { 'OEBPS/book.opf': list }), '.epub')).toBe('broken');
    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it('stops at pages that unpack to more than the limit together', async () => {
    const page = `<p>${'a'.repeat(9 * 1024 * 1024)}</p>`;
    expect(await htmlOf(await epubFile([page, page, page]), '.epub')).toBe('tooLong');
  }, 30_000);
});

describe('a file with the wrong name', () => {
  it('is a program: it is not read', async () => {
    const program = Uint8Array.from([0x4d, 0x5a, 0x90, 0, 3, 0, 0, 0]);
    for (const ending of ['.odt', '.rtf', '.epub', '.html']) {
      expect(await read(program, ending)).toEqual({ result: 'problem', problem: 'unknown' });
    }
  });

  it('is a web page saved as a Word file: it is read as a page', async () => {
    expect(await htmlOf(bytesOf('<html><body><p>Words</p></body></html>'), '.doc')).toBe('pages');
  });
});
