/**
 * Tests for the count words of the top bar's Inbox button (design books item 16; Robert's pick
 * "Small number, 9+ cap", 24 Nov 2026; one Inbox count since NEWLOOK-9a).
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { badgeLinkName, formatBadgeCount } from './countBadgeText';

describe('formatBadgeCount', () => {
  it('shows nothing when nothing is new', () => {
    expect(formatBadgeCount(0)).toBe('');
    expect(formatBadgeCount(-3)).toBe('');
    expect(formatBadgeCount(Number.NaN)).toBe('');
  });

  it('spells out 1 to 9', () => {
    expect(formatBadgeCount(1)).toBe('1');
    expect(formatBadgeCount(9)).toBe('9');
  });

  it('caps anything above 9 at 9+', () => {
    expect(formatBadgeCount(10)).toBe('9+');
    expect(formatBadgeCount(250)).toBe('9+');
  });
});

describe('badgeLinkName', () => {
  /** The Inbox button's keys, in common.json (NEWLOOK-9a). */
  const inboxKeys = {
    none: 'nav.inbox',
    some: 'nav.inboxUnread',
  };

  it('says the plain name when nothing is new', () => {
    const t = createI18n('en').getFixedT('en');
    expect(badgeLinkName(t, inboxKeys, 0)).toBe('Inbox');
  });

  it('says how many are new', () => {
    const t = createI18n('en').getFixedT('en');
    expect(badgeLinkName(t, inboxKeys, 3)).toBe('Inbox, 3 new');
    expect(badgeLinkName(t, inboxKeys, 1)).toBe('Inbox, 1 new');
  });

  it('says the exact number in both languages, also once the badge says 9+', () => {
    const english = createI18n('en').getFixedT('en');
    expect(badgeLinkName(english, inboxKeys, 11)).toBe('Inbox, 11 new');
    expect(badgeLinkName(english, inboxKeys, 250)).toBe('Inbox, 250 new');
    const romanian = createI18n('ro').getFixedT('ro');
    expect(badgeLinkName(romanian, inboxKeys, 2)).toBe('Inbox, 2 noi');
    expect(badgeLinkName(romanian, inboxKeys, 23)).toBe('Inbox, 23 de noi');
  });
});
