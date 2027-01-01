/**
 * Tests for the Inbox's rows and counts (NEWLOOK-9a; boards E11 to E13).
 */
import { describe, expect, it } from 'vitest';

import type { ConversationSummary } from '@/features/messages/api/messages';
import type { AppNotification } from '@/features/notifications/api/notifications';

import {
  filterFromAddress,
  inboxCounts,
  inboxHref,
  inboxItemsFrom,
  itemsForFilter,
  opensInPanel,
} from './inboxItems';

/** A chat with bookfox; each test changes what it needs. */
const chat: ConversationSummary = {
  otherHandle: 'bookfox',
  otherDisplayName: 'bookfox',
  status: 'accepted',
  isRequestToMe: false,
  saidNoThanks: false,
  lastMessagePreview: 'Can I quote the lift line?',
  lastMessageFromMe: false,
  lastMessageAt: '2026-12-10T10:00:00Z',
  hasUnread: true,
};

/** A note from corbu on chapter 2; each test changes what it needs. */
const note: AppNotification = {
  id: 'n1',
  kind: 'comment_on_chapter',
  category: 'replies',
  actors: [{ handle: 'corbu', displayName: 'corbu' }],
  actorCount: 1,
  story: { slug: 'under-the-lift', title: 'Under the Lift' },
  chapter: { code: 'ch2', title: null, position: 2 },
  commentExcerpt: 'why oranges? I want to know',
  commentPlace: 3,
  commentId: 'c1',
  decision: null,
  item: null,
  statement: null,
  outcome: null,
  reportReference: null,
  appeal: null,
  mail: null,
  space: null,
  changeRequest: null,
  staffChange: null,
  profileChange: null,
  dataRequest: null,
  landingPage: null,
  liveSession: null,
  forumThread: null,
  writerRank: null,
  ownHandle: null,
  isRequired: false,
  isRead: true,
  at: '2026-12-10T08:00:00Z',
};

const request: ConversationSummary = {
  ...chat,
  otherHandle: 'teo_ink',
  otherDisplayName: 'teo_ink',
  status: 'request',
  isRequestToMe: true,
  lastMessageAt: '2026-12-10T05:00:00Z',
};

describe('inboxItemsFrom', () => {
  it('puts messages, requests and notes in one list, newest first', () => {
    const items = inboxItemsFrom([request, chat], [note]);
    expect(items.map((item) => item.kind)).toEqual(['message', 'note', 'request']);
    expect(items[0]?.isUnread).toBe(true);
    expect(items[1]?.isUnread).toBe(false);
  });
});

/** A request to read a chapter before it is published (S1-E3-24). */
const readingRequest: AppNotification = {
  ...note,
  id: 'n2',
  kind: 'first_reader_invited',
  chapter: null,
  commentId: null,
  firstReader: { id: 'item-1', isAsked: true, chapter: null },
  at: '2026-12-10T04:00:00Z',
};

describe('itemsForFilter', () => {
  it('a request to read a chapter sits under Requests until it is answered', () => {
    const items = inboxItemsFrom([request, chat], [note, readingRequest]);
    expect(itemsForFilter(items, 'requests').map((item) => item.key)).toEqual([
      'chat:teo_ink',
      'note:n2',
    ]);
    expect(itemsForFilter(items, 'notes').map((item) => item.key)).toEqual(['note:n1']);
    expect(inboxCounts(items, 5)).toEqual({ everything: 7, messages: 1, notes: 4, requests: 2 });
    const answered = {
      ...readingRequest,
      firstReader: { id: 'item-1', isAsked: false, chapter: null },
    };
    expect(itemsForFilter(inboxItemsFrom([], [answered]), 'notes')).toHaveLength(1);
    expect(opensInPanel(readingRequest)).toBe(true);
    expect(opensInPanel(answered)).toBe(false);
  });

  it('each filter keeps only its own kind, and Everything keeps them all', () => {
    const items = inboxItemsFrom([request, chat], [note]);
    expect(itemsForFilter(items, 'everything')).toHaveLength(3);
    expect(itemsForFilter(items, 'messages').map((item) => item.key)).toEqual(['chat:bookfox']);
    expect(itemsForFilter(items, 'requests').map((item) => item.key)).toEqual(['chat:teo_ink']);
    expect(itemsForFilter(items, 'notes').map((item) => item.key)).toEqual(['note:n1']);
  });
});

describe('inboxCounts', () => {
  it('counts every note the reader has, not only the page loaded', () => {
    const items = inboxItemsFrom([request, chat], [note]);
    expect(inboxCounts(items, 4)).toEqual({ everything: 6, messages: 1, notes: 4, requests: 1 });
  });
});

describe('the Inbox address', () => {
  it('reads the filter and falls back to Everything', () => {
    expect(filterFromAddress('notes')).toBe('notes');
    expect(filterFromAddress('spam')).toBe('everything');
    expect(filterFromAddress(null)).toBe('everything');
  });

  it('writes only what differs from plain /inbox', () => {
    expect(inboxHref({ filter: 'everything' })).toBe('/inbox');
    expect(inboxHref({ filter: 'messages', chat: 'bookfox' })).toBe(
      '/inbox?show=messages&chat=bookfox',
    );
    expect(inboxHref({ filter: 'notes', note: 'n1' })).toBe('/inbox?show=notes&note=n1');
    expect(inboxHref({ filter: 'notes', answers: 'a1' })).toBe('/inbox?show=notes&answers=a1');
    expect(inboxHref({ filter: 'everything', panel: 'settings' })).toBe('/inbox?panel=settings');
    expect(inboxHref({ filter: 'everything', dialog: 'new-chat' })).toBe('/inbox?dialog=new-chat');
  });
});

describe('opensInPanel', () => {
  it('a note on a chapter opens beside the list; a new chapter opens the reader', () => {
    expect(opensInPanel(note)).toBe(true);
    expect(opensInPanel({ ...note, kind: 'new_chapter', commentId: null })).toBe(false);
    expect(opensInPanel({ ...note, commentId: null })).toBe(false);
  });

  it('a decision about a post opens beside the list, with its reasons (board E17)', () => {
    expect(opensInPanel({ ...note, kind: 'moderation_decision', commentId: null })).toBe(true);
    expect(opensInPanel({ ...note, kind: 'team_message', commentId: null })).toBe(true);
  });
});
