/**
 * CertificateSentence: the line under the name on a certificate, "was a finalist in <programme>
 * with Class 9B, November 2026", with the programme or contest in bold (board G16, bundle G16;
 * story S1-E8-12 criterion 4: the programme and the result print on the sheet).
 *
 * The sentence follows the name, so it starts in lower case. A class certificate names the
 * programme and the class; a writing contest (S1-E11-15, CONTESTS-13b2c) names the contest in the
 * sheet's language and has no class. Programme names carry no "the", because they vary
 * ("Concursul de toamnă"; board-fixes G13).
 * Who shows it: CertificateSheet (the pupil's certificate) and CertificateLookPreview (the
 * teacher's preview before signing), so both say the same words. What it calls: i18next's Trans
 * with the translation function the caller fixed to the sheet's language, and certificateMonth().
 */
import type { TFunction } from 'i18next';
import { Trans } from 'react-i18next';

import type { CertificateResult } from '../api/certificates';
import { certificateMonth, type CertificateLanguage } from '../lib/certificateDate';

/** The class sentence for each result. */
const classSentenceKeys: Record<CertificateResult, string> = {
  winner: 'sheet.didWinner',
  finalist: 'sheet.didFinalist',
  participant: 'sheet.didParticipant',
  readers_choice: 'sheet.didReadersChoice',
};

/** The contest sentence for each result; a writing contest has no Readers' choice. */
const contestSentenceKeys: Record<CertificateResult, string> = {
  winner: 'sheet.didContestWinner',
  finalist: 'sheet.didContestFinalist',
  participant: 'sheet.didContestParticipant',
  // Only here so every result has a sentence: contests never give Readers' choice.
  readers_choice: 'sheet.didContestParticipant',
};

/** What the sentence says. */
export interface CertificateSentenceProps {
  result: CertificateResult;
  /** The programme's or the contest's name, already in the sheet's language. */
  programme: string;
  /** The class's name; ignored for a contest. */
  className: string;
  /** True for a writing contest, which has no class. */
  isContest: boolean;
  /** When the certificate was signed, from the database; the sentence ends with its month. */
  signedAt: string;
  language: CertificateLanguage;
  /** The certificates translation function, fixed to `language`. */
  t: TFunction;
}

/**
 * Renders the sentence with the programme in bold.
 *
 * @param props - see CertificateSentenceProps
 * @returns the words, to sit inside the caller's paragraph
 */
export function CertificateSentence({
  result,
  programme,
  className,
  isContest,
  signedAt,
  language,
  t,
}: CertificateSentenceProps) {
  // Step 1: pick the sentence for this kind of certificate and result.
  const sentenceKey = isContest ? contestSentenceKeys[result] : classSentenceKeys[result];
  // Step 2: the month and year in the sheet's language ("November 2026").
  const month = certificateMonth(signedAt, language);
  // Step 3: Trans swaps <b> in the locale text for a semibold span (Inter uses 400 and 600 only).
  return (
    <Trans
      t={t}
      i18nKey={sentenceKey}
      values={{ programme, className, month }}
      components={{ b: <strong className="font-semibold" /> }}
    />
  );
}
