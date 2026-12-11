/**
 * ClassCertificateExport: "Export with real names" on the teacher's Certificates page (board G14,
 * canvas Version 55, bundle CERT-1).
 *
 * Why: pupils' certificates print the pen name, or the @username without one, and no real name is
 * ever stored (Robert, 11 Dec 2026, 14:11 UTC; CLAUDE.md rule 5). For printing at school the
 * teacher types each pupil's real name here; the names live only in this component's state, go
 * only into the printed sheets and are never saved or sent to our servers. Closing the page
 * forgets them.
 * What it shows: one field a @username (each pupil once, even with two certificates), then the
 * quiet Export PDFs button. The sheets sit in a print-only stack (index.css, "certificate-export"),
 * one A4 page each, and Export PDFs opens the browser's print, where "Save as PDF" makes the files.
 * Who shows it: ClassCertificatesPage, under the signed list, when the class has certificates
 * that aren't revoked.
 * What it calls: CertificateSheet (with awardedName) and window.print(); no database call.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import type { ClassCertificate } from '../api/classCertificates';
import { certificateLanguageOf } from '../lib/certificateDate';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

import { CertificateSheet } from './CertificateSheet';

/** Typed real names by username; React state only, never stored (CERT-1). */
type RealNames = Record<string, string>;

/**
 * Each pupil once, in the list's order, so a pupil with two certificates gets one field.
 *
 * @param certificates - the class's certificates that aren't revoked
 * @returns the usernames
 */
function handlesOf(certificates: ClassCertificate[]): string[] {
  const handles: string[] = [];
  for (const certificate of certificates) {
    if (!handles.includes(certificate.studentHandle)) handles.push(certificate.studentHandle);
  }
  return handles;
}

/**
 * One row: the @username and the field for the real name.
 *
 * @param props.handle - the pupil's username
 * @param props.value - what is typed
 * @param props.onChange - called as the teacher types
 * @returns the row
 */
function RealNameRow({
  handle,
  value,
  onChange,
}: {
  handle: string;
  value: string;
  onChange: (value: string) => void;
}) {
  const { t } = useCertificatesTranslation();
  return (
    <li className="flex flex-wrap items-center justify-between gap-3 border-t border-hairline py-3">
      <span aria-hidden="true" className="type-label font-semibold break-words text-ink-heading">
        @{handle}
      </span>
      <div className="w-full max-w-[320px]">
        {/* The label names the pupil for screen readers; the row shows the @username. autoComplete
            is off so the browser doesn't keep the names either. */}
        <TextInput
          id={`real-name-${handle}`}
          label={t('class.export.realNameFor', { handle: `@${handle}` })}
          isLabelHidden
          placeholder={t('class.export.placeholder')}
          value={value}
          maxLength={120}
          autoComplete="off"
          spellCheck={false}
          onChange={(event) => onChange(event.target.value)}
        />
      </div>
    </li>
  );
}

/**
 * The print-only stack of sheets, each with the typed real name or, left empty, the pen name.
 *
 * @param props.certificates - the certificates to print
 * @param props.names - the typed real names by username
 * @returns the stack (hidden on screen)
 */
function ExportSheets({
  certificates,
  names,
}: {
  certificates: ClassCertificate[];
  names: RealNames;
}) {
  const { i18n } = useCertificatesTranslation();
  // The sheets print in the page's language, as on a pupil's own certificate page.
  const language = certificateLanguageOf(i18n.language);
  return (
    <div className="certificate-export" aria-hidden="true">
      {certificates.map((certificate) => {
        const typed = (names[certificate.studentHandle] ?? '').trim();
        return (
          <CertificateSheet
            key={certificate.code}
            certificate={certificate.sheet}
            language={language}
            awardedName={typed === '' ? certificate.sheet.penName : typed}
          />
        );
      })}
    </div>
  );
}

/**
 * Renders the card, or nothing when every certificate is revoked.
 *
 * @param props.certificates - the class's certificates
 * @returns the section
 */
export function ClassCertificateExport({ certificates }: { certificates: ClassCertificate[] }) {
  const { t } = useCertificatesTranslation();
  const [names, setNames] = useState<RealNames>({});
  const printable = certificates.filter((certificate) => !certificate.isRevoked);
  if (printable.length === 0) return null;
  return (
    <section
      aria-labelledby="export-real-names-heading"
      className="flex flex-col gap-4 rounded-card bg-surface p-6"
    >
      <h2 id="export-real-names-heading" className="m-0 type-heading text-ink-heading">
        {t('class.export.title')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('class.export.intro')}</p>
      <ul className="m-0 flex list-none flex-col p-0">
        {handlesOf(printable).map((handle) => (
          <RealNameRow
            key={handle}
            handle={handle}
            value={names[handle] ?? ''}
            onChange={(value) => setNames((typed) => ({ ...typed, [handle]: value }))}
          />
        ))}
      </ul>
      <div className="flex flex-wrap items-center gap-3">
        <Button variant="secondary" onClick={() => window.print()}>
          {t('class.export.button')}
        </Button>
      </div>
      <ul className="m-0 flex list-disc flex-col gap-1 pl-5 type-meta text-ink-muted">
        <li>{t('class.export.ruleName')}</li>
        <li>{t('class.export.ruleExport')}</li>
      </ul>
      <ExportSheets certificates={printable} names={names} />
    </section>
  );
}
