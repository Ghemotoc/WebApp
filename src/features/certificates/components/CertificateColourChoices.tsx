/**
 * CertificateColourChoices: the eight certificate colours as swatches (bundle G13a; a file of its
 * own since S1-E11-96, so the Classes page offers the same choice). A group of real radio buttons:
 * arrow keys move between them, a screen reader names each one ("Sea glass"), and the chosen one
 * carries a check mark, so the choice never rests on colour alone (DoD pill system).
 * Who shows it: CertificateLookPicker and TryCertificateSample. What it calls: the look helpers.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';

import {
  certificateColours,
  certificateFrameBackground,
  type CertificateLook,
} from '../lib/certificateLook';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

/** A colour swatch: a 44 px circle with a visible focus ring on the hidden radio's label. */
const swatchClasses =
  'relative flex size-11 cursor-pointer items-center justify-center rounded-full has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring) has-[:focus-visible]:outline-solid';

/** What the choice needs. */
interface CertificateLookChoiceProps {
  look: CertificateLook;
  onChange: (look: CertificateLook) => void;
}

/**
 * The colour swatches.
 *
 * @returns the radio group
 */
export function CertificateColourChoices({ look, onChange }: CertificateLookChoiceProps) {
  const { t } = useCertificatesTranslation();
  return (
    <fieldset className="m-0 flex flex-col gap-2 border-0 p-0">
      <legend className="mb-2 type-label text-ink">{t('look.colour')}</legend>
      <div className="flex flex-wrap gap-2">
        {certificateColours.map((colour) => (
          <label
            key={colour}
            className={swatchClasses}
            style={{ background: certificateFrameBackground(colour) }}
          >
            <input
              type="radio"
              name="certificate-colour"
              value={colour}
              checked={look.colour === colour}
              onChange={() => onChange({ ...look, colour })}
              className="sr-only"
            />
            <span className="sr-only">{t(`look.colours.${colour}`)}</span>
            {look.colour === colour && <CheckIcon size={16} className="text-white" />}
          </label>
        ))}
      </div>
    </fieldset>
  );
}
