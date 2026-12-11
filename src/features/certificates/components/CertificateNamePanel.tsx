/**
 * CertificateNamePanel: the "Name and language" panel beside a certificate (board G16, canvas
 * Version 55, bundle CERT-1; replaces PrintedNameForm of bundle CLASSES, part e, and BOOKS-8c).
 *
 * Why no name field: a pupil's certificate prints the pen name, or the @username without one; a pen
 * name may be a real name if the pupil chooses it. Only the teacher can export class certificates
 * with real names, typed at export and never stored (Robert, 11 Dec 2026, 14:11 UTC, DESIGN
 * canvas V55; CERT-1). So the panel shows the printed name as text with a link to change the pen
 * name in Settings, the language the certificate prints in and Print or save as PDF.
 * Who shows it: CertificatePage, for a certificate that isn't revoked.
 * What it calls: window.print(); the link goes to Settings › Profile (/settings#profile).
 */
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { brand } from '@/config/brand';

import type { MyCertificate } from '../api/certificates';
import { certificateLanguageOf, type CertificateLanguage } from '../lib/certificateDate';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

/** The two languages, each named in its own language (WCAG 3.1.2). */
const languageOptions = [
  { value: 'ro', label: 'Română', lang: 'ro' },
  { value: 'en', label: 'English', lang: 'en' },
] as const;

/** What the panel needs. */
interface CertificateNamePanelProps {
  /** The certificate. */
  certificate: MyCertificate;
  /** The language the sheet prints in. */
  language: CertificateLanguage;
  /** Called when the member picks the other language. */
  onLanguageChange: (language: CertificateLanguage) => void;
}

/**
 * The printed name as text, the rule under it and the link to change the pen name (G16).
 *
 * @param props.name - the pen name, or the @username without one
 * @returns the block
 */
function PrintedName({ name }: { name: string }) {
  const { t } = useCertificatesTranslation();
  return (
    <div className="flex flex-col gap-2">
      <span className="type-label font-semibold text-ink-heading">{t('name.label')}</span>
      <span className="type-body font-semibold break-words text-ink">{name}</span>
      <p className="m-0 type-meta text-ink-muted">
        {t('name.rule')}{' '}
        <Link
          to="/settings#profile"
          className="font-semibold text-link no-underline hover:underline"
        >
          {t('name.change')}
        </Link>
      </p>
    </div>
  );
}

/**
 * Renders the panel.
 *
 * @param props - see CertificateNamePanelProps
 * @returns the section
 */
export function CertificateNamePanel({
  certificate,
  language,
  onLanguageChange,
}: CertificateNamePanelProps) {
  const { t } = useCertificatesTranslation();
  return (
    <section
      aria-labelledby="name-and-language-heading"
      className="flex min-w-0 flex-col gap-4 rounded-card border border-border bg-paper p-5"
    >
      <h2 id="name-and-language-heading" className="m-0 type-subheading text-ink-heading">
        {t('name.title')}
      </h2>
      <PrintedName name={certificate.penName} />
      <SegmentedControl
        legend={t('page.languageLabel')}
        name="certificate-language"
        options={languageOptions}
        value={language}
        onChange={(value) => onLanguageChange(certificateLanguageOf(value))}
      />
      {/* Print carries no icon: the reader's 345 KB budget has no room for one more chunk in the
          router's preload lists (docs/board-fixes.md, G16). */}
      <div className="flex flex-wrap items-center gap-3">
        <Button size="lg" onClick={() => window.print()}>
          {t('page.print')}
        </Button>
      </div>
      <p className="m-0 type-meta text-ink-muted">
        {t('page.checkAt', { domain: brand.siteDomain, code: certificate.code })}
      </p>
    </section>
  );
}
