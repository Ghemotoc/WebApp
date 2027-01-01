/** Tests for finding the chapters of a manuscript (story S1-E3-31). */
import { describe, expect, it } from 'vitest';

import { editorDocumentToMarkdown } from '@/features/writing/lib/chapterMarkdown';

import { chapterWordsFor, readChapterLine } from './chapterLine';
import { findChapters } from './findChapters';
import { nothingLeftOut } from './manuscriptFile';
import { manuscriptSections } from './manuscriptSections';
import { markdownSections, picturesIn, plainTextSections } from './textSections';

/** The title a line gives, or null when it starts no chapter. */
function titleIn(line: string, languageCode = 'eng', isHeading = false) {
  return readChapterLine(line, chapterWordsFor(languageCode), isHeading)?.title ?? null;
}

/** The chapters of a plain text as [title, text]. */
function chaptersOf(text: string, languageCode = 'en') {
  const sections = plainTextSections(text);
  return asText(findChapters(sections, languageCode).chapters);
}

/** The chapters of a Word file's HTML as [title, text]. */
async function chaptersOfHtml(html: string, languageCode = 'en') {
  const rest = () => Promise.resolve();
  const { sections } = await manuscriptSections({ form: 'html', html }, nothingLeftOut, rest);
  return asText(findChapters(sections, languageCode).chapters);
}

/** Chapters as [title, Markdown]. */
function asText(chapters: ReturnType<typeof findChapters>['chapters']) {
  return chapters.map(({ title, blocks }) => [
    title,
    editorDocumentToMarkdown({ type: 'doc', content: blocks }).trim(),
  ]);
}

describe('a line that starts a chapter', () => {
  it.each([
    ['Chapter 7', 'en', ''],
    ['CHAPTER SEVEN', 'en', ''],
    ['Chapter Twenty-One: The long night', 'en', 'The long night'],
    ['Chapter 7. The long night', 'en', 'The long night'],
    ['Chapter 7 The Long Night', 'en', 'The Long Night'],
    ['Ch. 3', 'en', ''],
    ['Epilogue', 'en', 'Epilogue'],
    ['CAPITOLUL VII: Chioșcul', 'ro', 'Chioșcul'],
    ['Capitolul doi', 'ro', ''],
    ['Kapitel 3 – Hemma', 'sv', 'Hemma'],
    ['2. kapittel', 'nb', ''],
    ['3. Kapitel: Der Brief', 'de', 'Der Brief'],
    ['Chapitre premier', 'fr', ''],
    ['CAPITULO 4', 'es', ''],
    ['Capitolo I', 'it', ''],
    ['Capítulo Um dia de chuva', 'pt', 'Um dia de chuva'],
    ['Chapter 2', 'hu', ''],
  ])('"%s" (%s) gives the title "%s"', (line, languageCode, title) => {
    expect(titleIn(line, languageCode)).toBe(title);
  });

  it.each([
    'Chapter 7 was the hardest to write.',
    'Chapter one was the hardest to write.',
    'Chapters come and go',
    'Ch. was all she wrote',
    'The chapter ended',
    'Prologue to a long life',
    '',
  ])('"%s" starts no chapter', (line) => {
    expect(titleIn(line)).toBeNull();
  });
});

describe('the chapters of a text file', () => {
  it('start at each chapter line', () => {
    expect(chaptersOf('Chapter 1\n\nIt rained.\n\nChapter 2: Home\n\nIt stopped.')).toEqual([
      ['', 'It rained.'],
      ['Home', 'It stopped.'],
    ]);
  });

  it('keep the text before the first one as a chapter', () => {
    expect(chaptersOf('For my sister.\n\nChapter 1\n\nIt rained.')).toEqual([
      ['', 'For my sister.'],
      ['', 'It rained.'],
    ]);
  });

  it('do not start in a contents list', () => {
    const list = 'Chapter 1: Rain\nChapter 2: Sun\nChapter 3: Snow';
    const book = list
      .split('\n')
      .map((line) => `${line}\n\nSome text.`)
      .join('\n\n');
    const long = `${'A very long line. '.repeat(10)}`;
    const chapters = chaptersOf(`${list}\n\n${book}\n\n${long}`);
    expect(chapters.map(([title]) => title)).toEqual(['', 'Rain', 'Sun', 'Snow']);
    expect(chapters[0]?.[1]).toContain('Chapter 3: Snow');
  });

  it('do not start at lines with a page number', () => {
    const found = chaptersOf('Chapter 1 ..... 5\n\nChapter 2\t17\n\nChapter 1\n\nIt rained.');
    expect(found).toHaveLength(2);
    expect(found[1]).toEqual(['', 'It rained.']);
  });

  it('join lines that a program cut, also right under the heading', () => {
    const cut =
      'Chapter 1\nIt rained all night and all day, and the river rose until\nthe bridge was gone and nobody in the village could get\nhome.';
    expect(chaptersOf(cut)).toEqual([
      [
        '',
        'It rained all night and all day, and the river rose until the bridge was gone and nobody in the village could get home.',
      ],
    ]);
  });

  it('are one chapter when there is no heading', () => {
    const sections = plainTextSections('It rained.\n\n* * *\n\nIt stopped.');
    const { chapters, hasHeadings } = findChapters(sections, 'en');
    expect(hasHeadings).toBe(false);
    expect(chapters).toHaveLength(1);
    expect(chapters[0]?.blocks[1]?.type).toBe('horizontalRule');
  });

  it('are found at once in a file with one very long line of dots', () => {
    const start = performance.now();
    expect(chaptersOf(`${'.'.repeat(400_000)}x\n\nChapter 1\n\nIt rained.`)).toHaveLength(2);
    // Without the limit on a heading's length this takes minutes.
    expect(performance.now() - start).toBeLessThan(5_000);
  });

  it('are none when the file holds only spaces', () => {
    expect(chaptersOf(' \n\n \n')).toEqual([]);
  });
});

describe('the chapters of a Word file', () => {
  it('start at each Heading 1', async () => {
    expect(
      await chaptersOfHtml('<h1>Rain</h1><p>One.</p><h1>Chapter 2: Sun</h1><p>Two.</p>'),
    ).toEqual([
      ['Rain', 'One.'],
      ['Sun', 'Two.'],
    ]);
  });

  it('take the title from the heading under "Chapter 1"', async () => {
    const html =
      '<p>Chapter 1</p><h1>Rain</h1><p>One.</p><h1>Chapter 2</h1><h2>Sun</h2><p>Two.</p>';
    expect(await chaptersOfHtml(html)).toEqual([
      ['Rain', 'One.'],
      ['Sun', 'Two.'],
    ]);
  });

  it('keep the words of a heading that has no text', async () => {
    const html = '<h1>Part one</h1><h1>Rain</h1><p>One.</p><h1>The end</h1>';
    expect(await chaptersOfHtml(html)).toEqual([['Rain', '## Part one\n\nOne.\n\n## The end']]);
  });

  it('keep "Part one" in the text of the chapter under it', async () => {
    const html = '<h1>Part one</h1><h1>Chapter 1</h1><p>One.</p>';
    expect(await chaptersOfHtml(html)).toEqual([['', '## Part one\n\nOne.']]);
  });

  it('cut a very long title and keep the whole heading in the text', async () => {
    const heading = 'word '.repeat(60).trim();
    const [chapter] = await chaptersOfHtml(`<h1>${heading}</h1><p>One.</p>`);
    expect(chapter?.[0]?.length).toBeLessThanOrEqual(200);
    expect(chapter?.[1]).toContain(heading);
  });

  it('keep each footnote in its own chapter', async () => {
    const html =
      '<h1>Rain<sup><a href="#footnote-1" id="footnote-ref-1">[1]</a></sup></h1><p>One.</p>' +
      '<h1>Sun</h1><p>Two<sup><a href="#footnote-2" id="footnote-ref-2">[2]</a></sup>.</p>' +
      '<ol><li id="footnote-1"><p>First note. <a href="#footnote-ref-1">↑</a></p></li>' +
      '<li id="footnote-2"><p>Second note. <a href="#footnote-ref-2">↑</a></p></li></ol>';
    const [rain, sun] = await chaptersOfHtml(html);
    expect(rain?.[0]).toBe('Rain');
    expect(rain?.[1]).toContain('First note.');
    expect(sun?.[1]).toContain('Second note.');
    expect(sun?.[1]).not.toContain('↑');
  });

  it('drop a script link and a linked picture, and keep their words', async () => {
    const html =
      '<h1>Rain</h1><p><a href="javascript:alert(1)">Press</a> 1 &lt; 2 ' +
      '<img src="https://example.com/a.png" onerror="alert(1)"></p><script>alert(1)</script>';
    const [chapter] = await chaptersOfHtml(html);
    expect(chapter?.[1]).toContain('Press 1');
    expect(chapter?.[1]).not.toMatch(/javascript|example\.com|alert/);
  });
});

describe('the chapters of a Markdown file', () => {
  it('start at each "# " heading', () => {
    const markdown =
      '# Rain\n\nIt *rained*.\n\n![A cloud](cloud.png)\n\n# Chapter 2\n\nIt stopped.';
    expect(picturesIn(markdown)).toBe(1);
    const sections = markdownSections(markdown);
    const chapters = asText(findChapters(sections, 'en').chapters);
    expect(chapters[0]?.[0]).toBe('Rain');
    expect(chapters[0]?.[1]).toContain('It *rained*.');
    expect(chapters[1]).toEqual(['', 'It stopped.']);
  });
});
