/**
 * Tests for a play's and a poem's layout in the PDF file (bundle LAYOUTS-5). The content tests read
 * the pdfmake content the converter makes; the last test builds a real PDF.
 */
import { describe, expect, it } from 'vitest';

import type { WordChapterLayout, WordLabels, WordStory } from '@/lib/word/wordTypes';

import { chapterTextToPdf } from './chapterTextToPdf';
import { castToPdf } from './layoutsToPdf';
import { storyToPdf } from './storyToPdf';

/** English labels, as the screen would pass them. */
const labels: WordLabels = {
  byLine: (writerName) => `By ${writerName}`,
  userId: 'User ID',
  created: 'Created',
  firstPublished: 'First published',
  lastUpdated: 'Last updated',
  lastPublished: 'Last published',
  notPublishedYet: 'Not published yet',
  status: 'Status',
  chapterNumber: (position) => `Chapter ${position}`,
  pictureMissing: (altText) => `Picture: ${altText}`,
  embedLine: (title) => `Music or video: ${title}`,
  embedMissing: 'Gone',
  characters: 'Characters',
};

const assets = { pictures: new Map(), embeds: new Map() };
const play: WordChapterLayout = { layout: 'play', poemAlignment: 'left' };
const step = ' '.repeat(4);

/** The converter's content for a chapter's text and layout. */
function contentOf(markdown: string, layout: WordChapterLayout): Record<string, unknown>[] {
  return chapterTextToPdf(markdown, { assets, labels }, layout) as unknown as Record<
    string,
    unknown
  >[];
}

/** The words of a piece of content, joined, wherever they sit inside it. */
function wordsIn(content: unknown): string {
  if (typeof content === 'string') return content;
  if (Array.isArray(content)) return content.map(wordsIn).join('');
  if (content === null || typeof content !== 'object') return '';
  const record = content as Record<string, unknown>;
  return ['text', 'stack', 'columns'].map((key) => wordsIn(record[key])).join('');
}

describe('a play in the PDF', () => {
  const script =
    '## Act one\n\n### The lift\n\n*A lift between floors.*\n\n**Mara:** Eleven.\n\n*She counts.*';

  it('centres the acts in capitals and the scenes', () => {
    const [act, scene] = contentOf(script, play);
    expect(wordsIn(act)).toBe('ACT ONE');
    expect(act).toMatchObject({ style: 'heading2', alignment: 'center' });
    expect(scene).toMatchObject({ style: 'heading3', alignment: 'center' });
  });

  it('puts the name in bold capitals in a column beside the line', () => {
    const speech = contentOf(script, play)[3];
    expect(speech?.columns).toEqual([
      { width: 108, text: [{ text: 'MARA', bold: true }] },
      { width: '*', text: [{ text: 'Eleven.', bold: false, italics: false }] },
    ]);
  });

  it('draws directions in italics, centring the one that opens a scene', () => {
    const content = contentOf(script, play);
    expect(content[2]).toMatchObject({ alignment: 'center' });
    expect(content[4]).toMatchObject({ margin: [108, 0, 0, 6] });
    expect(JSON.stringify(content[4])).toContain('"italics":true');
  });

  it('lists the cast under its heading', () => {
    const cast = castToPdf([{ name: 'Mara', note: 'sings alto' }], 'Characters');
    expect(wordsIn(cast)).toBe('CharactersMARA sings alto');
    expect(castToPdf([], 'Characters')).toEqual([]);
  });
});

describe('songs and audio drama in the PDF', () => {
  it('writes a part’s name over its stanza, without brackets', () => {
    const song = '**\\[Chorus\\]**\\\nKeep the light on,\\\nkeep it on.';
    const [stanza] = contentOf(song, { layout: 'poem', poemAlignment: 'left' });
    const lines = stanza?.stack as Record<string, unknown>[];
    expect(lines.map(wordsIn)).toEqual(['Chorus', 'Keep the light on,', 'keep it on.']);
    expect(lines[0]).toMatchObject({ bold: true, fontSize: 10 });
  });

  it('puts the word of a sound in the names’ column, not in capitals', () => {
    const [sound] = contentOf('**\\[Music\\]** One low note.', play);
    expect(sound?.columns).toMatchObject([{ width: 108, text: [{ text: 'Music' }] }, {}]);
    expect(wordsIn(sound)).toBe('MusicOne low note.');
  });
});

describe('a poem in the PDF', () => {
  const poem = `### Rain\n\nRain on the roof,  \n${step}soft  \n${step}${step}softer\n\nTwo.`;

  it('keeps each line as a line with its indent, and a stanza on one page', () => {
    const [, stanza] = contentOf(poem, { layout: 'poem', poemAlignment: 'left' });
    expect(stanza?.unbreakable).toBe(true);
    const lines = stanza?.stack as Record<string, unknown>[];
    expect(lines.map(wordsIn)).toEqual(['Rain on the roof,', 'soft', 'softer']);
    expect(lines.map((line) => line.margin)).toEqual([
      [0, 0, 0, 0],
      [36, 0, 0, 0],
      [72, 0, 0, 12],
    ]);
  });

  it('centres every line of a centred poem and its title, without indents', () => {
    const [title, stanza] = contentOf(poem, { layout: 'poem', poemAlignment: 'centre' });
    expect(title).toMatchObject({ style: 'heading3', alignment: 'center' });
    const lines = stanza?.stack as Record<string, unknown>[];
    expect(lines.every((line) => line.alignment === 'center')).toBe(true);
    expect(lines.map((line) => (line.margin as number[])[0])).toEqual([0, 0, 0]);
  });
});

describe('storyToPdf with layouts', () => {
  it('builds a real PDF for a play and a poem', async () => {
    const chapter = {
      title: null,
      statusLabel: 'Draft',
      createdAt: '2026-11-01T10:00:00Z',
      firstPublishedAt: null,
      lastPublishedAt: null,
    };
    const story: WordStory = {
      title: 'Lift',
      writerName: 'Lia',
      userId: '00000000-0000-4000-8000-000000000001',
      languageCode: 'en',
      statusLabel: 'Ongoing',
      createdAt: '2026-11-01T10:00:00Z',
      firstPublishedAt: null,
      updatedAt: '2026-11-02T10:00:00Z',
      chapters: [
        { ...chapter, position: 1, markdown: '**MARA:** Eleven.', layout: play },
        {
          ...chapter,
          position: 2,
          markdown: `Rain  \n${step}soft`,
          layout: { layout: 'poem', poemAlignment: 'left' },
        },
      ],
      playCast: [{ name: 'MARA', note: '' }],
    };
    const bytes = await storyToPdf(story, {
      labels,
      formatDate: (isoDate) => isoDate.slice(0, 10),
      assets,
    });
    expect(new TextDecoder('latin1').decode(bytes).startsWith('%PDF-')).toBe(true);
  });
});

describe('a film script in the PDF', () => {
  const markdown = '### INT. Kitchen\n\n**Mara**\n\n> You came back.\n\n## CUT TO:';

  it('indents names and speeches and sets transitions at the right', () => {
    const [, name, speech, transition] = contentOf(markdown, {
      layout: 'script',
      poemAlignment: 'left',
    });
    expect(wordsIn(name)).toBe('MARA');
    expect(name).toMatchObject({ margin: [158, 12, 0, 0] });
    expect(speech).toMatchObject({ margin: [72, 0, 108, 0] });
    expect(transition).toMatchObject({ alignment: 'right' });
  });
});
