/**
 * ProofDeletedLine: "Deleted after the check" with the GDPR line in its "i" (DIDIT-1b; boards H20
 * and H21; Robert's I TIP rule, 10 Dec 2026). The line in the tip isn't needed to finish the form;
 * the ticket (board H19) says it in full.
 *
 * Who shows it: OwnProofForm and GuardianProofForm. What it calls: FactTip.
 */
import { FactTip } from '@/components/ui/FactTip';

import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/**
 * Renders the line.
 *
 * @returns the fact with its tip
 */
export function ProofDeletedLine() {
  const { t } = useAgeProofTranslation();
  return (
    <FactTip
      fact={t('file.deleted')}
      text={t('file.deletedTip')}
      buttonLabel={t('file.deletedTipButton')}
      className="text-ink-muted"
    />
  );
}
