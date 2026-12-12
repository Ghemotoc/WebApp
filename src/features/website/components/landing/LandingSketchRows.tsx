/**
 * LandingSketchRows: the two small rows under the try-it editor's bar (Robert, 12 Dec 2026).
 * - Link: a field for the address with Add link and Cancel. An address the platform doesn't allow
 *   (only http, https and mailto) gets a plain message beside the field.
 * - Picture: pictures need an account, because every picture goes through the picture check
 *   before anyone sees it (CLAUDE.md rule 19), so the row says so and links to Join free.
 * Who uses it: LandingWriteSketch. What it calls: nothing but the router's Link.
 */
import { useEffect, useId, useRef, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { FieldProblem } from '@/components/ui/FieldProblem';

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
  const { t } = useTranslation();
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
        {t('website.landing.sketch.linkLabel')}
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
        {t('website.landing.sketch.linkAdd')}
      </button>
      <button type="button" onClick={onClose} className={buttonClassName({ variant: 'text' })}>
        {t('website.landing.sketch.linkCancel')}
      </button>
      <div className="w-full">
        <FieldProblem id={problemId} isShown={hasProblem}>
          {t('website.landing.sketch.linkProblem')}
        </FieldProblem>
      </div>
    </form>
  );
}

/**
 * The picture row.
 *
 * @param props.onJoin - keeps the sketch before the visitor leaves for the sign-up
 * @returns the row
 */
export function SketchPictureRow({ onJoin }: { onJoin: () => void }) {
  const { t } = useTranslation();
  return (
    <div className={rowClassName} role="status">
      <p className="m-0 flex-1 text-ink">{t('website.landing.sketch.pictureNote')}</p>
      <Link to="/sign-up" onClick={onJoin} className="font-semibold text-link">
        {t('website.landing.sketch.pictureJoin')}
      </Link>
    </div>
  );
}
