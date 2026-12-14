/**
 * Tests for the legal pages' search words (bundle SEO-FIX-5): the published text goes into the
 * first HTML, with a title of about 50 to 60 characters.
 */
import { describe, expect, it } from 'vitest';

import {
  handleLegalPage,
  legalParagraphs,
  legalWebsiteHead,
  parseLegalAddress,
  type LegalHead,
} from './legal-head';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A live Romanian version of the terms. */
const terms: LegalHead = {
  slug: 'terms',
  title: 'Termeni și condiții',
  bodyMarkdown:
    '# Termeni și condiții\n\nAcești termeni spun cum folosești **{{productName}}**.\n\n## Contul\n\n- Ai cel puțin 13 ani.\n- Vezi [ajutorul](/help).',
  language: 'ro',
};

/**
 * A host that hands out the small index.html and the given document.
 *
 * @param head - what the database answers, or 'down' for a database that can't be reached
 * @returns the host
 */
function hostWith(head: LegalHead | null | 'down') {
  return {
    fetchIndexHtml: async () =>
      new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } }),
    findHead: async () => {
      if (head === 'down') throw new Error('offline');
      return head;
    },
  };
}

describe('parseLegalAddress', () => {
  it('reads a document slug', () => {
    expect(parseLegalAddress('/legal/terms')).toBe('terms');
    expect(parseLegalAddress('/legal/community-guidelines/')).toBe('community-guidelines');
  });

  it('leaves every other address alone', () => {
    expect(parseLegalAddress('/legal')).toBeNull();
    expect(parseLegalAddress('/legal/terms/v2')).toBeNull();
    expect(parseLegalAddress('/legal/Terms<')).toBeNull();
  });
});

describe('the words', () => {
  it('turns each block of the text into plain words', () => {
    expect(legalParagraphs(terms.bodyMarkdown)).toEqual([
      'Termeni și condiții.',
      'Acești termeni spun cum folosești {{productName}}.',
      'Contul.',
      'Ai cel puțin 13 ani. Vezi ajutorul.',
    ]);
  });

  it('describes the page with its opening words, not its own title', () => {
    expect(legalWebsiteHead(terms).description).toBe(
      'Acești termeni spun cum folosești {{productName}}.',
    );
  });
});

describe('handleLegalPage', () => {
  it('writes the title, canonical link and the whole text into the first HTML', async () => {
    const response = await handleLegalPage(
      new Request('https://example.test/legal/terms?ref=x'),
      hostWith(terms),
    );
    const html = await response.text();
    expect(html).toContain('>Termeni și condiții · Reguli, drepturi și date · Brand</title>');
    expect(html).toContain('<link rel="canonical" href="https://example.test/legal/terms">');
    expect(html).toContain('<html lang="ro">');
    expect(html).toContain('<p>Acești termeni spun cum folosești Brand.</p>');
    expect(html).toContain('<p>Ai cel puțin 13 ani. Vezi ajutorul.</p>');
  });

  it('says noindex for a document with no live version', async () => {
    const response = await handleLegalPage(
      new Request('https://example.test/legal/nothing'),
      hostWith(null),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('still sends the page, unchanged, when the database cannot be reached', async () => {
    const response = await handleLegalPage(
      new Request('https://example.test/legal/terms'),
      hostWith('down'),
    );
    expect(await response.text()).toBe(indexHtml);
  });
});
