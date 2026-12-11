/**
 * ProofFileField: one file for proof of age, with its label, the allowed types and a problem
 * beside it (DIDIT-1b; boards H20 and H21, "Drop the file here" / "Choose a file").
 *
 * Who shows it: OwnProofForm (one file) and GuardianProofForm (two). What it calls: onChange with
 * the chosen file; the form checks the type and size when it sends (api/ageProof.ts). A second
 * file replaces the first, as the board says.
 */
import { FieldProblem } from '@/components/ui/FieldProblem';

import { ageProofPickTypes } from '../api/ageProof';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/** What the field needs. */
export interface ProofFileFieldProps {
  id: string;
  label: string;
  /** The words beside the field when something is wrong, or null. */
  problem: string | null;
  isDisabled: boolean;
  onChange: (file: File | null) => void;
}

/**
 * Renders the label, the file input, the types line and the problem.
 *
 * @returns the field
 */
export function ProofFileField({ id, label, problem, isDisabled, onChange }: ProofFileFieldProps) {
  const { t } = useAgeProofTranslation();
  const hintId = `${id}-hint`;
  const problemId = `${id}-problem`;
  return (
    <div className="flex flex-col gap-2">
      <label
        htmlFor={id}
        className="type-label font-semibold text-ink-heading [overflow-wrap:anywhere]"
      >
        {label}
      </label>
      <input
        id={id}
        type="file"
        accept={ageProofPickTypes.join(',')}
        aria-describedby={problem === null ? hintId : `${hintId} ${problemId}`}
        aria-invalid={problem !== null}
        disabled={isDisabled}
        className="min-h-12 w-full rounded-field border border-dashed border-control-border bg-surface px-4 py-3 type-body text-ink file:mr-3 file:h-9 file:rounded-field file:border file:border-control-border file:bg-surface file:px-4 file:font-semibold file:text-ink-heading"
        onChange={(event) => onChange(event.target.files?.[0] ?? null)}
      />
      <p id={hintId} className="m-0 type-meta text-ink-muted">
        {t('file.hint')}
      </p>
      <FieldProblem id={problemId} isShown={problem !== null}>
        {problem}
      </FieldProblem>
    </div>
  );
}
