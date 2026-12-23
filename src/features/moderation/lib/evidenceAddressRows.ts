/**
 * The label rows for the IP addresses in the record of a suspected child sexual abuse image (story
 * S1-E10-23; Nora, SAFETY, 23 Dec 2026).
 *
 * The session's address is shown in full, because the police need it; the scrambled ones only as
 * kept or not, with the month of their key (the evidence pack carries the values).
 * Who calls it: AbuseImageEvidencePanel. What it calls next: nothing.
 */
import type { TFunction } from 'i18next';

import type { AbuseImageEvidence, PoliceRequest, RecordAddresses } from '../api/abuseImageEvidence';

/** One label and its value. */
interface AddressRow {
  label: string;
  value: string;
}

/** What every row needs to write its value. */
interface RowWords {
  t: TFunction<'moderation'>;
  format: Intl.DateTimeFormat;
  /** "None held", or the case that holds an address for the same account. */
  noneHeld: string;
}

/**
 * "Kept (scrambled with the key for 2026-12)", or that none is held.
 *
 * @param isKept - whether a scrambled address is there
 * @param period - the month of its key
 * @param words - the translations and the "none held" text
 * @returns the words
 */
function scrambledValue(isKept: boolean, period: string | null, words: RowWords) {
  if (!isKept) return words.noneHeld;
  return words.t('abuseEvidence.ipKept', { period: period ?? '' });
}

/**
 * The session's address with when it was used and that it may not be the upload's, or that none is
 * held.
 *
 * @param addresses - the addresses kept, or null when nothing was copied
 * @param words - the translations, the date format and the "none held" text
 * @returns the words
 */
function sessionValue(addresses: RecordAddresses | null, words: RowWords) {
  const address = addresses?.sessionIp ?? null;
  const usedAt = addresses?.sessionIpAt ?? null;
  if (address === null || usedAt === null) return words.noneHeld;
  const when = words.format.format(new Date(usedAt));
  return words.t('abuseEvidence.sessionIpKept', { address, when });
}

/**
 * "None held", or which case holds an address for the same account.
 *
 * @param otherCase - that case's reference, or null
 * @param t - the moderation translations
 * @returns the words
 */
function noneHeldText(otherCase: string | null, t: TFunction<'moderation'>) {
  if (otherCase === null) return t('abuseEvidence.noneHeld');
  return t('abuseEvidence.heldInCase', { reference: otherCase });
}

/**
 * Who asked, when and under which reference.
 *
 * @param request - the police request
 * @param t - the moderation translations
 * @param locale - the locale the dates are written in
 * @returns the words
 */
function policeRequestValue(request: PoliceRequest, t: TFunction<'moderation'>, locale: string) {
  // A day without a time: read it as UTC so no time zone moves it to the day before.
  const day = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeZone: 'UTC' });
  const when = day.format(new Date(request.requestedOn));
  return t('abuseEvidence.policeRequestBy', {
    name: request.name,
    reference: request.reference,
    when,
  });
}

/**
 * Builds the rows: the upload's address always, the other two once the record holds them.
 *
 * @param evidence - the record
 * @param t - the moderation translations
 * @param format - the date and time format, on the viewer's own clock
 * @returns the rows, in order
 */
export function evidenceAddressRows(
  evidence: AbuseImageEvidence,
  t: TFunction<'moderation'>,
  format: Intl.DateTimeFormat,
): AddressRow[] {
  const { addresses, addressesInCase, policeRequest } = evidence;
  // Step 1: the address the file came from.
  const uploadWords = { t, format, noneHeld: t('abuseEvidence.noneHeld') };
  const rows = [
    {
      label: t('abuseEvidence.ip'),
      value: scrambledValue(evidence.hasScrambledIp, evidence.ipPeriod, uploadWords),
    },
  ];
  // Step 2: the two copied when staff confirmed the image. No row while the switch is off, unless
  // another case holds them: the police may only get this pack (Nora, SAFETY, 23 Dec 2026).
  if (addresses !== null || addressesInCase !== null) {
    const words = { t, format, noneHeld: noneHeldText(addressesInCase, t) };
    const signUpPeriod = addresses?.signUpIpPeriod ?? null;
    rows.push(
      {
        label: t('abuseEvidence.signUpIp'),
        value: scrambledValue(addresses?.hasSignUpIp === true, signUpPeriod, words),
      },
      { label: t('abuseEvidence.sessionIp'), value: sessionValue(addresses, words) },
    );
  }
  // Step 3: until when, and the police request that can keep them longer.
  if (addresses !== null || evidence.hasScrambledIp) {
    rows.push({
      label: t('abuseEvidence.addressesUntil'),
      value: evidence.addressesHeld
        ? t('abuseEvidence.untilHoldLifted')
        : format.format(new Date(evidence.addressesUntil)),
    });
  }
  if (policeRequest !== null) {
    rows.push({
      label: t('abuseEvidence.policeRequest'),
      value: policeRequestValue(policeRequest, t, format.resolvedOptions().locale),
    });
  }
  return rows;
}
