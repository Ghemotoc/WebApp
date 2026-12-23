/**
 * Tests for oneOfAKind (S1-E11-85).
 * Proves: a row keeps its first Bible and its first anthem, and every other story stays in order.
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import type { ListedStory } from '../api/storyLists';

import { oneOfAKind } from './oneOfAKind';

/** A listed story with only what the rule reads. */
function story(title: string, anthemFlag: string | null = null): ListedStory {
  return { title, anthemFlag } as ListedStory;
}

describe('oneOfAKind', () => {
  it('keeps the first Bible and the first anthem and leaves the rest in order', () => {
    const row = [
      story('Dracula'),
      story('Biblia sau Sfânta Scriptură'),
      story('Imnul României', 'RO'),
      story('The New Testament'),
      story('God Save the King', 'GB'),
      story('Bibliography of a Liar'),
      story('Emma'),
    ];
    expect(oneOfAKind(row).map((kept) => kept.title)).toEqual([
      'Dracula',
      'Biblia sau Sfânta Scriptură',
      'Imnul României',
      'Bibliography of a Liar',
      'Emma',
    ]);
  });
});
