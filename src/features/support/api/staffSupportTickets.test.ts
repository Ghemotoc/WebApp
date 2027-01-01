/**
 * Unit tests for reading a staff ticket (story S1-E18-23): its language, and the ready answer that
 * follows from it.
 *
 * Who runs it: `npm test`. What it calls: staffTicketFromJson() and fillCannedReply().
 */
import { describe, expect, it } from 'vitest';

import { fillCannedReply } from '../lib/fillCannedReply';

import { staffTicketFromJson } from './staffSupportTickets';

const readyAnswer = { bodyRo: 'Bună! Mulțumim.', bodyEn: 'Hi! Thank you.', otherLanguages: {} };

/** The language staff see for a ticket saved with [savedLanguage]. */
function languageOfTicketSavedAs(savedLanguage: string | null) {
  return staffTicketFromJson({ number: 7, language: savedLanguage })?.language;
}

/** The ready answer that lands in the reply box for a ticket saved with [savedLanguage]. */
function readyAnswerFor(savedLanguage: string) {
  const language = languageOfTicketSavedAs(savedLanguage) ?? 'en';
  return fillCannedReply(readyAnswer, { number: 7, language, displayName: null });
}

describe('the language of a support ticket on the staff page', () => {
  it.each(['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt', 'ro', 'en'])(
    'stays %s when the ticket was saved so',
    (savedLanguage) => {
      expect(languageOfTicketSavedAs(savedLanguage)).toBe(savedLanguage);
    },
  );

  it('is English for a code the site doesn’t know, and for no code', () => {
    expect(languageOfTicketSavedAs('xx')).toBe('en');
    expect(languageOfTicketSavedAs(null)).toBe('en');
  });

  it('gives a Swedish ticket the English ready answer while there is no Swedish one, never the Romanian one', () => {
    expect(readyAnswerFor('sv')).toBe('Hi! Thank you.');
  });

  it('gives a Romanian ticket the Romanian ready answer', () => {
    expect(readyAnswerFor('ro')).toBe('Bună! Mulțumim.');
  });
});
