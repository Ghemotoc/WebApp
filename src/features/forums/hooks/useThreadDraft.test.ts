/**
 * Tests for useThreadDraft's storage: a draft belongs to the person who wrote it.
 */
import { beforeEach, expect, test } from 'vitest';

import { readThreadDraft, writeThreadDraft } from './useThreadDraft';

const draft = { title: 'A title', body: 'The first words.' };

beforeEach(() => window.localStorage.clear());

test('the writer finds the draft again, and the next person on the computer does not', () => {
  writeThreadDraft('first', 'poems', draft);
  expect(readThreadDraft('first', 'poems')).toEqual(draft);
  expect(readThreadDraft('second', 'poems')).toBeNull();
});

test('a draft from before drafts had a writer is removed', () => {
  window.localStorage.setItem('forum-thread-draft:poems', JSON.stringify(draft));
  expect(readThreadDraft('first', 'poems')).toBeNull();
  expect(window.localStorage.getItem('forum-thread-draft:poems')).toBeNull();
});

test('an empty draft is forgotten', () => {
  writeThreadDraft('first', 'poems', draft);
  writeThreadDraft('first', 'poems', { title: ' ', body: '' });
  expect(readThreadDraft('first', 'poems')).toBeNull();
});
