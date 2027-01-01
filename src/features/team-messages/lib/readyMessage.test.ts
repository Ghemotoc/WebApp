/**
 * Tests for the ready message on a safeguarding case (story S1-E10-41): the right words, the numbers
 * of the person's country for their age and no gap left open, in every language of the site.
 * The rows are copies of the list that staff keep; that the list holds the numbers we choose from is
 * in supabase/tests/database/753-team-message.test.sql.
 */
import { describe, expect, it } from 'vitest';

import type { SupportContact } from '@/features/moderation/api/safeguarding';
import { interfaceLanguages } from '@/schemas/interfaceLanguages';

import { loadReadyWords, readyMessage, type ReadyMessagePerson } from './readyMessage';

/** One contact with only the parts a test names. */
function contact(parts: Partial<SupportContact>): SupportContact {
  return {
    kind: '',
    label: '',
    phoneNumber: null,
    link: null,
    openingHours: null,
    note: null,
    ...parts,
  };
}

const emergency = contact({ kind: 'emergency', label: 'Emergency services', phoneNumber: '112' });
const textOnly = contact({ kind: 'emergency', label: 'Text line', phoneNumber: '113' });
const helpline = contact({
  kind: 'child_helpline',
  label: 'Helpline for children (ages 5 to 25)',
  phoneNumber: '116 111',
});
const directory = contact({
  kind: 'child_helpline',
  label: 'List',
  link: 'https://example.org/lines',
});

/**
 * The contacts of one country.
 *
 * @param rows - each as [kind, label, number], in the list's order
 */
function listed(...rows: [kind: string, label: string, phoneNumber: string][]): SupportContact[] {
  return rows.map(([kind, label, phoneNumber]) => contact({ kind, label, phoneNumber }));
}

/** Somebody under 18 in Sweden, unless a test says otherwise. */
function person(contacts: SupportContact[], parts: Partial<ReadyMessagePerson> = {}) {
  return { countryCode: 'SE', isAdult: false, contacts, ...parts };
}

/** The lists of the countries where the first number isn't always the right one. */
const lists: Record<string, SupportContact[]> = {
  US: listed(
    ['emergency', 'Emergency services', '911'],
    ['child_helpline', 'Childhelp', '1-800-422-4453'],
    ['crisis_youth', '988 Suicide and Crisis Lifeline', '988'],
  ),
  FR: listed(
    ['emergency', 'Urgences 112', '112'],
    ['child_helpline', '119 Enfance en danger', '119'],
    ['crisis_youth', '3114 Prévention du suicide', '3114'],
  ),
  BR: listed(
    ['emergency', 'Polícia Militar', '190'],
    ['emergency', 'SAMU', '192'],
    ['child_helpline', 'Disque 100', '100'],
    ['crisis_youth', 'CVV', '188'],
  ),
  NO: listed(
    ['emergency', 'Politi 112', '112'],
    ['emergency', 'Ambulanse 113', '113'],
    ['child_helpline', 'Alarmtelefonen', '116 111'],
    ['crisis_youth', 'Mental Helse', '116 123'],
  ),
  SG: listed(
    ['emergency', 'Police emergency', '999'],
    ['emergency', 'SCDF fire and ambulance', '995'],
    ['child_helpline', 'Tinkle Friend', '1800 274 4788'],
    ['crisis_youth', 'Samaritans of Singapore', '1767'],
  ),
  ZA: listed(
    ['emergency', 'Police emergency (SAPS)', '10111'],
    ['emergency', 'Emergency number from a mobile phone', '112'],
    ['child_helpline', 'Childline South Africa', '116'],
    ['crisis_youth', 'SADAG Suicide Crisis Helpline', '0800 567 567'],
  ),
  IE: listed(
    ['emergency', 'Emergency services', '112 or 999'],
    ['child_helpline', 'Childline (ISPCC), up to age 18', '1800 66 66 66'],
    ['crisis_youth', 'Text About It (text HELLO)', '50808'],
    ['crisis_youth', 'Pieta (or text HELP to 51444)', '1800 247 247'],
  ),
  AU: listed(
    ['emergency', 'Triple Zero', '000'],
    ['child_helpline', 'Kids Helpline (ages 5 to 25)', '1800 55 1800'],
    ['crisis_youth', 'Kids Helpline', '1800 55 1800'],
    ['crisis_youth', 'Lifeline (text 0477 13 11 14)', '13 11 14'],
  ),
  MX: listed(
    ['emergency', 'Emergencias 911', '911'],
    ['child_helpline', 'Línea de la Vida (todas las edades)', '800 911 2000'],
  ),
  IN: listed(
    ['emergency', 'Emergency Response Support System', '112'],
    ['child_helpline', 'Child Helpline', '1098'],
    ['crisis_youth', 'Tele MANAS', '14416'],
  ),
  RO: listed(
    ['emergency', 'Număr unic de urgență 112', '112'],
    ['child_helpline', 'Telefonul Copilului', '116 111'],
    ['crisis_youth', 'Telefonul Copilului (children and teens)', '116 111'],
  ),
  SE: listed(
    ['emergency', 'Nödnumret 112', '112'],
    ['child_helpline', 'Bris', '116 111'],
    ['crisis_youth', 'Självmordslinjen (Mind)', '90101'],
  ),
};

describe('the ready message', () => {
  // SAFETY's list of 1 January 2027: country, emergency number, line under 18, line for adults.
  it.each([
    ['US', '911', '988', '988'],
    ['FR', '112', '3114', '3114'],
    ['BR', '192', '188', '188'],
    ['NO', '113', '116 123', '116 123'],
    ['SG', '995', '1767', '1767'],
    ['ZA', '112', '116', '0800 567 567'],
    ['IE', '112', '1800 66 66 66', '1800 247 247'],
    ['AU', '000', '1800 55 1800', '13 11 14'],
    ['MX', '911', '800 911 2000', '800 911 2000'],
    ['IN', '112', '14416', '14416'],
    ['SE', '112', '116 111', '90101'],
  ])('in %s names %s, and %s under 18 or %s for an adult', async (code, number, young, adult) => {
    const words = await loadReadyWords('en');
    const contacts = lists[code] ?? [];
    const toYoung = readyMessage(words, { countryCode: code, isAdult: false, contacts });
    const toAdult = readyMessage(words, { countryCode: code, isAdult: true, contacts });
    expect(toYoung).toContain(`call ${number} now`);
    expect(toYoung).toContain(`: ${young}.`);
    expect(toAdult).toContain(`call ${number} now`);
    expect(toAdult).toContain(`: ${adult}.`);
  });

  it('names no helpline for an adult in Romania, and the children’s one under 18', async () => {
    const words = await loadReadyWords('en');
    const contacts = lists.RO ?? [];
    const toAdult = readyMessage(words, { countryCode: 'RO', isAdult: true, contacts });
    expect(toAdult).toContain('call 112 now');
    expect(toAdult).not.toContain('116 111');
    expect(toAdult).not.toContain('talk to somebody');
    const toYoung = readyMessage(words, { countryCode: 'RO', isAdult: false, contacts });
    expect(toYoung).toContain('call Telefonul Copilului: 116 111.');
  });

  it('speaks of an adult you trust only to somebody under 18', async () => {
    const words = await loadReadyWords('en');
    const contacts = lists.SE ?? [];
    expect(readyMessage(words, person(contacts))).toContain('an adult you trust');
    expect(readyMessage(words, person(contacts, { isAdult: true }))).not.toContain(
      'an adult you trust',
    );
  });

  it('takes the children’s helpline when the chosen line left the list', async () => {
    const words = await loadReadyWords('en');
    const contacts = (lists.IE ?? []).filter(({ phoneNumber }) => phoneNumber !== '1800 247 247');
    const message = readyMessage(words, { countryCode: 'IE', isAdult: true, contacts });
    expect(message).toContain(': 1800 66 66 66.');
  });

  it('leaves the brackets out of a helpline’s name', async () => {
    const message = readyMessage(
      await loadReadyWords('en'),
      person([emergency, textOnly, helpline]),
    );
    expect(message).toContain('call Helpline for children: 116 111.');
    expect(message).toContain('You did nothing wrong.');
  });

  it('points to a list of helplines when the country has no numbers', async () => {
    const message = readyMessage(
      await loadReadyWords('en'),
      person([directory], { countryCode: null }),
    );
    expect(message).toContain('call the emergency number where you are');
    expect(message).toContain('https://example.org/lines');
  });

  it('is not offered when there is neither a number nor a list', async () => {
    expect(readyMessage(await loadReadyWords('en'), person([emergency]))).toBeNull();
  });

  it('is in the person’s language, and in English for a language the site does not have', async () => {
    expect(readyMessage(await loadReadyWords('ro'), person([emergency, helpline]))).toContain(
      'Nu ai greșit cu nimic.',
    );
    expect(await loadReadyWords('xx')).toEqual(await loadReadyWords('en'));
    expect(await loadReadyWords(null)).toEqual(await loadReadyWords('en'));
  });

  it.each(interfaceLanguages)('leaves no gap open in %s', async (language) => {
    const words = await loadReadyWords(language);
    for (const contacts of [[emergency, helpline], [directory]]) {
      const message = readyMessage(words, person(contacts));
      expect(message).not.toBeNull();
      expect(message).not.toContain('{{');
    }
    expect(readyMessage(words, person([emergency, helpline]))).toMatch(/112.*116 111/);
  });
});
