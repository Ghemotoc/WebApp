/**
 * Tests for pickNoteContacts (S1-E10-39): which numbers the notes on the report page show. The
 * numbers in the database are checked in a browser, e2e/public-notice.spec.ts.
 */
import { describe, expect, it } from 'vitest';

import type { SafetyContact, SafetyContactKind } from '../api/safetyContacts';

import { pickNoteContacts } from './noteContacts';

/** One contact; its number says its kind and position, or is null. */
function contact(kind: SafetyContactKind, position: number, hasPhone = true): SafetyContact {
  const name = `${kind} ${position}`;
  return {
    id: name,
    kind,
    position,
    label: name,
    phoneNumber: hasPhone ? name : null,
    link: null,
    openingHours: null,
    openingHoursRo: null,
    lastCheckedOn: '2026-12-24',
  };
}

const contacts = [
  contact('emergency', 1),
  contact('emergency', 2),
  contact('emergency', 3),
  contact('child_helpline', 1),
  contact('child_helpline', 2),
];

/** The numbers of each note. */
function numbersFor(countryCode: string, list = contacts) {
  return pickNoteContacts(countryCode, list).map((note) => note.map((line) => line.phoneNumber));
}

describe('pickNoteContacts', () => {
  it('shows one number a note in most countries', () => {
    expect(numbersFor('GB')).toEqual([['emergency 1'], ['child_helpline 1']]);
  });

  it('adds the ambulance where the first number is the police', () => {
    for (const countryCode of ['BR', 'NO', 'ZA']) {
      expect(numbersFor(countryCode)[0]).toEqual(['emergency 1', 'emergency 2']);
    }
  });

  it('skips the text service in Singapore', () => {
    expect(numbersFor('SG')[0]).toEqual(['emergency 1', 'emergency 3']);
  });

  it('leaves out a kind that has no phone line', () => {
    expect(
      numbersFor('BR', [contact('emergency', 1, false), contact('child_helpline', 1)]),
    ).toEqual([['child_helpline 1']]);
  });
});
