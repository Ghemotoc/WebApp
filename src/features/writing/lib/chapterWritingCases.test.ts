/**
 * Runs the shared chapters of contracts/rule-cases/chapter-writing.json through the website's
 * editor and back (S1-E16-13). The apps' editor runs the same chapters in ChapterParagraphsTest.kt,
 * so a chapter written on a phone looks the same here after saving, and the other way round.
 */
import { describe, expect, it } from 'vitest';
import chapterWriting from '../../../../contracts/rule-cases/chapter-writing.json';
import { editorDocumentToMarkdown, markdownToEditorDocument } from './chapterMarkdown';

describe('the shared chapter writing cases', () => {
  it.each(chapterWriting.unchanged)('gives $name back unchanged', ({ markdown }) => {
    expect(editorDocumentToMarkdown(markdownToEditorDocument(markdown))).toBe(markdown);
  });
});
