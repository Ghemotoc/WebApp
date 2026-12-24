/**
 * TryCertificateSample: the certificate a visitor of the Classes page changes (S1-E11-96): the live
 * sheet (CertificateSheet) with the teacher's own choices of colour and pattern beside it, a name,
 * a result and the seal. The school's crest is a stand-in drawn for this page: no real school's
 * crest, and nothing can be uploaded. The code belongs to no certificate, so the sheet is a sample
 * without a link to the check.
 * The choices live in this tab (useTriedValue) and stay when the language changes; nothing is
 * stored or sent. The default export of a lazy chunk, which carries the certificate texts.
 * Who shows it: TryCertificateBlock. What it calls: the certificates feature's own components.
 */
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { TextInput } from '@/components/ui/TextInput';
import { brand } from '@/config/brand';
import type { MyCertificate } from '@/features/certificates/api/certificates';
import { CertificateColourChoices } from '@/features/certificates/components/CertificateColourChoices';
import { CertificatePatternChoice } from '@/features/certificates/components/CertificatePatternChoice';
import { CertificateSheet } from '@/features/certificates/components/CertificateSheet';
import {
  certificateColourOf,
  certificatePatternOf,
  certificateSealOf,
  certificateSeals,
  type CertificateLook,
} from '@/features/certificates/lib/certificateLook';
import { useCertificatesTranslation } from '@/features/certificates/registerCertificatesTranslations';
import { writtenLanguageFor } from '@/schemas/interfaceLanguages';
import type { LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** The stand-in crest, drawn for this page. */
const standInCrest = '/landing/school-crest.svg';

/** The code printed on the sample; no real certificate has it. */
const sampleCode = '8F2K-4Q7D';

/** The longest name a visitor can type, as on the teacher's export. */
const longestName = 40;

/** The results the sample offers; Readers' choice is left out, as in the drawing. */
const sampleResults = ['participant', 'finalist', 'winner'] as const;

/** One of the sample's results. */
type SampleResult = (typeof sampleResults)[number];

/** The words of the sample, from the CMS. */
export interface TryCertificateSampleProps {
  /** The block's id: the tab's memory of the choices is kept under it. */
  sampleKey: string;
  language: LandingLanguage;
  personName: string;
  programmeName: string;
  className: string;
  teacherName: string;
}

/**
 * The look the visitor picked, kept for this tab.
 *
 * @param sampleKey - the block's id
 * @returns the look and the function that changes it
 */
function useTriedLook(sampleKey: string): [CertificateLook, (look: CertificateLook) => void] {
  // One text, "plum,dots,cat"; the drawing opens on Plum with polka dots and the cat.
  const [words, setWords] = useTriedValue(`${sampleKey}-look`, 'plum,dots,cat');
  const [colour, pattern, seal] = words.split(',');
  return [
    {
      colour: certificateColourOf(colour),
      pattern: certificatePatternOf(pattern),
      seal: certificateSealOf(seal),
      crestColours: 'own',
    },
    (look) => setWords([look.colour, look.pattern, look.seal].join(',')),
  ];
}

/** The colour, the pattern and the seal: the teacher's choices, without the crest's upload. */
function LookChoices(props: { look: CertificateLook; onChange: (look: CertificateLook) => void }) {
  const { t } = useCertificatesTranslation();
  const seals = certificateSeals.map((seal) => ({
    value: seal,
    label: t(`look.seals.${seal}`, { productName: brand.productName }),
  }));
  return (
    <>
      <CertificateColourChoices look={props.look} onChange={props.onChange} />
      <CertificatePatternChoice look={props.look} onChange={props.onChange} hasHint={false} />
      <SegmentedControl
        legend={t('look.seal')}
        name="sample-certificate-seal"
        options={seals}
        value={props.look.seal}
        onChange={(seal) => props.onChange({ ...props.look, seal })}
      />
    </>
  );
}

/**
 * The sample as the sheet reads a certificate. It is dated today, like the teacher's preview.
 *
 * @param words - the sample's words
 * @param result - the picked result
 * @param look - the picked look
 * @returns a certificate that exists only on this page
 */
function sampleCertificateOf(
  words: TryCertificateSampleProps,
  result: SampleResult,
  look: CertificateLook,
): MyCertificate {
  return {
    id: words.sampleKey,
    code: sampleCode,
    programmeName: words.programmeName,
    result,
    className: words.className,
    schoolName: null,
    teacherName: words.teacherName,
    signedAt: new Date().toISOString(),
    isRevoked: false,
    penName: words.personName,
    signatoryName: '',
    isContest: false,
    contestName: null,
    look,
    crest: null,
  };
}

/**
 * Renders the choices and the certificate.
 *
 * @returns the choices, with the sheet beside them from 1024 px
 */
export default function TryCertificateSample(props: TryCertificateSampleProps) {
  const { t: tPage } = useLandingPageTranslation();
  const { t } = useCertificatesTranslation();
  const [name, setName] = useTriedValue(`${props.sampleKey}-name`, props.personName);
  const [storedResult, setResult] = useTriedValue(`${props.sampleKey}-result`, 'winner');
  const [look, setLook] = useTriedLook(props.sampleKey);
  const result = sampleResults.find((known) => known === storedResult) ?? 'winner';
  return (
    <div className="grid items-start gap-8 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.6fr)] lg:gap-12">
      <div className="flex min-w-0 flex-col gap-6 px-2 sm:px-0">
        <TextInput
          id="sample-certificate-name"
          label={tPage('tryCertificate.name')}
          value={name}
          maxLength={longestName}
          autoComplete="off"
          onChange={(event) => setName(event.target.value)}
        />
        <SegmentedControl
          legend={tPage('tryCertificate.result')}
          name="sample-certificate-result"
          options={sampleResults.map((value) => ({ value, label: t(`results.${value}`) }))}
          value={result}
          onChange={setResult}
        />
        <LookChoices look={look} onChange={setLook} />
      </div>
      <CertificateSheet
        certificate={sampleCertificateOf(props, result, look)}
        // The certificate's own lines exist in Romanian and English (S1-E8-12).
        language={writtenLanguageFor(props.language)}
        // An empty field keeps the line's height, so the sheet doesn't jump while someone types.
        awardedName={name.trim() === '' ? '\u00a0' : name}
        sample={{ crestUrl: standInCrest }}
      />
    </div>
  );
}
