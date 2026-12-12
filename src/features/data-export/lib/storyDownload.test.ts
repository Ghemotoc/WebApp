/**
 * Tests for "Download" on the Chapters page (bundle NEWLOOK-7a, board D19): which chapters each
 * choice takes, the counts the dialog shows, and the Markdown file.
 */
import { describe, expect, it } from 'vitest';

import { footnotesAsMarkdown } from '@/lib/chapter-footnotes';
import type { WordLabels, WordStory } from '@/lib/word/wordTypes';

import type { DataExportDocument, ExportedChapter } from '../api/dataExport';

import { chaptersForDownload, storyDownloadCounts } from './storyDownloadChoice';
import { storyToMarkdown } from './storyToMarkdown';

/** One chapter row with only what these tests change. */
function chapter(overrides: Partial<ExportedChapter>): ExportedChapter {
  return {
    id: 'c',
    story_id: 's1',
    position: 1,
    draft_title: '',
    draft_body: '',
    published_title: '',
    published_body: null,
    status: 'draft',
    created_at: '2026-11-01',
    first_published_at: null,
    last_published_at: null,
    deleted_at: null,
    layout: 'prose',
    poem_alignment: 'left',
    ...overrides,
  };
}

/** A data file holding two published chapters, a draft, a deleted chapter and another story's. */
function documentWithChapters(): DataExportDocument {
  return {
    format: 'data-export/1',
    made_at: '2026-12-06',
    user_id: 'user-1',
    account: { profile: { handle: 'lia', pen_name: null, bio: '' } },
    tables: {
      chapters: [
        chapter({ id: 'c3', position: 3, draft_body: 'Încă nu.' }),
        chapter({
          id: 'c1',
          position: 1,
          status: 'published',
          draft_body: 'Liftul[O notă.](footnote:)',
        }),
        chapter({
          id: 'c2',
          position: 2,
          status: 'published',
          draft_body: 'A[x](footnote:) b[y](footnote:)',
        }),
        chapter({ id: 'gone', position: 4, deleted_at: '2026-12-01' }),
        chapter({ id: 'other', story_id: 's2', position: 1, status: 'published' }),
      ],
    },
  };
}

describe('chaptersForDownload', () => {
  it('takes every live chapter of the story, drafts included, in reading order', () => {
    const ids = chaptersForDownload(documentWithChapters(), {
      storyId: 's1',
      what: 'whole',
      chapterPosition: null,
    }).map((row) => row.id);
    expect(ids).toEqual(['c1', 'c2', 'c3']);
  });

  it('leaves drafts out when only published chapters are asked for', () => {
    const ids = chaptersForDownload(documentWithChapters(), {
      storyId: 's1',
      what: 'published',
      chapterPosition: null,
    }).map((row) => row.id);
    expect(ids).toEqual(['c1', 'c2']);
  });

  it('takes only the chosen chapter for one chapter', () => {
    const ids = chaptersForDownload(documentWithChapters(), {
      storyId: 's1',
      what: 'chapter',
      chapterPosition: 2,
    }).map((row) => row.id);
    expect(ids).toEqual(['c2']);
  });
});

describe('storyDownloadCounts', () => {
  it('counts the chapters and the notes the file will hold', () => {
    const counts = storyDownloadCounts(documentWithChapters(), {
      storyId: 's1',
      what: 'published',
      chapterPosition: null,
    });
    expect(counts).toEqual({ chapters: 2, footnotes: 3 });
  });
});

describe('footnotesAsMarkdown', () => {
  it('numbers the notes on from the given number and keeps escaped brackets as text', () => {
    const result = footnotesAsMarkdown('Un \\[colț\\] și[Notă \\* stea.](footnote:) gata.', 4);
    expect(result).toEqual({ text: 'Un \\[colț\\] și[^4] gata.', notes: ['Notă * stea.'] });
  });
});

describe('storyToMarkdown', () => {
  const labels = {
    byLine: (name: string) => `By ${name}`,
    chapterNumber: (position: number) => `Chapter ${String(position)}`,
    pictureMissing: (alt: string) => `Picture: ${alt}`,
    embedLine: (title: string) => `Music or video: ${title}`,
    embedMissing: 'A music or video card that is no longer there',
  } as WordLabels;

  const story = {
    title: 'Under the Lift',
    writerName: 'lia',
    chapters: [
      {
        position: 1,
        title: 'The night porter',
        markdown: 'The lift[Painted every spring.](footnote:) hums.\n\n![A key](picture:3f2a)',
      },
      {
        position: 2,
        title: null,
        markdown: 'Again[Second note.](footnote:).\n\n![Song](embed:e1)',
      },
    ],
  } as unknown as WordStory;

  it('writes the title, the chapters and the notes numbered through the whole story', () => {
    const embeds = new Map([['e1', { title: 'Rain song', url: 'https://example.org/song' }]]);
    expect(storyToMarkdown(story, embeds, labels)).toBe(
      [
        '# Under the Lift',
        'By lia',
        '## Chapter 1: The night porter',
        'The lift[^1] hums.\n\n*Picture: A key*',
        '[^1]: Painted every spring.',
        '## Chapter 2',
        'Again[^2].\n\nMusic or video: Rain song: <https://example.org/song>',
        '[^2]: Second note.',
      ].join('\n\n') + '\n',
    );
  });
});
