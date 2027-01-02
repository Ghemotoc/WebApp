/**
 * Tests for withEachHelplineOnce (S1-E10-46). The same rule for the apps is tested in
 * supabase/tests/database/773.
 */
import { describe, expect, it } from 'vitest';

import type { SafetyContact, SafetyContactKind } from '../api/safetyContacts';

import { withEachHelplineOnce } from './eachHelplineOnce';

/** One contact of a kind, with a number or only a link. */
function contact(kind: SafetyContactKind, phoneNumber: string | null): SafetyContact {
  return {
    id: `${kind} ${phoneNumber}`,
    kind,
    position: 1,
    label: kind,
    phoneNumber,
    link: 'https://example.org',
    openingHours: null,
    openingHoursRo: null,
    lastCheckedOn: '2026-12-24',
  };
}

/** What is left of a list, as "kind number". */
const left = (...contacts: SafetyContact[]) => withEachHelplineOnce(contacts).map(({ id }) => id);

describe('withEachHelplineOnce', () => {
  it('shows a number once, under the children’s helpline, however it is spaced', () => {
    expect(left(contact('crisis_youth', '116-111'), contact('child_helpline', '116 111'))).toEqual([
      'child_helpline 116 111',
    ]);
  });

  it('keeps a crisis line with its own number, or with only a link', () => {
    const list = [
      contact('child_helpline', '1800 55 1800'),
      contact('crisis_youth', '13 11 14'),
      contact('crisis_youth', null),
    ];
    expect(left(...list)).toHaveLength(3);
  });

  it('keeps both emergency lines, because the second one is for texting', () => {
    expect(left(contact('emergency', '911'), contact('emergency', '911'))).toHaveLength(2);
  });
});
