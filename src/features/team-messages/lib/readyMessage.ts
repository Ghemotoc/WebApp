/**
 * The ready message that staff can add on a safeguarding case, in the person's language and with
 * the numbers of their country (story S1-E10-41; words by SAFETY, yes from LEGAL, 1 January 2027).
 *
 * Who calls it: PersonMessageField in the moderation feature. What it calls: the "ready" words in
 * src/locales/<language>/teamMessage.json, one small file, loaded when a case shows the form.
 * "You did nothing wrong" stands in these words, so they are offered only with "No action" (LEGAL).
 * The numbers come from the list of support contacts that staff keep; the choices below name only
 * which of them to take, and a line that left the list is replaced by the next best.
 */
import type { SupportContact } from '@/features/moderation/api/safeguarding';
import englishTeamMessage from '@/locales/en/teamMessage.json';

/** The words of each language, each in its own small download. */
const filesByPath = import.meta.glob<typeof englishTeamMessage>('/src/locales/*/teamMessage.json', {
  import: 'default',
});

/** The sentences of the ready message in one language, with {{gaps}} for the numbers. */
export type ReadyWords = (typeof englishTeamMessage)['ready'];

/**
 * Loads the ready words.
 *
 * @param language - the person's language, or null when it isn't known
 * @returns the words; English for a language we don't have
 * Errors: a failed download rejects.
 */
export async function loadReadyWords(language: string | null): Promise<ReadyWords> {
  const load = filesByPath[`/src/locales/${language ?? 'en'}/teamMessage.json`];
  const words = load === undefined ? englishTeamMessage : await load();
  return words.ready;
}

/**
 * Fills the {{gaps}} of a text.
 *
 * @returns the text
 */
function filled(text: string, values: Record<string, string>): string {
  return text.replace(/\{\{(\w+)\}\}/g, (gap, name: string) => values[name] ?? gap);
}

/**
 * The emergency number of the message, where the country's list starts with the police: somebody who
 * may hurt themselves needs the ambulance or the general number (SAFETY, 1 January 2027).
 */
const emergencyNumbers: Readonly<Record<string, string>> = {
  BR: '192',
  NO: '113',
  SG: '995',
  ZA: '112',
};

/**
 * The line for under 18 where the children's helpline is mainly about abuse, or only for young
 * pupils (SAFETY, 1 January 2027).
 */
const linesUnder18: Readonly<Record<string, string>> = {
  US: '988',
  FR: '3114',
  BR: '188',
  NO: '116 123',
  IN: '14416',
  SG: '1767',
};

/**
 * The line for adults where the first crisis line takes only texts, is for young people, or doesn't
 * exist (SAFETY, 1 January 2027).
 */
const linesForAdults: Readonly<Record<string, string>> = {
  IE: '1800 247 247',
  AU: '13 11 14',
  MX: '800 911 2000',
};

/** Countries without a checked line for adults: the message then names none. */
const withoutLineForAdults: readonly string[] = ['RO', 'IT'];

/** Who the message is for and the contacts of their country, in the order staff see them. */
export interface ReadyMessagePerson {
  countryCode: string | null;
  /** True only when the account says 18 or over; an unknown age counts as under 18. */
  isAdult: boolean;
  contacts: SupportContact[];
}

/** A contact with a number to call. */
type PhoneContact = SupportContact & { phoneNumber: string };

/**
 * The contacts that have a number.
 *
 * @returns them, in the list's order
 */
function phonesOf(contacts: SupportContact[]): PhoneContact[] {
  return contacts.filter((contact): contact is PhoneContact => contact.phoneNumber !== null);
}

/**
 * The helpline that fits the person's country and age.
 *
 * @returns the helpline; the first children's helpline when the one we want left the list;
 *   undefined when the country has none
 */
function helplineFor({ countryCode, isAdult, contacts }: ReadyMessagePerson) {
  const phones = phonesOf(contacts);
  const wanted = (isAdult ? linesForAdults : linesUnder18)[countryCode ?? ''];
  // Step 1: the line SAFETY chose for the country, or for other adults the first crisis line.
  const chosen =
    wanted === undefined
      ? phones.find((contact) => isAdult && contact.kind === 'crisis_youth')
      : phones.find((contact) => contact.phoneNumber === wanted);
  // Step 2: otherwise the first children's helpline.
  return chosen ?? phones.find((contact) => contact.kind === 'child_helpline');
}

/**
 * The emergency number of the person's country.
 *
 * @returns the number; of "112 or 999" the first, because "or" is English; undefined without one
 */
function emergencyNumberFor({ countryCode, contacts }: ReadyMessagePerson): string | undefined {
  const phones = phonesOf(contacts).filter((contact) => contact.kind === 'emergency');
  const wanted = phones.find(
    (contact) => contact.phoneNumber === emergencyNumbers[countryCode ?? ''],
  );
  return (wanted ?? phones[0])?.phoneNumber.split(' or ')[0];
}

/**
 * The sentence about somebody to talk to.
 *
 * @returns the helpline with its number, or the list of helplines; empty where we have no checked
 *   line for adults; null when there is nothing to name
 */
function talkSentence(words: ReadyWords, person: ReadyMessagePerson): string | null {
  if (person.isAdult && withoutLineForAdults.includes(person.countryCode ?? '')) return '';
  const helpline = helplineFor(person);
  if (helpline !== undefined) {
    return filled(words.helpline, {
      // "Kids Helpline (ages 5 to 25)" reads better in a sentence without the brackets.
      helplineName: helpline.label.replace(/\s*\([^)]*\)\s*$/, ''),
      helplineNumber: helpline.phoneNumber,
    });
  }
  const directoryLink = person.contacts.find(
    (contact) => contact.kind === 'child_helpline' && contact.link !== null,
  )?.link;
  return directoryLink ? filled(words.directory, { directoryLink }) : null;
}

/**
 * Writes the ready message for a person.
 *
 * @param words - the ready sentences in their language
 * @param person - their country, whether they are an adult, and the contacts of the country
 * @returns the message with the emergency number and a helpline for their age, or the list of
 *   helplines when the country has no numbers; null when there is nothing to name
 */
export function readyMessage(words: ReadyWords, person: ReadyMessagePerson): string | null {
  const talk = talkSentence(words, person);
  if (talk === null) return null;
  const emergencyNumber = emergencyNumberFor(person);
  return [
    words.worried,
    words.nothingWrong,
    emergencyNumber === undefined
      ? words.emergencyUnknown
      : filled(words.emergency, { emergencyNumber }),
    talk,
    // "An adult you trust" is for members under 18 only.
    person.isAdult ? '' : words.trustedAdult,
  ]
    .filter((sentence) => sentence !== '')
    .join(' ');
}
