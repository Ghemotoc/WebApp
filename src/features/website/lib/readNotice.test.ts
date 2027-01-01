/**
 * Tests for reading a stored notice (S1-E11-10, S1-E1-29). Who runs it: `npm test`.
 * The strip's own check must agree with the schema the staff editor uses.
 */
import { describe, expect, it } from 'vitest';

import { noticeContentSchema } from '@/schemas/websiteContent';

import { noticeCheck } from './readNotice';

const whole = {
  texts: { en: 'New guides', ro: 'Ghiduri noi' },
  link: '/guides',
  noticeType: 'news',
  showOn: 'all',
  audience: 'members',
};

/** Stored notices of every kind: whole, older ones with fewer fields, and damaged ones. */
const notices: unknown[] = [
  whole,
  { ...whole, link: null },
  { ...whole, link: undefined },
  { ...whole, audience: undefined },
  { ...whole, extra: true },
  { ...whole, texts: {} },
  { ...whole, texts: { en: 5 } },
  { ...whole, texts: null },
  { ...whole, texts: ['New guides'] },
  { ...whole, link: 5 },
  { ...whole, noticeType: 'contest', showOn: 'home' },
  { ...whole, noticeType: 'important', audience: 'everyone' },
  { ...whole, noticeType: 'other' },
  { ...whole, showOn: undefined },
  { ...whole, audience: 'nobody' },
  null,
  'New guides',
];

describe('noticeCheck', () => {
  it.each(notices.map((notice) => [JSON.stringify(notice), notice]))(
    'reads %s as the editor’s schema does',
    (_words, notice) => {
      const expected = noticeContentSchema.safeParse(notice);
      const read = noticeCheck.safeParse(notice);
      expect(read.success).toBe(expected.success);
      if (read.success) expect(read.data).toEqual(expected.data);
    },
  );
});
