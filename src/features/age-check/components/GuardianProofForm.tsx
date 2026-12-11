/**
 * GuardianProofForm: the parent's or guardian's two files (DIDIT-1b; board H21): their own ID,
 * the member's birth certificate, "I'm the parent or guardian of {{name}}.", "Show both whole
 * documents, nothing covered." (Robert, 11 Dec 2026, 11:55 UTC), "Deleted after the check", Send
 * (the one raspberry button) and "Not for me" as a text button.
 *
 * Who shows it: GuardianProofPage, while the link works.
 * What it calls: sendGuardianAgeProof() and declineGuardianAgeProof() (api/ageProof.ts) through
 * onSend and onDecline, which the page owns so it can show the outcome. The member is named by
 * pen name, else @username, never a real name (Robert, 11 Dec 2026, 11:54 UTC).
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { FieldProblem } from '@/components/ui/FieldProblem';

import type { AgeProofFailure, GuardianProofFiles } from '../api/ageProof';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { ProofDeletedLine } from './ProofDeletedLine';
import { ProofFileField } from './ProofFileField';

/** What the form needs. */
export interface GuardianProofFormProps {
  /** The member's pen name, else @username. */
  name: string;
  isSending: boolean;
  /** What went wrong on the last send, or null. */
  failure: AgeProofFailure | null;
  onSend: (files: GuardianProofFiles) => void;
  onDecline: () => void;
}

/** Which of the form's parts is missing, so the line shows beside it. */
type Missing = 'id' | 'certificate' | 'tick' | null;

/**
 * The first missing part, in the order the form shows them.
 *
 * @returns the part, or null when everything is there
 */
function firstMissing(id: File | null, certificate: File | null, isGuardian: boolean): Missing {
  if (id === null) return 'id';
  if (certificate === null) return 'certificate';
  if (!isGuardian) return 'tick';
  return null;
}

/**
 * The tick box and, when it was needed, the line saying so.
 *
 * @returns the checkbox row
 */
function GuardianTick(props: {
  name: string;
  isChecked: boolean;
  isMissing: boolean;
  onChange: (isChecked: boolean) => void;
}) {
  const { t } = useAgeProofTranslation();
  const problemId = 'guardian-proof-tick-problem';
  return (
    <div className="flex flex-col gap-2">
      <div className="flex items-start gap-3">
        <input
          id="guardian-proof-tick"
          type="checkbox"
          checked={props.isChecked}
          aria-describedby={props.isMissing ? problemId : undefined}
          aria-invalid={props.isMissing ? true : undefined}
          onChange={(event) => props.onChange(event.target.checked)}
          className="mt-1 size-6 shrink-0 cursor-pointer accent-(--link)"
        />
        <label
          htmlFor="guardian-proof-tick"
          className="type-body text-ink [overflow-wrap:anywhere]"
        >
          {t('guardian.tick', { name: props.name })}
        </label>
      </div>
      <FieldProblem id={problemId} isShown={props.isMissing}>
        {t('guardian.tickNeeded')}
      </FieldProblem>
    </div>
  );
}

/**
 * Renders the form.
 *
 * @returns the two files, the tick, the two lines, Send and Not for me
 */
export function GuardianProofForm({
  name,
  isSending,
  failure,
  onSend,
  onDecline,
}: GuardianProofFormProps) {
  const { t } = useAgeProofTranslation();
  const [guardianId, setGuardianId] = useState<File | null>(null);
  const [certificate, setCertificate] = useState<File | null>(null);
  const [isGuardian, setIsGuardian] = useState(false);
  const [missing, setMissing] = useState<Missing>(null);

  /** Sends both files once everything is there; says what is missing otherwise. */
  function send(event: FormEvent) {
    event.preventDefault();
    const nowMissing = firstMissing(guardianId, certificate, isGuardian);
    setMissing(nowMissing);
    if (nowMissing !== null || guardianId === null || certificate === null) return;
    onSend({ guardianId, birthCertificate: certificate, isGuardian });
  }

  // A file problem from the send (wrong type, too big) shows under the first file, where the
  // person starts again; "choose a file" shows under the one still empty.
  const sendProblem = failure === null ? null : t(`failures.${failure}`);
  return (
    <form noValidate onSubmit={send} className="flex flex-col gap-4">
      <ProofFileField
        id="guardian-proof-id"
        label={t('guardian.idLabel')}
        problem={missing === 'id' ? t('failures.no_file') : sendProblem}
        isDisabled={isSending}
        onChange={setGuardianId}
      />
      <ProofFileField
        id="guardian-proof-certificate"
        label={t('guardian.certificateLabel', { name })}
        problem={missing === 'certificate' ? t('failures.no_file') : null}
        isDisabled={isSending}
        onChange={setCertificate}
      />
      <GuardianTick
        name={name}
        isChecked={isGuardian}
        isMissing={missing === 'tick'}
        onChange={setIsGuardian}
      />
      <p className="m-0 type-meta text-ink-muted">{t('file.wholeBoth')}</p>
      <ProofDeletedLine />
      <Button type="submit" size="hero" className="w-full" disabled={isSending}>
        {isSending ? t('guardian.sending') : t('guardian.send')}
      </Button>
      <ButtonRow>
        <Button type="button" variant="text" disabled={isSending} onClick={onDecline}>
          {t('guardian.notForMe')}
        </Button>
      </ButtonRow>
    </form>
  );
}
