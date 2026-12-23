/**
 * Every numbered section of every legal draft shows on its page (LEGAL thread, 23 Dec 2026: the
 * Romanian accessibility page lost its five sections, because they said "Textul complet" and the
 * page only knew "Text complet").
 *
 * Who runs it: `npm test`. What it reads: the drafts in content/legal/ through the same steps as
 * scripts/build-legal-migration.ts, then the Legal centre's own parseLegalDocument().
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { parseLegalDocument } from '../../src/features/legal/lib/parseLegalDocument';
import { legalDraftFiles } from '../build-legal-migration';

import { splitDraft } from './prepare-legal-text';

/** Where each language's drafts live. */
const draftFolders = { en: 'content/legal/', ro: 'content/legal/ro/' };

/** The numbered sections of one draft, as the Legal centre reads them. */
function numberedSections(path: string) {
  const { bodyMarkdown } = splitDraft(readFileSync(path, 'utf8'));
  return parseLegalDocument(bodyMarkdown).sections.filter((section) => section.number !== null);
}

describe('the legal drafts', () => {
  for (const [slug, fileName] of Object.entries(legalDraftFiles)) {
    for (const [language, folder] of Object.entries(draftFolders)) {
      it(`${slug} (${language}) shows a text and no stray label in every numbered section`, () => {
        const sections = numberedSections(folder + fileName);
        // A label the page doesn't know leaves "**Pe scurt**" inside the full text.
        const unread = sections.filter(
          (section) =>
            section.fullMarkdown === '' ||
            /^\*\*(In short|Pe scurt)\*\*/m.test(section.fullMarkdown),
        );
        expect(sections.length).toBeGreaterThan(0);
        expect(unread.map((section) => section.title)).toEqual([]);
      });
    }
  }
});
