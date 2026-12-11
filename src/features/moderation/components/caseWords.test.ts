/**
 * Tests for caseWords: the queue's row and side panel name a case the same way (board S02,
 * NEWLOOK-14).
 */
import type { TFunction } from 'i18next';
import { describe, expect, it } from 'vitest';

import type { QueueCase } from '../api/moderationQueue';

import { claimedText, reasonText } from './caseWords';

/** A translator that answers with the key, so the tests read which words were picked. */
const keyOnly = ((key: string) => key) as unknown as TFunction<'moderation'>;

/** A report case with nobody on it; each test changes what it needs. */
function aCase(changes: Partial<QueueCase>): QueueCase {
  return {
    source: 'report',
    topReason: 'spam',
    claimedByMe: false,
    claimedByHandle: null,
    ...changes,
  } as QueueCase;
}

describe('caseWords', () => {
  it('names a report by its top reason and an order by its source', () => {
    expect(reasonText(aCase({}), keyOnly)).toBe('reasons.spam');
    expect(reasonText(aCase({ topReason: null }), keyOnly)).toBe('reasons.none');
    expect(reasonText(aCase({ source: 'authority_order' }), keyOnly)).toBe(
      'sources.authority_order',
    );
  });

  it('says You, the moderator or Not claimed for who holds a case', () => {
    expect(claimedText(aCase({ claimedByMe: true, claimedByHandle: 'moderator' }), keyOnly)).toBe(
      'claims.cellMine',
    );
    expect(claimedText(aCase({ claimedByHandle: 'ana_staff' }), keyOnly)).toBe('@ana_staff');
    expect(claimedText(aCase({}), keyOnly)).toBe('claims.cellNone');
  });
});
