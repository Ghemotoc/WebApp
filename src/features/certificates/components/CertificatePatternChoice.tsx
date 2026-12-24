/**
 * CertificatePatternChoice: the faint pattern behind a certificate's text, as a drop-down with the
 * covers' own names (bundle G13a, board G14; a file of its own since S1-E11-96, so the Classes page
 * offers the same choice).
 * Who shows it: CertificateLookPicker and TryCertificateSample. What it calls: the look helpers.
 */
import { Select } from '@/components/ui/Select';

import {
  certificatePatternOf,
  certificatePatterns,
  type CertificateLook,
} from '../lib/certificateLook';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

/** What the choice needs. */
interface CertificatePatternChoiceProps {
  look: CertificateLook;
  onChange: (look: CertificateLook) => void;
  /** False on the Classes page, where the certificate beside it shows the pattern. */
  hasHint?: boolean;
}

/**
 * The pattern drop-down with its hint.
 *
 * @returns the field
 */
export function CertificatePatternChoice({
  look,
  onChange,
  hasHint = true,
}: CertificatePatternChoiceProps) {
  const { t } = useCertificatesTranslation();
  const options = certificatePatterns.map((pattern) => ({
    value: pattern,
    label: t(`look.patterns.${pattern}`),
  }));
  return (
    <div className="flex flex-col gap-2">
      <Select
        id="certificate-pattern"
        label={t('look.pattern')}
        isLabelAbove
        placement="form"
        options={options}
        value={look.pattern}
        descriptionId={hasHint ? 'certificate-pattern-hint' : undefined}
        onChange={(value) => onChange({ ...look, pattern: certificatePatternOf(value) })}
      />
      {hasHint && (
        <p id="certificate-pattern-hint" className="m-0 max-w-[480px] type-meta text-ink-muted">
          {t('look.patternHint')}
        </p>
      )}
    </div>
  );
}
