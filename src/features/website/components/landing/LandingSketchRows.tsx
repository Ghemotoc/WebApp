/**
 * LandingSketchRows: the small row under the try-it editor's bar (Robert, 12 Dec 2026).
 * - Link: a field for the address with Add link and Cancel. An address the platform doesn't allow
 *   (only http, https and mailto) gets a plain message beside the field.
 * The Picture row was removed with the Picture button (Robert, 13 Dec 2026: pictures aren't
 * available yet).
 * Who uses it: LandingWriteSketch. What it calls: FieldProblem.
 */
import { useEffect, useId, useRef, useState, type FormEvent } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { FieldProblem } from '@/components/ui/FieldProblem';

import { useSketchTranslation } from '../../registerSketchTranslations';

/** A row's frame: the box colour, under the bar. */
const rowClassName =
  'flex flex-wrap items-center gap-3 border-b border-hairline bg-surface px-4 py-3 type-body';

/**
 * The link row.
 *
 * @param props.onAdd - sets the link; returns false when the address isn't allowed
 * @param props.onClose - closes the row
 * @returns the row
 */
export function SketchLinkRow({
  onAdd,
  onClose,
}: {
  onAdd: (address: string) => boolean;
  onClose: () => void;
}) {
  const { t } = useSketchTranslation();
  const fieldId = useId();
  const problemId = useId();
  const [address, setAddress] = useState('');
  const [hasProblem, setHasProblem] = useState(false);
  const fieldRef = useRef<HTMLInputElement>(null);
  // The visitor pressed Link to type an address, so the field takes the focus when it opens.
  useEffect(() => fieldRef.current?.focus(), []);
  /** Adds the link, or says why it can't. */
  function submit(event: FormEvent) {
    event.preventDefault();
    if (onAdd(address)) onClose();
    else setHasProblem(true);
  }
  return (
    <form className={rowClassName} onSubmit={submit}>
      <label htmlFor={fieldId} className="type-label text-ink-heading">
        {t('linkLabel')}
      </label>
      <input
        id={fieldId}
        type="url"
        inputMode="url"
        ref={fieldRef}
        value={address}
        onChange={(event) => setAddress(event.target.value)}
        aria-invalid={hasProblem || undefined}
        aria-describedby={hasProblem ? problemId : undefined}
        className="min-h-11 min-w-0 flex-1 rounded-field border border-control-border bg-paper px-3"
      />
      <button type="submit" className={buttonClassName({ variant: 'secondary', size: 'small' })}>
        {t('linkAdd')}
      </button>
      <button type="button" onClick={onClose} className={buttonClassName({ variant: 'text' })}>
        {t('linkCancel')}
      </button>
      <div className="w-full">
        <FieldProblem id={problemId} isShown={hasProblem}>
          {t('linkProblem')}
        </FieldProblem>
      </div>
    </form>
  );
}
