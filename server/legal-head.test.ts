/**
 * Tests for the legal pages' search words (bundle SEO-FIX-5): the published text goes into the
 * first HTML, with a title of about 50 to 60 characters, in the address's own language and with the
 * operator's name, address and email filled in (S1-E14-10).
 */
import { describe, expect, it, vi } from 'vitest';

import { brandDefaults, readBrand } from '../src/config/brand';

import type { AppPageLanguage } from './app-page-language';
import {
  fetchLegalHead,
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
    brand: readBrand(undefined),
  };
}

describe('parseLegalAddress', () => {
  it('reads the document in English at the plain address and in Romanian after /ro', () => {
    expect(parseLegalAddress('/legal/terms')).toEqual({ slug: 'terms', language: 'en' });
    expect(parseLegalAddress('/ro/legal/guidelines/')).toEqual({
      slug: 'guidelines',
      language: 'ro',
    });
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

describe('the description', () => {
  it.each([
    ['In short', 'These terms are the agreement.'],
    ['Pe scurt', 'Acești termeni sunt acordul.'],
    ['Kort sagt', 'Villkoren är avtalet.'],
  ])('starts with the first sentence after "%s"', (heading, sentence) => {
    const bodyMarkdown = `## ${heading}\n\n- ${sentence}\n\n## 1. Who can join\n\nWords.`;
    expect(legalWebsiteHead({ ...terms, bodyMarkdown }).description).toBe(sentence);
  });
});

describe('fetchLegalHead', () => {
  /** The live versions of the terms, as the database answers them, newest first. */
  const rows = ['ro', 'en'].map((language) => ({
    title: `Terms in ${language}`,
    language,
    body_markdown: 'Words.',
    published_at: '2026-12-23T00:00:00Z',
    legal_documents: { slug: 'terms' },
  }));

  /** Reads the terms while the database answers with the given rows. */
  async function headFrom(answer: typeof rows, language: AppPageLanguage) {
    vi.stubGlobal('fetch', async () => Response.json(answer));
    const settings = { supabaseUrl: 'https://db.example.test', anonKey: 'public' };
    const head = await fetchLegalHead(settings, 'terms', language);
    vi.unstubAllGlobals();
    return head;
  }

  it('takes the version in the address’s language', async () => {
    expect((await headFrom(rows, 'en'))?.language).toBe('en');
    expect((await headFrom(rows, 'ro'))?.language).toBe('ro');
  });

  it('takes the English version when there is no Romanian one', async () => {
    expect((await headFrom(rows.slice(1), 'ro'))?.language).toBe('en');
  });
});

describe('handleLegalPage', () => {
  it('writes the title, canonical link and the whole text into the first HTML', async () => {
    const response = await handleLegalPage(
      new Request('https://example.test/ro/legal/terms?ref=x'),
      hostWith(terms),
    );
    const html = await response.text();
    expect(html).toContain('>Termeni și condiții · Reguli, drepturi și date · Brand</title>');
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/legal/terms">');
    expect(html).toContain('<html lang="ro">');
    expect(html).toContain('<p>Acești termeni spun cum folosești Brand.</p>');
    expect(html).toContain('<p>Ai cel puțin 13 ani. Vezi ajutorul.</p>');
  });

  it('asks for the address’s language and links the two languages to each other', async () => {
    const english = { ...terms, language: 'en' as const };
    const findHead = vi.fn(async () => english);
    const host = { ...hostWith(english), findHead };
    const response = await handleLegalPage(new Request('https://example.test/legal/terms'), host);
    expect(findHead).toHaveBeenCalledWith('terms', 'en');
    const html = await response.text();
    expect(html).toContain('hreflang="en" href="https://example.test/legal/terms"');
    expect(html).toContain('hreflang="ro" href="https://example.test/ro/legal/terms"');
    expect(html).toContain('hreflang="x-default" href="https://example.test/legal/terms"');
  });

  it('names the plain address when a document has no version in the address’s language', async () => {
    const english = { ...terms, language: 'en' as const };
    const openLanguages: AppPageLanguage[] = ['en', 'ro', 'sv'];
    const host = { ...hostWith(english), findOpenLanguages: async () => openLanguages };
    const response = await handleLegalPage(
      new Request('https://example.test/sv/legal/terms'),
      host,
    );
    const html = await response.text();
    expect(html).toContain('<html lang="en">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/legal/terms">');
    expect(html).not.toContain('hreflang');
  });

  it('leads a closed language to the plain address', async () => {
    const request = new Request('https://example.test/sv/legal/terms?ref=x');
    const response = await handleLegalPage(request, hostWith(terms));
    expect(response.status).toBe(302);
    expect(response.headers.get('Location')).toBe('/legal/terms?ref=x');
  });

  it('fills in the operator, the address and the email, and hides the drafting notes', async () => {
    const bodyMarkdown =
      '## 1. Who runs this\n\n{{operatorName}}, {{operatorAddress}}, {{contactEmail}}.\n\n## Proposed additional sections (not on the board yet)\n\nA note.';
    const response = await handleLegalPage(
      new Request('https://example.test/legal/terms'),
      hostWith({ ...terms, bodyMarkdown }),
    );
    const html = await response.text();
    expect(html).toContain(brandDefaults.contactEmail);
    expect(html).not.toContain('{{');
    expect(html).not.toContain('A note.');
  });

  it.each([
    ['/legal/contact', 'en'],
    ['/ro/legal/contact', 'ro'],
  ])('keeps the contact email of %s readable without JavaScript', async (path, language) => {
    const head = { ...terms, slug: 'contact', language, bodyMarkdown: '{{contactEmail}}' };
    const response = await handleLegalPage(
      new Request(`https://example.test${path}`),
      hostWith(head),
    );
    const html = await response.text();
    // Cloudflare hides every address outside these two marks (S1-E14-20).
    const readable = /<!--email_off-->(.*)<!--\/email_off-->/s.exec(html)?.[1] ?? '';
    expect(readable).toContain(`<p>${brandDefaults.contactEmail}</p>`);
  });

  it.each([
    ['/legal/cookies', '/legal/privacy#section-7'],
    ['/ro/legal/cookies', '/ro/legal/privacy#section-7'],
  ])('forwards %s for good to the cookies section', async (path, target) => {
    const response = await handleLegalPage(
      new Request(`https://example.test${path}`),
      hostWith(null),
    );
    expect(response.status).toBe(301);
    expect(response.headers.get('Location')).toBe(target);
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
