/**
 * CertificateSheet: the certificate itself, an A4 page with real text (bundle CLASSES, part e;
 * story S1-E8-12 criterion 4; redrawn to board G16 in bundle G16, Robert's parked follow-ups,
 * 28 Nov 2026).
 *
 * What it shows, top to bottom and centred (G16): the seal, the kicker "A story well told", the
 * name it is awarded to (the pen name, or the @username without one; CERT-1), the sentence with the
 * result, the programme, the class and the month (CertificateSentence), the two signatures side
 * by side (the teacher above the school's name, then the product's name above "Issued by"; story
 * criterion 4: co-signed by us and the teacher) and the issued line: the date, "signed
 * electronically" (criterion 5's proposal for OPEN Q71), the link to the check and the code.
 * The words are in the certificate's own language (Romanian or English), whatever the page's
 * language, and the sheet says so with lang. The browser prints it as an A4 page (index.css,
 * "certificate-sheet"); its "Save as PDF" keeps the text as real, tagged text, not a picture
 * (proposal: a server-made PDF comes with S1-E11-09b).
 * A contest certificate (S1-E11-15 criterion 9; CONTESTS-13b2c) names the contest in the sheet's
 * language, has no school, class or teacher and only our signature.
 * Since bundle G13a the sheet sits in its look (CertificateFrame): the colour and faint pattern the
 * teacher chose at signing, and the seal at the top. The words are on near-white paper in fixed
 * dark ink, the same by day and at night, so they keep their contrast on every colour; the frame
 * prints in colour too. Since G13b the seal shows the school's crest when the teacher chose it and
 * its picture passed the check; until then, the cat.
 * Since S1-E11-96 the Classes page shows it as a sample: the same sheet, with a stand-in crest, no
 * link to the check (there is nothing to check) and no print rules of its own.
 * Who shows it: CertificatePage, TryCertificateSample (the sample) and ClassCertificateExport (G14),
 * which passes the real name the teacher typed for that print only (awardedName; never stored,
 * CERT-1). Decorative: the frame, pattern and seal, hidden from screen readers (no doodles; the
 * boards' QR code is left out).
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';

import { brand } from '@/config/brand';

import type { MyCertificate } from '../api/certificates';
import { certificateDate, type CertificateLanguage } from '../lib/certificateDate';
import { CertificateFrame } from './CertificateFrame';
import { CertificateSentence } from './CertificateSentence';
import { CertificateSeal } from './CertificateSeal';
import { useSignedCertificateCrest } from '../hooks/useCertificateCrest';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';
import { languageAttributes } from '@/lib/text-direction';

/** The paper's fixed inks (G13a): dark on near-white, whatever the theme. */
const ink = {
  text: 'text-[#2A1E14]',
  heading: 'text-[#2A0E33]',
  muted: 'text-[#5A4A40]',
  line: 'border-[#2A1E14]',
} as const;

/**
 * One signature: the name above a fine line, and what they sign as below it (board G16).
 *
 * @param props.name - who signs: the teacher, or the product's name
 * @param props.role - the line under it: the school, "Teacher leading the class" or "Issued by"
 * @returns the signature
 */
function Signature({ name, role }: { name: string; role: string }) {
  return (
    <div className="flex flex-col items-center">
      <span className={`font-heading type-subheading font-bold ${ink.heading}`}>{name}</span>
      {/* The line is as wide as the wider of the two, so it never looks cut under the name (S1-E11-133). */}
      <span className={`self-stretch border-t ${ink.line} pt-1 type-meta ${ink.muted}`}>
        {role}
      </span>
    </div>
  );
}

/**
 * The signatures side by side: the teacher's first for a class certificate, then ours. A contest
 * is ours alone (CONTESTS-13b2c).
 *
 * @param props.certificate - the certificate
 * @param props.t - the certificates translation function, fixed to the sheet's language
 * @returns the signature row
 */
function CertificateSignatures({ certificate, t }: { certificate: MyCertificate; t: TFunction }) {
  // The teacher signs for the school when there is one (Q71), otherwise as the class's teacher.
  const teacherRole = certificate.schoolName ?? t('sheet.teacherRole');
  return (
    <div className="flex flex-wrap justify-center gap-x-12 gap-y-3 pt-2">
      {!certificate.isContest && <Signature name={certificate.teacherName} role={teacherRole} />}
      <Signature name={brand.productName} role={t('sheet.issuedBy')} />
    </div>
  );
}

/**
 * The issued line: the date it was signed, "signed electronically", where to check it and the
 * code (board G16; story criteria 4 and 5).
 *
 * @param props.certificate - the certificate
 * @param props.language - its language
 * @param props.isSample - true for a sample, whose code can't be checked, so nothing is a link
 * @param props.t - the certificates translation function, fixed to that language
 * @returns the line
 */
function IssuedLine({
  certificate,
  language,
  isSample,
  t,
}: {
  certificate: MyCertificate;
  language: CertificateLanguage;
  isSample: boolean;
  t: TFunction;
}) {
  const checkAddress = `${brand.siteDomain}/verify`;
  return (
    <p className={`m-0 type-meta ${ink.muted}`}>
      {t('sheet.issuedSigned', { date: certificateDate(certificate.signedAt, language) })} ·{' '}
      {/* G13: a real link to the check, built from the site address in the brand config. */}
      {isSample ? (
        checkAddress
      ) : (
        <a
          href={`${brand.siteUrl}/verify?code=${encodeURIComponent(certificate.code)}`}
          className="underline underline-offset-2"
        >
          {checkAddress}
        </a>
      )}{' '}
      · {t('sheet.codeLabel')}{' '}
      <strong className="font-semibold whitespace-nowrap">{certificate.code}</strong>
    </p>
  );
}

/**
 * The programme's name in the sheet's language: a contest has one per language, a class one.
 *
 * @param certificate - the certificate
 * @param language - the sheet's language
 * @returns the name
 */
function programmeOf(certificate: MyCertificate, language: CertificateLanguage): string {
  if (certificate.isContest && certificate.contestName !== null) {
    return certificate.contestName[language];
  }
  return certificate.programmeName;
}

/**
 * Renders the certificate.
 *
 * @param props.certificate - the certificate
 * @param props.language - the language it prints in
 * @param props.awardedName - a name typed by the teacher for an export with real names (G14);
 *   left out, the sheet prints the pen name, or the @username without one
 * @param props.sample - given for a sample on a public page (S1-E11-96): the stand-in crest's
 *   address; left out for a real certificate
 * @returns the sheet
 */
export function CertificateSheet({
  certificate,
  language,
  awardedName = certificate.penName,
  sample,
}: {
  certificate: MyCertificate;
  language: CertificateLanguage;
  awardedName?: string;
  sample?: { crestUrl: string };
}) {
  useCertificatesTranslation();
  const { i18n } = useTranslation();
  const t = i18n.getFixedT(language, 'certificates');
  // G13b: the crest it was signed with, once its check passed; null keeps the cat.
  const signedCrest = useSignedCertificateCrest(certificate.crest).data ?? null;
  const isSample = sample !== undefined;
  // A sample sits under its section's own heading, so its kicker is one level down.
  const Kicker = isSample ? 'h3' : 'h2';
  return (
    <CertificateFrame
      look={certificate.look}
      patternId={`certificate-pattern-${certificate.id}`}
      // The print rules hide everything around a .certificate-sheet, which a public page must not.
      className={isSample ? undefined : 'certificate-sheet'}
    >
      <article
        {...languageAttributes(language)}
        aria-label={t('sheet.label')}
        // The printed sheet scales its name with the paper (clamp), like the words drawn on a
        // cover, so the page's type steps don't apply to it (e2e/support/lookCheck.ts).
        data-look-exempt=""
        className={`flex flex-col items-center gap-3 px-6 py-8 text-center sm:px-12 sm:py-12 ${ink.text}`}
      >
        <CertificateSeal
          look={certificate.look}
          size="large"
          crestUrl={sample?.crestUrl ?? signedCrest}
        />
        {/* G16: the kicker is the sheet's heading, so a screen reader finds the certificate. */}
        <Kicker className={`m-0 eyebrow-type ${ink.heading}`}>{t('sheet.kicker')}</Kicker>
        <p
          className={`m-0 font-story text-[clamp(28px,4vw,40px)] leading-tight font-semibold break-words ${ink.heading}`}
        >
          {awardedName}
        </p>
        <p className="m-0 max-w-[52ch] type-body">
          <CertificateSentence
            result={certificate.result}
            programme={programmeOf(certificate, language)}
            className={certificate.className}
            isContest={certificate.isContest}
            signedAt={certificate.signedAt}
            language={language}
            t={t}
          />
        </p>
        <CertificateSignatures certificate={certificate} t={t} />
        <IssuedLine certificate={certificate} language={language} isSample={isSample} t={t} />
      </article>
    </CertificateFrame>
  );
}
