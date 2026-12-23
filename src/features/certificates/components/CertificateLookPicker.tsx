/**
 * CertificateLookPicker: the "Look" section of the teacher's certificates form: the colour, the
 * faint pattern behind the text and what the seal shows (bundle G13a and G13b; board G14, bundle
 * BOOKS-8, part 8c).
 *
 * Each choice is a component of its own: CertificateColourChoices, CertificatePatternChoice and
 * CertificateSealChoices. The preview of what the teacher signs is CertificateLookPreview, beside
 * the form.
 * Who shows it: ClassResultsForm and CompetitionCertificatesForm.
 * What it calls: the three choices.
 */
import type { CertificateLook } from '../lib/certificateLook';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

import { CertificateColourChoices } from './CertificateColourChoices';
import { CertificatePatternChoice } from './CertificatePatternChoice';
import { CertificateSealChoices } from './CertificateSealChoices';

/** What the picker needs. */
interface CertificateLookPickerProps {
  look: CertificateLook;
  onChange: (look: CertificateLook) => void;
}

/**
 * Renders the section.
 *
 * @param props.look - the look chosen so far
 * @param props.onChange - called with the new look
 * @param props.space - the class's address and ID, for its crest
 * @returns the section
 */
export function CertificateLookPicker({
  look,
  onChange,
  space,
}: CertificateLookPickerProps & { space: { slug: string; spaceId: string } }) {
  const { t } = useCertificatesTranslation();
  return (
    <section
      aria-labelledby="certificate-look-heading"
      className="flex flex-col gap-4 border-t border-hairline pt-6"
    >
      <h2 id="certificate-look-heading" className="m-0 type-heading text-ink-heading">
        {t('look.title')}
      </h2>
      <CertificateColourChoices look={look} onChange={onChange} />
      <CertificatePatternChoice look={look} onChange={onChange} />
      <CertificateSealChoices look={look} onChange={onChange} space={space} />
    </section>
  );
}
