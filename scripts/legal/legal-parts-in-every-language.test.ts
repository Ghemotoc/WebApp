/**
 * The Legal centre finds the short version and the full text in every language of the drafts
 * (story S1-E18-05). A language whose words are missing from parseLegalDocument.ts would show one
 * long text, with "In short" and "Full text" as plain bold lines inside it.
 *
 * Who runs it: npm test. What it reads: content/legal/, English at the top and one folder for each
 * other language.
 */
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

import { parseLegalDocument } from '../../src/features/legal/lib/parseLegalDocument';

const draftsFolder = join(process.cwd(), 'content/legal');
const languages = readdirSync(draftsFolder, { withFileTypes: true })
  .filter((entry) => entry.isDirectory())
  .map((entry) => entry.name);
const files = readdirSync(draftsFolder).filter((name) => name.endsWith('.md'));

/** The numbers of a draft's sections that have a short version. */
function sectionsWithAShortVersion(path: string): (number | null)[] {
  return parseLegalDocument(readFileSync(path, 'utf8'))
    .sections.filter((section) => section.number !== null && section.shortMarkdown !== '')
    .map((section) => section.number);
}

describe.each(languages)('the legal drafts in %s', (language) => {
  // A page not on the site yet may have no translation.
  const translated = files.filter((name) => existsSync(join(draftsFolder, language, name)));

  it.each(translated)('%s has its short versions where English has them', (name) => {
    expect(sectionsWithAShortVersion(join(draftsFolder, language, name))).toEqual(
      sectionsWithAShortVersion(join(draftsFolder, name)),
    );
  });
});
