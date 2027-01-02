/** Tests for one page as Staff › Website › Search and sharing shows it (S1-E11-39). */
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';

import { searchPageReportOf } from './searchPageReport';

describe('a page on the Search and sharing screen', () => {
  it('shows the home page with the general link picture and its headline as the result title', () => {
    const report = searchPageReportOf({
      page_kind: 'home_page',
      market_code: 'RO',
      language_code: 'ro',
      address: '/',
      content: { headlineFirst: 'Scrie.', headlineSecond: 'Citește.', lede: '' },
    });
    expect(report?.sharePicture).toContain('/link-previews/pages/general-ro-');
    // SEO-FIX-4: the headline, never the site's name alone.
    expect(report?.resultTitle).toBe(`Scrie. Citește. · ${brand.productName}`);
    expect(report?.warnings).toEqual(['title_short', 'no_description']);
  });

  it('puts a help page’s search title before the site’s name', () => {
    const report = searchPageReportOf({
      page_kind: 'help_page',
      market_code: 'RO',
      language_code: 'en',
      address: '/help/reporting',
      content: {
        title: 'Reporting',
        body: 'Text.',
        search: { title: 'How to report a story or a comment' },
      },
    });
    expect(report?.resultTitle).toBe(`How to report a story or a comment · ${brand.productName}`);
    // The page still shows its own title as its one main heading.
    expect(report?.warnings).not.toContain('main_heading_count');
  });

  it('gives a landing page the site’s own picture and flags a picture without alt text in one language', () => {
    const report = searchPageReportOf({
      page_kind: 'landing_page',
      market_code: null,
      language_code: 'ro',
      address: '/c/toamna',
      content: {
        theme: 'sage',
        blocks: [
          {
            kind: 'hero',
            picture_id: 'p1',
            ro: { title: 'Concursul de toamnă', intro: 'Scrie.', alt: 'Frunze' },
            en: { alt: '' },
          },
        ],
      },
    });
    expect(report?.sharePicture).toContain('/link-previews/pages/general-ro-');
    expect(report?.resultTitle).toBe(`Concursul de toamnă · ${brand.productName}`);
    expect(report?.warnings).toContain('picture_without_alt');
  });

  it('flags a landing page with no hero title for its missing main heading', () => {
    const report = searchPageReportOf({
      page_kind: 'landing_page',
      market_code: null,
      language_code: 'ro',
      address: '/c/gol',
      content: { theme: 'neon', blocks: [] },
    });
    expect(report?.sharePicture).toContain('/link-previews/pages/general-ro-');
    expect(report?.warnings).toContain('main_heading_count');
  });

  it('leaves out a kind it doesn’t know', () => {
    expect(
      searchPageReportOf({
        page_kind: 'notice',
        market_code: 'RO',
        language_code: 'ro',
        address: '/',
        content: {},
      }),
    ).toBeNull();
  });
});

describe('stored content that is broken', () => {
  it('a landing page whose blocks are not a list, or hold empty slots, still gets a row', () => {
    // SEO-1d break test: one bad version must not take down the whole screen.
    const brokenContents: unknown[] = [
      { blocks: 'not a list' },
      { blocks: [null, 3, { kind: 'hero', ro: null }] },
      { search: 'not an object', theme: 42 },
      null,
    ];
    for (const content of brokenContents) {
      const report = searchPageReportOf({
        page_kind: 'landing_page',
        market_code: null,
        language_code: 'ro',
        address: '/c/broken',
        content,
      });
      expect(report?.sharePicture).toContain('/link-previews/pages/general-ro-');
      expect(report?.warnings).toContain('main_heading_count');
    }
  });
});
