/**
 * OwnProofForm: the member sends one whole document (DIDIT-1b; board H20): the kind, one file,
 * "Show the whole document, nothing covered." (Robert, 11 Dec 2026, 11:55 UTC: covered documents
 * are too easy to fake), "Deleted after the check" and Send proof, the one raspberry button.
 *
 * Who shows it: AgeProofPage, with Own ID chosen.
 * What it calls: sendOwnAgeProof() (api/ageProof.ts), then onSent so the page moves on to
 * "Proof received" (/age-check/proof/sent). A problem shows beside the file in words.
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/Select';
import { requireClient } from '@/features/account/hooks/useMyNames';

import { ageProofDocumentKinds, type AgeProofDocumentKind } from '../../../schemas/ageProof';
import { AgeProofError, sendOwnAgeProof, type AgeProofFailure } from '../api/ageProof';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { ProofDeletedLine } from './ProofDeletedLine';
import { ProofFileField } from './ProofFileField';

/** What the form needs. */
export interface OwnProofFormProps {
  onSent: () => Promise<unknown>;
}

/**
 * The kind picked, from the drop-down's value.
 *
 * @returns the kind, passport when the value is unknown
 */
function kindOf(value: string): AgeProofDocumentKind {
  return ageProofDocumentKinds.find((kind) => kind === value) ?? 'passport';
}

/**
 * Renders the form.
 *
 * @returns the kind, the file, the two lines and Send proof
 */
export function OwnProofForm({ onSent }: OwnProofFormProps) {
  const { t } = useAgeProofTranslation();
  const [kind, setKind] = useState<AgeProofDocumentKind>('passport');
  const [file, setFile] = useState<File | null>(null);
  const [failure, setFailure] = useState<AgeProofFailure | null>(null);
  const [isSending, setIsSending] = useState(false);

  /** Uploads the file and puts it in the manual check; says what is wrong otherwise. */
  async function send(event: FormEvent) {
    event.preventDefault();
    if (file === null) {
      setFailure('no_file');
      return;
    }
    setIsSending(true);
    setFailure(null);
    try {
      await sendOwnAgeProof(await requireClient(), kind, file);
      await onSent();
    } catch (error: unknown) {
      setFailure(error instanceof AgeProofError ? error.failure : 'unavailable');
    } finally {
      setIsSending(false);
    }
  }

  return (
    <form noValidate onSubmit={(event) => void send(event)} className="flex flex-col gap-4">
      <Select
        id="age-proof-kind"
        label={t('kinds.label')}
        isLabelVisible
        placement="form"
        value={kind}
        onChange={(value) => setKind(kindOf(value))}
        options={ageProofDocumentKinds.map((each) => ({ value: each, label: t(`kinds.${each}`) }))}
      />
      <ProofFileField
        id="age-proof-file"
        label={t('file.label')}
        problem={failure === null ? null : t(`failures.${failure}`)}
        isDisabled={isSending}
        onChange={setFile}
      />
      <p className="m-0 type-meta text-ink-muted">{t('file.whole')}</p>
      <ProofDeletedLine />
      <Button type="submit" size="hero" className="w-full" disabled={isSending}>
        {isSending ? t('own.sending') : t('own.send')}
      </Button>
    </form>
  );
}
