/**
 * Tests for a play's and a poem's layout in the Word file (bundle LAYOUTS-5). Each test builds a
 * real .docx with storyToWord() and reads its XML back, as Word would.
 */
import JSZip from 'jszip';
import { describe, expect, it } from 'vitest';

import { storyToWord } from './storyToWord';
import type { WordChapter, WordChapterLayout, WordLabels, WordStory } from './wordTypes';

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

/** One chapter with the given text and layout. */
function chapter(position: number, markdown: string, layout?: WordChapterLayout): WordChapter {
  return {
    position,
    title: null,
    statusLabel: 'Draft',
    createdAt: '2026-11-01T10:00:00Z',
    firstPublishedAt: null,
    lastPublishedAt: null,
    markdown,
    layout,
  };
}

/** Builds the file for the chapters and answers its document XML. */
async function documentXml(chapters: WordChapter[], playCast: WordStory['playCast'] = []) {
  const story: WordStory = {
    title: 'Lift',
    writerName: 'Lia',
    userId: '00000000-0000-4000-8000-000000000001',
    languageCode: 'en',
    statusLabel: 'Ongoing',
    createdAt: '2026-11-01T10:00:00Z',
    firstPublishedAt: null,
    updatedAt: '2026-11-02T10:00:00Z',
    chapters,
    playCast,
  };
  const bytes = await storyToWord(story, {
    labels,
    formatDate: (isoDate) => isoDate.slice(0, 10),
    assets: { pictures: new Map(), embeds: new Map() },
  });
  const zip = await JSZip.loadAsync(bytes);
  return (await zip.file('word/document.xml')?.async('string')) ?? '';
}

/** The paragraphs of the XML, each as its own string. */
function paragraphsOf(xml: string): string[] {
  return xml.match(/<w:p>.*?<\/w:p>|<w:p [^>]*>.*?<\/w:p>/gs) ?? [];
}

/** The one paragraph that holds some words. */
function paragraphWith(xml: string, words: string): string {
  const found = paragraphsOf(xml).filter((paragraph) => paragraph.includes(words));
  expect(found).toHaveLength(1);
  return found[0] ?? '';
}

const play: WordChapterLayout = { layout: 'play', poemAlignment: 'left' };
const step = ' '.repeat(4);

describe('a play in the Word file', () => {
  const script = [
    '## Act one',
    '### The lift',
    '*A lift between floors.*',
    '**MARA:** Eleven. Twelve.',
    '*She counts the floors.*',
  ].join('\n\n');

  it('centres the acts in capitals and the scenes, as real headings', async () => {
    const xml = await documentXml([chapter(1, script, play)]);
    const act = paragraphWith(xml, 'Act one');
    expect(act).toContain('<w:pStyle w:val="Heading2"/>');
    expect(act).toContain('<w:jc w:val="center"/>');
    expect(act).toContain('<w:caps/>');
    const scene = paragraphWith(xml, 'The lift');
    expect(scene).toContain('<w:pStyle w:val="Heading3"/>');
    expect(scene).toContain('<w:jc w:val="center"/>');
  });

  it('puts the speaker’s name in bold capitals in a column, then a tab and the line', async () => {
    const xml = await documentXml([chapter(1, script, play)]);
    const speech = paragraphWith(xml, 'Eleven. Twelve.');
    expect(speech).toMatch(/<w:b\/>.*<w:caps\/>.*MARA/s);
    expect(speech).not.toContain('MARA:');
    expect(speech).toContain('<w:tab/>');
    expect(speech).toContain('w:hanging="2160"');
  });

  it('draws directions in italics, centring the one that opens a scene', async () => {
    const xml = await documentXml([chapter(1, script, play)]);
    const setting = paragraphWith(xml, 'A lift between floors.');
    expect(setting).toContain('<w:jc w:val="center"/>');
    expect(setting).toContain('<w:i/>');
    const direction = paragraphWith(xml, 'She counts the floors.');
    expect(direction).toContain('w:left="2160"');
    expect(direction).toContain('<w:i/>');
  });

  it('lists the cast once, before the first play chapter', async () => {
    const xml = await documentXml(
      [chapter(1, 'Prose first.'), chapter(2, script, play), chapter(3, script, play)],
      [{ name: 'MARA', note: 'sings alto' }],
    );
    expect(xml.match(/>Characters</g)).toHaveLength(1);
    expect(xml.indexOf('Chapter 2')).toBeLessThan(xml.indexOf('Characters'));
    expect(xml.indexOf('Characters')).toBeLessThan(xml.indexOf('Chapter 3'));
    expect(paragraphWith(xml, 'sings alto')).toContain('<w:caps/>');
  });
});

describe('songs and audio drama in the Word file', () => {
  it('writes a part’s name small and bold over its stanza, without brackets', async () => {
    const song = '**\\[Chorus\\]**\\\nKeep the light on,\\\nkeep it on.';
    const xml = await documentXml([chapter(1, song, { layout: 'poem', poemAlignment: 'left' })]);
    const name = paragraphWith(xml, 'Chorus');
    expect(name).toContain('<w:b/>');
    expect(name).toContain('<w:keepNext/>');
    expect(name).not.toContain('[');
    expect(paragraphWith(xml, 'Keep the light on,')).not.toContain('Chorus');
  });

  it('puts the word of a sound in the names’ column, not in capitals', async () => {
    const xml = await documentXml([chapter(1, '**\\[Sound\\]** Three knocks.', play)]);
    const sound = paragraphWith(xml, 'Three knocks.');
    expect(sound).toContain('w:hanging="2160"');
    expect(sound).toContain('>Sound<');
    expect(sound).not.toContain('<w:caps/>');
  });
});

describe('a poem in the Word file', () => {
  const poem = `### Rain\n\nRain on the roof,  \n${step}soft  \n${step}${step}softer\n\nA second stanza.`;

  it('gives every line its own paragraph, with its indent and a hanging wrap', async () => {
    const xml = await documentXml([chapter(1, poem, { layout: 'poem', poemAlignment: 'left' })]);
    expect(paragraphWith(xml, 'Rain on the roof,')).toContain('w:left="360" w:hanging="360"');
    expect(paragraphWith(xml, '>soft<')).toContain('w:left="1080" w:hanging="360"');
    expect(paragraphWith(xml, 'softer')).toContain('w:left="1800" w:hanging="360"');
    expect(xml).not.toContain('  ');
  });

  it('keeps a stanza together and leaves a gap after it', async () => {
    const xml = await documentXml([chapter(1, poem, { layout: 'poem', poemAlignment: 'left' })]);
    expect(paragraphWith(xml, 'Rain on the roof,')).toContain('<w:keepNext/>');
    const last = paragraphWith(xml, 'softer');
    expect(last).not.toContain('<w:keepNext/>');
    expect(last).toContain('w:after="240"');
  });

  it('centres every line of a centred poem and its title, without indents', async () => {
    const xml = await documentXml([chapter(1, poem, { layout: 'poem', poemAlignment: 'centre' })]);
    for (const words of ['>Rain<', 'Rain on the roof,', 'softer']) {
      const paragraph = paragraphWith(xml, words);
      expect(paragraph).toContain('<w:jc w:val="center"/>');
      expect(paragraph).not.toContain('w:hanging');
    }
    expect(paragraphWith(xml, '>Rain<')).toContain('<w:pStyle w:val="Heading3"/>');
  });

  it('leaves a prose chapter’s line breaks inside one paragraph', async () => {
    const xml = await documentXml([chapter(1, 'One  \ntwo')]);
    expect(paragraphWith(xml, 'One')).toContain('two');
  });
});

describe('a film script in the Word file', () => {
  const markdown = '### INT. Kitchen\n\n**Mara**\n\n> You came back.\n\n## CUT TO:';

  it('is Courier 12 with script margins and capitals on names and scenes', async () => {
    const xml = await documentXml([
      chapter(1, markdown, { layout: 'script', poemAlignment: 'left' }),
    ]);
    const name = paragraphWith(xml, 'Mara');
    expect(name).toContain('Courier New');
    expect(name).toContain('<w:sz w:val="24"/>');
    expect(name).toContain('<w:caps/>');
    expect(name).toContain('w:left="3168"');
    expect(paragraphWith(xml, 'You came back.')).toContain('w:left="1440"');
    expect(paragraphWith(xml, 'CUT TO:')).toContain('<w:jc w:val="right"/>');
  });
});
