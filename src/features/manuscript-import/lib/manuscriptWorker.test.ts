// @vitest-environment node
/**
 * Tests for reading a manuscript in the background, with the files Sam asked for (story S1-E3-31):
 * locked, renamed, far too large when unpacked, and with parts that lead elsewhere.
 */
import JSZip from 'jszip';
import { beforeAll, describe, expect, it, vi } from 'vitest';

import type { ManuscriptAnswer } from './manuscriptFile';
import type { ManuscriptOrder } from './manuscriptWorker';

const WORD_NAMESPACE = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const LINK_TYPES = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

// Members' browsers get mammoth's browser build, so the tests read with that one too.
vi.mock('mammoth', () => vi.importActual('mammoth/mammoth.browser.js'));

let readOrder: (order: ManuscriptOrder) => Promise<ManuscriptAnswer>;

beforeAll(async () => {
  // A worker's own "self", which Node doesn't have.
  vi.stubGlobal('self', { addEventListener: vi.fn(), postMessage: vi.fn() });
  ({ readOrder } = await import('./manuscriptWorker'));
});

/** A Word file with this body; other parts can be added or replaced. */
async function wordFile(body: string, otherParts: Record<string, string> = {}) {
  const zip = new JSZip();
  const parts: Record<string, string> = {
    '[Content_Types].xml':
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">' +
      '<Default Extension="xml" ContentType="application/xml"/>' +
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
    '_rels/.rels': `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="${LINK_TYPES}/officeDocument" Target="word/document.xml"/></Relationships>`,
    'word/document.xml': `<w:document xmlns:w="${WORD_NAMESPACE}" xmlns:r="${LINK_TYPES}" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><w:body>${body}</w:body></w:document>`,
    ...otherParts,
  };
  for (const [name, text] of Object.entries(parts)) zip.file(name, text);
  return zip.generateAsync({ type: 'uint8array', compression: 'DEFLATE' });
}

/** A paragraph of a Word file. */
const paragraph = (words: string) => `<w:p><w:r><w:t>${words}</w:t></w:r></w:p>`;

/** Reads bytes as a file with this ending. */
const read = (bytes: Uint8Array, ending = '.docx') =>
  readOrder({ bytes, ending, languageCode: 'en' });

/** The HTML of a Word file that was read, or the problem. */
async function htmlOf(bytes: Uint8Array) {
  const answer = await read(bytes);
  if (answer.result === 'problem') return answer.problem;
  return answer.manuscript.form === 'html' ? answer.manuscript.html : 'not a Word file';
}

const bytesOf = (text: string) => new TextEncoder().encode(text);

describe('reading a Word file', () => {
  it('gives its text, with "<" as a letter', async () => {
    expect(await htmlOf(await wordFile(paragraph('1 &lt; 2')))).toBe('<p>1 &lt; 2</p>');
  });

  it('leaves out deleted words, hidden words, comments and pictures, and counts them', async () => {
    const body =
      '<w:p><w:r><w:t>Kept</w:t></w:r><w:del><w:r><w:delText>deleted</w:delText></w:r></w:del>' +
      '<w:r><w:rPr><w:vanish/></w:rPr><w:t>hidden</w:t></w:r>' +
      '<w:r><w:commentReference w:id="0"/></w:r><w:r><w:drawing><a:blip r:embed="rId9"/></w:drawing></w:r></w:p>';
    const comments = `<w:comments xmlns:w="${WORD_NAMESPACE}"><w:comment w:id="0">${paragraph('a remark')}</w:comment></w:comments>`;
    const answer = await read(await wordFile(body, { 'word/comments.xml': comments }));
    expect(answer).toEqual({
      result: 'read',
      manuscript: { form: 'html', html: '<p>Kept</p>' },
      leftOut: { pictures: 1, comments: 1, hasDeletedText: true },
    });
  });

  it('leaves hidden words out of footnotes and endnotes too', async () => {
    const mark = (kind: string) => `<w:r><w:${kind}Reference w:id="2"/></w:r>`;
    const notes = (kind: string) =>
      `<w:${kind}s xmlns:w="${WORD_NAMESPACE}"><w:${kind} w:id="2"><w:p><w:r><w:t>Shown</w:t></w:r><w:r><w:rPr><w:vanish/></w:rPr><w:t>hidden</w:t></w:r></w:p></w:${kind}></w:${kind}s>`;
    const link = (kind: string) =>
      `<Relationship Id="${kind}" Type="${LINK_TYPES}/${kind}s" Target="${kind}s.xml"/>`;
    const body = `<w:p><w:r><w:t>Words</w:t></w:r>${mark('footnote')}${mark('endnote')}</w:p>`;
    const html = await htmlOf(
      await wordFile(body, {
        'word/_rels/document.xml.rels': `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">${link('footnote')}${link('endnote')}</Relationships>`,
        'word/footnotes.xml': notes('footnote'),
        'word/endnotes.xml': notes('endnote'),
      }),
    );
    expect(html.match(/Shown/g)).toHaveLength(2);
    expect(html).not.toContain('hidden');
  });

  it('leaves out words that a style hides, also through the style it is based on', async () => {
    const style = (type: string, id: string, inside: string) =>
      `<w:style w:type="${type}" w:styleId="${id}"><w:name w:val="${id}"/>${inside}</w:style>`;
    const hides = '<w:rPr><w:vanish/></w:rPr>';
    const shows = '<w:rPr><w:vanish w:val="0"/></w:rPr>';
    const styles = `<w:styles xmlns:w="${WORD_NAMESPACE}">${[
      style('paragraph', 'Secret', hides),
      style('paragraph', 'SecretChild', '<w:basedOn w:val="Secret"/>'),
      style('paragraph', 'OpenChild', `<w:basedOn w:val="Secret"/>${shows}`),
      style('character', 'Note', hides),
      style('character', 'NoteChild', '<w:basedOn w:val="Note"/>'),
      // Two styles that lead to each other, as in a broken file.
      style('paragraph', 'RoundA', '<w:basedOn w:val="RoundB"/>'),
      style('paragraph', 'RoundB', '<w:basedOn w:val="RoundA"/>'),
    ].join('')}</w:styles>`;
    const run = (text: string, look = '') =>
      `<w:r>${look === '' ? '' : `<w:rPr>${look}</w:rPr>`}<w:t>${text}</w:t></w:r>`;
    const styled = (id: string, runs: string) =>
      `<w:p><w:pPr><w:pStyle w:val="${id}"/></w:pPr>${runs}</w:p>`;
    const body = [
      styled('Secret', run('hidden one')),
      styled('SecretChild', run('hidden two') + run('Shown one', '<w:vanish w:val="0"/>')),
      styled('OpenChild', run('Shown two')),
      styled('RoundA', run('Shown three')),
      `<w:p>${run('Shown four')}${run('hidden three', '<w:rStyle w:val="NoteChild"/>')}</w:p>`,
    ].join('');
    expect(await htmlOf(await wordFile(body, { 'word/styles.xml': styles }))).toBe(
      '<p>Shown one</p><p>Shown two</p><p>Shown three</p><p>Shown four</p>',
    );
  });

  it('keeps words that were hidden only before a tracked change, or beside a hidden mark', async () => {
    const wasHidden =
      '<w:r><w:rPr><w:rPrChange w:id="1"><w:rPr><w:vanish/></w:rPr></w:rPrChange></w:rPr><w:t>Shown</w:t></w:r>';
    const body = `<w:p>${wasHidden}</w:p><w:p><w:pPr><w:rPr><w:vanish/></w:rPr></w:pPr><w:r><w:t>too</w:t></w:r></w:p>`;
    expect(await htmlOf(await wordFile(body))).toBe('<p>Shown</p><p>too</p>');
  });

  it('keeps a drawn line as a scene break', async () => {
    const line =
      '<w:p><w:r><w:pict><v:rect style="width:0" o:hralign="center" o:hr="t"/></w:pict></w:r></w:p>';
    const body = `${paragraph('Before')}${line}${paragraph('After')}`;
    expect(await htmlOf(await wordFile(body))).toBe('<p>Before</p><p>* * *</p><p>After</p>');
  });

  it('keeps the line that Word makes from --- as a scene break', async () => {
    const line = '<w:pBdr><w:bottom w:val="single" w:sz="6" w:space="1" w:color="auto"/></w:pBdr>';
    const body = `<w:p><w:pPr>${line}</w:pPr><w:r><w:t>Before</w:t></w:r></w:p>${paragraph('After')}`;
    expect(await htmlOf(await wordFile(body))).toBe('<p>Before</p><p>* * *</p><p>After</p>');
  });

  it('keeps the line and the quote of LibreOffice', async () => {
    const styled = (style: string, text: string) =>
      `<w:p><w:pPr><w:pStyle w:val="${style}"/></w:pPr><w:r><w:t>${text}</w:t></w:r></w:p>`;
    const styles = `<w:styles xmlns:w="${WORD_NAMESPACE}"><w:style w:type="paragraph" w:styleId="HorizontalLine"><w:name w:val="Horizontal Line"/></w:style><w:style w:type="paragraph" w:styleId="BlockQuotation"><w:name w:val="Block Quotation"/></w:style></w:styles>`;
    const body = `${styled('BlockQuotation', 'Said')}${styled('HorizontalLine', '')}`;
    expect(await htmlOf(await wordFile(body, { 'word/styles.xml': styles }))).toBe(
      '<blockquote><p>Said</p></blockquote><p>* * *</p>',
    );
  });

  it('opens no address, not even for a linked picture', async () => {
    const fetchSpy = vi.spyOn(globalThis, 'fetch');
    const body = `${paragraph('Words')}<w:p><w:r><w:drawing><a:blip r:link="rId9"/></w:drawing></w:r></w:p>`;
    const links = `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId9" Type="${LINK_TYPES}/image" Target="https://example.com/a.png" TargetMode="External"/></Relationships>`;
    expect(await htmlOf(await wordFile(body, { 'word/_rels/document.xml.rels': links }))).toBe(
      '<p>Words</p>',
    );
    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it('stops at a file that unpacks to more than the limit', async () => {
    const huge = await wordFile(paragraph('a'.repeat(26 * 1024 * 1024)));
    expect(huge.length).toBeLessThan(200_000);
    expect(await htmlOf(huge)).toBe('tooLong');
  }, 30_000);

  it('stops at a small file that names one long link again and again', async () => {
    const body = '<w:p><w:hyperlink r:id="rId9"><w:r><w:t>a</w:t></w:r></w:hyperlink></w:p>'.repeat(
      300,
    );
    const links = `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId9" Type="${LINK_TYPES}/hyperlink" Target="https://example.com/${'a'.repeat(100_000)}" TargetMode="External"/></Relationships>`;
    const small = await wordFile(body, { 'word/_rels/document.xml.rels': links });
    expect(small.length).toBeLessThan(10_000);
    expect(await read(small)).toEqual({ result: 'problem', problem: 'tooLong' });
  }, 30_000);

  it('stops at the limit even when the zip file gives a false size', async () => {
    const huge = await wordFile(paragraph('a'.repeat(26 * 1024 * 1024)));
    const view = new DataView(huge.buffer, huge.byteOffset, huge.length);
    // Every entry in the list at the end says "10 bytes" as its unpacked size.
    for (let place = 0; place < huge.length - 28; place += 1) {
      if (view.getUint32(place, true) === 0x02014b50) view.setUint32(place + 24, 10, true);
    }
    expect(['tooLong', 'broken']).toContain(await htmlOf(huge));
  }, 30_000);

  it('refuses a part that defines its own entities', async () => {
    const text = `<!DOCTYPE x [<!ENTITY a "aaaa">]><w:document xmlns:w="${WORD_NAMESPACE}"><w:body>${paragraph('&amp;a;')}</w:body></w:document>`;
    expect(await htmlOf(await wordFile('', { 'word/document.xml': text }))).toBe('broken');
  });

  it('refuses a main text in another place', async () => {
    const links = `<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="${LINK_TYPES}/officeDocument" Target="word/media/image1.xml"/></Relationships>`;
    expect(await htmlOf(await wordFile(paragraph('Words'), { '_rels/.rels': links }))).toBe(
      'broken',
    );
  });

  it('refuses a file with more parts than a book has', async () => {
    const many = Object.fromEntries(
      Array.from({ length: 2_001 }, (_, index) => [`word/media/${index}.txt`, '']),
    );
    expect(await htmlOf(await wordFile(paragraph('Words'), many))).toBe('tooLong');
  });
});

describe('a file that can not be read', () => {
  it('with a password says so', async () => {
    const start = Uint8Array.from([0xd0, 0xcf, 0x11, 0xe0, 0, 0]);
    const name = Uint8Array.from(
      Array.from('EncryptedPackage').flatMap((a) => [a.charCodeAt(0), 0]),
    );
    const locked = new Uint8Array([...start, ...name]);
    expect(await read(locked)).toEqual({ result: 'problem', problem: 'password' });
  });

  it('from old Word (.doc) is another kind', async () => {
    const old = Uint8Array.from([0xd0, 0xcf, 0x11, 0xe0, 0, 0, 1, 2]);
    expect(await read(old, '.doc')).toEqual({ result: 'problem', problem: 'kind' });
  });

  it('is a program with the name of a text file', async () => {
    const program = Uint8Array.from([0x4d, 0x5a, 0x90, 0, 3, 0, 0, 0]);
    for (const ending of ['.docx', '.txt', '.md']) {
      expect(await read(program, ending)).toEqual({ result: 'problem', problem: 'unknown' });
    }
  });

  it('is a zip file without a Word text, such as a Pages file', async () => {
    const zip = new JSZip().file('Index/Document.iwa', 'x');
    const bytes = await zip.generateAsync({ type: 'uint8array' });
    expect(await read(bytes, '.pages')).toEqual({ result: 'problem', problem: 'kind' });
  });

  it('is cut off in the middle', async () => {
    const whole = await wordFile(paragraph('Words'));
    expect(await htmlOf(whole.slice(0, whole.length / 2))).toBe('broken');
  });
});

describe('reading a text file', () => {
  it('keeps the letters of an older Romanian file', async () => {
    // "și" in windows-1250: 0xBA is ş.
    const bytes = Uint8Array.from([0xba, 0x69]);
    const answer = await readOrder({ bytes, ending: '.txt', languageCode: 'ro' });
    const blocks = [{ type: 'paragraph', content: [{ type: 'text', text: 'și' }] }];
    expect(answer).toMatchObject({
      manuscript: { form: 'sections', sections: [{ heading: null, blocks }] },
    });
  });

  it('cuts a Markdown file here in the worker, so a strange one never stops the page', async () => {
    expect(await read(bytesOf('# Rain\n\n![A cloud](a.png)\n\nIt rained.'), '.md')).toMatchObject({
      manuscript: { form: 'sections', sections: [{ heading: null }, { heading: 'Rain' }] },
      leftOut: { pictures: 1 },
    });
  });
});
