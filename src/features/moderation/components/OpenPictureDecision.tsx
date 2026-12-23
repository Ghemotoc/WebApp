/**
 * OpenPictureDecision: what a moderator can decide on an open picture case (story S1-E10-18,
 * REPORT-1): "Sexual image of a minor", then the ordinary decision form.
 *
 * Once a record of a suspected abuse image exists (a known-image match keeps one before anyone
 * decides), the ordinary form offers only "No action": taking the picture down goes through the
 * step above, so the uploader hears nothing before the police. The database refuses it too.
 * Who shows it: CasePage (Decide). What it calls: useAbuseImageEvidence, which answers nothing on
 * a case without a record or to staff without the safeguarding permission.
 */
import type { useAbuseImageStep } from '../hooks/useAbuseImageStep';
import { useAbuseImageEvidence } from '../hooks/useAbuseImageEvidence';

import { AbuseImageStep } from './AbuseImageStep';
import { DecisionForm, type DecisionFormProps } from './DecisionForm';

/** What the part needs. */
interface OpenPictureDecisionProps {
  caseId: string;
  step: ReturnType<typeof useAbuseImageStep>;
  /** The ordinary form's parts, from CasePage. */
  decision: DecisionFormProps;
}

/**
 * Renders both.
 *
 * @returns the step and the form
 */
export function OpenPictureDecision({ caseId, step, decision }: OpenPictureDecisionProps) {
  const { evidence } = useAbuseImageEvidence(caseId);
  return (
    <>
      <AbuseImageStep caseId={caseId} step={step} />
      <DecisionForm {...decision} hasAbuseRecord={evidence !== null} />
    </>
  );
}
