/**
 * Tests for preparing the legal drafts for the database (story S1-E14-01).
 * They prove the drafts reach the database without the lawyer-only sections, without the lines
 * about switched-off features, with every after-the-test line marked and no brand value left in
 * them, and that no word is changed.
 */
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import { brandDefaults } from '../../src/config/brand';
import { interfaceLanguages } from '../../src/schemas/interfaceLanguages';
import {
  buildLegalMigration,
  legalDraftFiles,
  legalDraftFolder,
  marksFor,
} from '../build-legal-migration';

import {
  afterTheInvitedTestMarker,
  findLinesForPassage,
  hideLines,
  markLinesAfterTheTest,
  prepareLegalText,
  replaceBrandValues,
  splitDraft,
} from './prepare-legal-text';

const contentFolder = fileURLToPath(new URL('../../content/legal', import.meta.url));

/** A small draft shaped like the real ones. */
const sampleDraft = [
  '# Terms of use',
  '',
  '**Draft for lawyer review**',
  '',
  '## In short',
  '',
  `- This is the agreement with ${brandDefaults.productName}.`,
  '',
  '## 1. Who can join',
  '',
  '**In short** (as on the board)',
  '',
  '- You must be 13 or older.',
  '',
  '**Full text**',
  '',
  'You must be 13 or older. Write to [privacy email] or ' + brandDefaults.contactEmail + '.',
  '',
  '## Drafting notes for the lawyer',
  '',
  '- Secret note.',
].join('\n');

describe('splitDraft', () => {
  it('keeps the title and the readable text, and leaves out the notes for the lawyer', () => {
    const { title, bodyMarkdown } = splitDraft(sampleDraft);
    expect(title).toBe('Terms of use');
    expect(bodyMarkdown.startsWith('## In short')).toBe(true);
    expect(bodyMarkdown).not.toContain('Drafting notes');
    expect(bodyMarkdown).not.toContain('Secret note');
    expect(bodyMarkdown).not.toContain('Draft for lawyer review');
  });

  it('refuses a draft without a title', () => {
    expect(() => splitDraft('## In short')).toThrow('title');
  });
});

describe('marking the lines that apply after the invited test', () => {
  const lines = [
    '- You must be 13 or older.',
    'You must be 13 or older. If you’re younger, you can’t.',
  ];

  it('marks the line that equals a passage, even when another line contains it', () => {
    expect(findLinesForPassage(lines, 'You must be 13 or older.')).toEqual([0]);
  });

  it('marks the one line that contains a passage', () => {
    expect(findLinesForPassage(lines, 'If you’re younger')).toEqual([1]);
  });

  it('refuses a passage that is not in the draft, so a typo never goes unnoticed', () => {
    expect(() => findLinesForPassage(lines, 'Not there')).toThrow('is not in the draft');
  });

  it('puts the marker after the list dash and at the end of a marked section heading', () => {
    const body = '## 1. Who can join\n\n- You must be 13 or older.\n';
    const marked = markLinesAfterTheTest(body, {
      sections: [1],
      passages: ['You must be 13 or older.'],
    });
    expect(marked).toContain(`## 1. Who can join ${afterTheInvitedTestMarker}`);
    expect(marked).toContain(`- ${afterTheInvitedTestMarker} You must be 13 or older.`);
  });
});

describe('hiding the lines about switched-off features', () => {
  const body = [
    '## 1. Who can join',
    '',
    '- During the test, adults only.',
    '- Yoti checks your age.',
    '',
    'Yoti checks your age. You choose how.',
    '',
    'Your year of birth stays private.',
    '',
    '## 6. Ads and sponsors',
    '',
    'Ads are labelled.',
    '',
    '## 7. Writing with AI',
    '',
  ].join('\n');

  it('leaves out each hidden line and whole hidden sections, and closes the gaps', () => {
    const visible = hideLines(body, {
      sections: [6],
      passages: ['Yoti checks your age.', 'You choose how.'],
    });
    expect(visible).not.toContain('Yoti');
    expect(visible).not.toContain('Ads');
    expect(visible).toContain('- During the test, adults only.');
    expect(visible).toContain('Your year of birth stays private.\n\n## 7. Writing with AI');
    expect(visible).not.toMatch(/\n{3,}/);
  });

  it('leaves the text as it is when nothing is hidden', () => {
    expect(hideLines(body, undefined)).toBe(body);
  });

  it('refuses a hidden section that is not in the draft', () => {
    expect(() => hideLines(body, { sections: [9], passages: [] })).toThrow('Section 9');
  });
});

describe('replaceBrandValues', () => {
  it('swaps the brand values and the privacy placeholder for tokens', () => {
    const text = `${brandDefaults.productName} by ${brandDefaults.companyName}: ${brandDefaults.contactEmail}, [privacy email]`;
    expect(replaceBrandValues(text)).toBe(
      '{{productName}} by {{companyName}}: {{contactEmail}}, {{privacyEmail}}',
    );
  });

  it('swaps the operator, the postal address and the website address for tokens', () => {
    const text = `${brandDefaults.operatorName}, ${brandDefaults.operatorAddress}, at ${brandDefaults.siteDomain}`;
    expect(replaceBrandValues(text)).toBe('{{operatorName}}, {{operatorAddress}}, at {{siteUrl}}');
  });
});

describe('the real drafts in content/legal', () => {
  const marksFile = JSON.parse(
    readFileSync(`${contentFolder}/after-the-invited-test.json`, 'utf8'),
  );
  // A language joins when its Terms are on disk; from then on it needs every page (S1-E18-05).
  const draftedLanguages = interfaceLanguages.filter((language) =>
    existsSync(`${contentFolder}/${legalDraftFolder(language)}01-terms-of-use.md`),
  );

  it.each(Object.entries(legalDraftFiles).filter(([slug]) => slug !== 'contact'))(
    'the %s draft prepares in every drafted language with every after-the-test passage found',
    (slug, fileName) => {
      for (const language of draftedLanguages) {
        const draftPath = `${contentFolder}/${legalDraftFolder(language)}${fileName}`;
        const draft = readFileSync(draftPath, 'utf8');
        const prepared = prepareLegalText(draft, marksFor(marksFile, slug, language));
        expect(prepared.bodyMarkdown.toLowerCase()).not.toContain(
          brandDefaults.productName.toLowerCase(),
        );
        expect(prepared.bodyMarkdown).not.toContain('Drafting notes for the lawyer');
      }
    },
  );

  it('hides the same switched-off lines in every drafted language', () => {
    for (const slug of Object.keys(legalDraftFiles)) {
      const englishCount = marksFor(marksFile, slug, 'en').hidden?.passages.length ?? 0;
      for (const language of draftedLanguages) {
        const count = marksFor(marksFile, slug, language).hidden?.passages.length ?? 0;
        expect(count, `${slug} in ${language}`).toBe(englishCount);
      }
    }
  });

  it('builds one language alone with the time of the English page, and stops without its draft', () => {
    const request = { versionLabel: '1.1', isMaterial: false, documentSlugs: ['terms'] };
    const swedishSql = buildLegalMigration({ ...request, languages: ['sv'] }, contentFolder);
    expect(swedishSql.match(/insert into public\.legal_document_versions/g)).toHaveLength(1);
    expect(swedishSql).toContain("'sv'");
    expect(swedishSql).toContain('select english.published_at');
    expect(() =>
      buildLegalMigration({ ...request, languages: ['sv'] }, `${contentFolder}/ro`),
    ).toThrow();
  });

  it('changes no word: every stored line, with its tokens filled, is a line of the draft', () => {
    const draft = readFileSync(`${contentFolder}/01-terms-of-use.md`, 'utf8');
    const draftLines = new Set(draft.split('\n'));
    const prepared = prepareLegalText(draft, marksFor(marksFile, 'terms', 'en'));
    const restored = prepared.bodyMarkdown
      .split(` ${afterTheInvitedTestMarker}`)
      .join('')
      .split(`${afterTheInvitedTestMarker} `)
      .join('')
      .split('{{operatorName}}')
      .join(brandDefaults.operatorName)
      .split('{{productName}}')
      .join(brandDefaults.productName)
      .split('{{companyName}}')
      .join(brandDefaults.companyName)
      .split('{{contactEmail}}')
      .join(brandDefaults.contactEmail);
    for (const line of restored.split('\n')) {
      expect(draftLines.has(line), line).toBe(true);
    }
  });

  it('leaves the lines about switched-off features out of the stored text', () => {
    const draft = readFileSync(`${contentFolder}/01-terms-of-use.md`, 'utf8');
    const prepared = prepareLegalText(draft, marksFor(marksFile, 'terms', 'en'));
    expect(draft).toContain('Yoti');
    expect(prepared.bodyMarkdown).not.toContain('Yoti');
    expect(prepared.bodyMarkdown).not.toContain('## 6. Ads and sponsors');
  });

  it('builds the migration without a single brand value in it', () => {
    const sql = buildLegalMigration(
      {
        versionLabel: '0.1',
        publishedAt: '2026-10-17T12:00:00Z',
        isMaterial: true,
        documentSlugs: ['terms', 'privacy', 'guidelines'],
      },
      contentFolder,
    );
    expect(sql.match(/insert into public\.legal_document_versions/g)).toHaveLength(
      3 * draftedLanguages.length,
    );
    expect(sql.toLowerCase()).not.toContain(brandDefaults.productName.toLowerCase());
    expect(sql.toLowerCase()).not.toContain(brandDefaults.contactEmail);
  });
});
