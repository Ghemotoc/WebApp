/**
 * Tests for the join prompt's timing rules (board A19).
 */
import { describe, expect, it } from 'vitest';

import {
  afterNotNow,
  afterPage,
  isJoinPromptPage,
  isReaderPage,
  isTypingIn,
  mayOpenOnItsOwn,
  millisecondsUntilRipe,
  readNotNow,
  readVisit,
  writeNotNow,
  writeVisit,
} from './joinPromptRules';

/** A tiny in-memory Storage. */
function memoryStorage(): Storage {
  const values = new Map<string, string>();
  return {
    get length() {
      return values.size;
    },
    clear: () => values.clear(),
    getItem: (key) => values.get(key) ?? null,
    key: (index) => [...values.keys()][index] ?? null,
    removeItem: (key) => values.delete(key),
    setItem: (key, value) => values.set(key, value),
  };
}

const day = 24 * 60 * 60 * 1000;

describe('the pages where the join prompt may open', () => {
  it.each([
    '/s/the-lighthouse',
    '/s/the-lighthouse/abcd1234',
    '/s/the-lighthouse/abcd1234/p3',
    '/discover',
    '/classics',
    '/search',
    '/search/stories',
    '/u/inkwolf',
    '/u/inkwolf/bookshelves',
    '/series/the-sea',
    '/forums',
    '/forums/writing',
    '/forums/writing/12',
  ])('opens on a reading page such as %s', (path) => {
    expect(isJoinPromptPage(path)).toBe(true);
  });

  it.each([
    '/',
    '/ro/ro',
    '/sign-up',
    '/log-in',
    '/legal',
    '/help',
    '/contact',
    '/forums/new',
    '/forums/writing/new',
  ])('never opens on %s', (path) => {
    expect(isJoinPromptPage(path)).toBe(false);
  });

  it('knows the reader from the story page', () => {
    expect(isReaderPage('/s/the-lighthouse/abcd1234')).toBe(true);
    expect(isReaderPage('/s/the-lighthouse')).toBe(false);
  });
});

describe('when the join prompt opens on its own', () => {
  it('waits 60 seconds on the first page and opens at once on the second', () => {
    const visit = { startedAt: 1000, pagesSeen: 1, hasShown: false };
    expect(millisecondsUntilRipe(visit, 31_000)).toBe(30_000);
    expect(millisecondsUntilRipe(visit, 61_000)).toBe(0);
    expect(millisecondsUntilRipe({ ...visit, pagesSeen: 2 }, 2000)).toBe(0);
  });

  it('counts a page once, even drawn twice or reloaded', () => {
    const first = afterPage({ startedAt: 0, pagesSeen: 0, hasShown: false }, '/discover');
    expect(afterPage(first, '/discover').pagesSeen).toBe(1);
    expect(afterPage(first, '/classics').pagesSeen).toBe(2);
  });

  it('shows once a visit', () => {
    const notNow = { count: 0, closedUntil: 0 };
    expect(mayOpenOnItsOwn({ startedAt: 0, pagesSeen: 2, hasShown: false }, notNow, 5)).toBe(true);
    expect(mayOpenOnItsOwn({ startedAt: 0, pagesSeen: 2, hasShown: true }, notNow, 5)).toBe(false);
  });

  it('stays closed for 3 days after Not now, and quiet after the third', () => {
    const visit = { startedAt: 0, pagesSeen: 2, hasShown: false };
    const once = afterNotNow({ count: 0, closedUntil: 0 }, 0);
    expect(mayOpenOnItsOwn(visit, once, 3 * day - 1)).toBe(false);
    expect(mayOpenOnItsOwn(visit, once, 3 * day)).toBe(true);
    const thrice = afterNotNow(afterNotNow(once, 3 * day), 6 * day);
    expect(thrice.count).toBe(3);
    expect(mayOpenOnItsOwn(visit, thrice, 100 * day)).toBe(false);
  });

  it('waits while the visitor types in a field, not on a button', () => {
    const field = document.createElement('input');
    const box = document.createElement('input');
    box.type = 'checkbox';
    expect(isTypingIn(field)).toBe(true);
    expect(isTypingIn(document.createElement('textarea'))).toBe(true);
    expect(isTypingIn(box)).toBe(false);
    expect(isTypingIn(document.createElement('button'))).toBe(false);
    expect(isTypingIn(null)).toBe(false);
  });
});

describe('what the join prompt remembers', () => {
  it('starts a new visit, then keeps it', () => {
    const storage = memoryStorage();
    const visit = readVisit(storage, 500);
    expect(visit).toMatchObject({ startedAt: 500, pagesSeen: 0, hasShown: false });
    writeVisit(storage, { ...visit, pagesSeen: 1 });
    expect(readVisit(storage, 900)).toMatchObject({
      startedAt: 500,
      pagesSeen: 1,
      hasShown: false,
    });
  });

  it('keeps Not now, and reads broken storage as none', () => {
    const storage = memoryStorage();
    writeNotNow(storage, { count: 2, closedUntil: 10 });
    expect(readNotNow(storage)).toEqual({ count: 2, closedUntil: 10 });
    storage.setItem('joinPrompt.notNow', '{broken');
    expect(readNotNow(storage)).toEqual({ count: 0, closedUntil: 0 });
  });
});
