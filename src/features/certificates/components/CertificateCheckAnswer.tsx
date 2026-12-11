/**
 * CertificateCheckAnswer: the answer box of the public check (board G17, user story 8.17; bundle
 * BOOKS-8, part 8c).
 *
 * What it shows: for a real certificate, "Real certificate · checked just now", the result and the
 * programme, who it was given to (the pen name, or the @username without one; never a real
 * name, CERT-1, board G17 V55, Robert 11 Dec 2026), the class and school, who signed it and when,
 * and that only the pen name or @username shows. A withdrawn certificate says so, with the date. A retired or unknown code says so in one line.
 * Who shows it: VerifyCertificatePage, under the code field in the "Check a code" card.
 * Since NEWLOOK-10 (board G17, kit `.clreal`) the answer is a box with a 1 px edge: a real
 * certificate starts with a round green tick beside "Real certificate · checked just now", the
 * result in bold with the programme, and the sentence; the note on the name sits under the box.
 * What it calls: CheckIcon; the answer comes from useCertificateCheck().
 */
import { CheckIcon } from '@/components/icons/CheckIcon';
import { MetaLine } from '@/components/ui/MetaLine';

import type { CertificateCheck } from '../api/certificates';
import { certificateDate, certificateLanguageOf } from '../lib/certificateDate';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

/** The box every answer sits in: the box colour, a 1 px edge and the 12 px corner (board G17). */
const boxClasses = 'flex flex-col gap-1 rounded-field border border-border bg-surface px-5 py-4';

/**
 * The "Given with … Signed by … on …" sentence of a known certificate.
 *
 * @param props.check - the answer of a valid certificate
 * @returns the sentence
 */
function GivenInSentence({ check }: { check: CertificateCheck }) {
  const { t, i18n } = useCertificatesTranslation();
  const date =
    check.signedAt === null
      ? ''
      : certificateDate(check.signedAt, certificateLanguageOf(i18n.language));
  const values = {
    name: check.shownName ?? '',
    className: check.className ?? '',
    school: check.schoolName ?? '',
    teacher: check.teacherName ?? '',
    date,
  };
  // Step 1: a contest certificate is given by the product; a class one names its class and school.
  // With a shown name (G17 V55) the sentence starts "Given to @lia.writes with …".
  const prefix = check.shownName === null ? 'verify.givenIn' : 'verify.givenTo';
  let givenIn = t(`${prefix}Contest`, values);
  if (!check.isContest) {
    givenIn =
      check.schoolName === null ? t(`${prefix}Class`, values) : t(`${prefix}School`, values);
  }
  // Step 2: who signed it: the teacher for a class, the product for a contest.
  const signedBy = check.isContest
    ? t('verify.signedByProduct', values)
    : t('verify.signedByTeacher', values);
  return <p className="m-0 type-body text-ink">{`${givenIn} ${signedBy}`}</p>;
}

/**
 * The heading: the result and the programme ("Finalist · Autumn short story contest").
 *
 * @param props.check - the answer of a known certificate
 * @returns the heading
 */
function AnswerHeading({ check }: { check: CertificateCheck }) {
  const { t } = useCertificatesTranslation();
  const result = check.result === null ? '' : t(`results.${check.result}`);
  const programme = check.programmeName ?? '';
  // The result in bold, then the programme after a middot, as drawn.
  const joiner = result !== '' && programme !== '' ? ' · ' : '';
  return (
    <h3 className="m-0 type-body font-normal break-words text-ink">
      <strong className="font-semibold text-ink-heading">{result}</strong>
      {joiner}
      {programme}
    </h3>
  );
}

/**
 * The answer for a certificate that is real and still valid.
 *
 * @param props.check - the answer
 * @returns the box and the note under it
 */
function RealAnswer({ check }: { check: CertificateCheck }) {
  const { t } = useCertificatesTranslation();
  return (
    <>
      <section aria-label={t('verify.valid')} className={`${boxClasses} flex-row gap-3`}>
        {/* The round green tick: words beside it say the same, so colour isn't the only sign. */}
        <span
          aria-hidden="true"
          className="inline-flex size-8 shrink-0 items-center justify-center rounded-full bg-(--success-text) text-paper"
        >
          <CheckIcon size={16} />
        </span>
        <div className="flex min-w-0 flex-col gap-1">
          <MetaLine
            facts={[
              { text: t('verify.realState'), kind: 'state' },
              { text: t('verify.checkedNow') },
            ]}
          />
          <AnswerHeading check={check} />
          <GivenInSentence check={check} />
        </div>
      </section>
      <p className="m-0 max-w-none type-meta text-ink-muted">{t('verify.nameNote')}</p>
    </>
  );
}

/**
 * The answer for a withdrawn certificate: it says so, with the date, and shows no name.
 *
 * @param props.check - the answer
 * @returns the box
 */
function RevokedAnswer({ check }: { check: CertificateCheck }) {
  const { t, i18n } = useCertificatesTranslation();
  const language = certificateLanguageOf(i18n.language);
  const date = check.revokedAt === null ? '' : certificateDate(check.revokedAt, language);
  return (
    <section aria-label={t('verify.revoked')} className={boxClasses}>
      <MetaLine
        facts={[
          { text: t('verify.revokedState'), kind: 'urgent' },
          { text: t('verify.checkedNow') },
        ]}
      />
      <AnswerHeading check={check} />
      <p className="m-0 type-body text-ink">{t('verify.revokedOn', { date })}</p>
    </section>
  );
}

/**
 * Renders the answer that matches the certificate's status.
 *
 * @param props.check - the answer from verify_certificate()
 * @returns the answer box
 */
export function CertificateCheckAnswer({ check }: { check: CertificateCheck }) {
  const { t } = useCertificatesTranslation();
  if (check.status === 'valid') return <RealAnswer check={check} />;
  if (check.status === 'revoked') return <RevokedAnswer check={check} />;
  // A retired or unknown code: one line, no details (S1-E8-12 criterion 8).
  return (
    <section aria-label={t(`verify.${check.status}`)} className={boxClasses}>
      <p className="m-0 type-body text-ink">{t(`verify.${check.status}`)}</p>
    </section>
  );
}
