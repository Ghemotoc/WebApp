/**
 * DeleteCharacterSection: "Delete this character" at the foot of a sheet (story S1-E17-13:
 * "when I choose Delete, then a second, confirming click is needed"; Story Atlas principle:
 * "Nothing is deleted without a second, confirming click").
 *
 * The first click asks "Delete Ana?" with Yes and Keep; the focus moves to the question so a
 * screen reader hears it. Yes deletes the character and its picture, then the caller closes the
 * sheet. A series character goes from every book of the series, and the question says so
 * (PREMIUM-2b). At the sheet's foot the button stands alone, red on the quiet fill, with no heading or
 * card (user stories bundle 6, story 6.4, board E23); the section keeps its name for screen
 * readers. Who uses it: CharacterSheet.
 */
import { useEffect, useRef, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the section needs. */
export interface DeleteCharacterSectionProps {
  name: string;
  /** True for a series character: the question then says it goes from every book (PREMIUM-2b). */
  isSeriesItem?: boolean;
  /** Deletes the character; throws when it can't. */
  onDelete: () => Promise<void>;
}

/**
 * Renders the section.
 *
 * @returns Delete, or the question with Yes and Keep
 */
export function DeleteCharacterSection({
  name,
  isSeriesItem = false,
  onDelete,
}: DeleteCharacterSectionProps) {
  const { t } = useAtlasTranslation();
  const [isAsking, setIsAsking] = useState(false);
  const [failed, setFailed] = useState(false);
  const question = useRef<HTMLParagraphElement>(null);

  // The question takes the focus when it appears, so it is read out.
  useEffect(() => {
    if (isAsking) question.current?.focus();
  }, [isAsking]);

  /** The second click: deletes, or says plainly that it couldn't. */
  async function confirm() {
    setFailed(false);
    await onDelete().catch(() => setFailed(true));
  }

  return (
    <section
      aria-label={t('characters.delete.heading')}
      className="flex min-w-0 flex-col gap-3 border-t border-hairline pt-5"
    >
      {/* A setting row as board E23 draws it: the words at the left, the small button at the right. */}
      {!isAsking && (
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex min-w-0 flex-col gap-1">
            <p className="m-0 type-label font-semibold text-ink-heading">
              {t('characters.delete.button')}
            </p>
            <p className="m-0 type-meta">{t('characters.delete.note')}</p>
          </div>
          <Button variant="destructive" size="small" onClick={() => setIsAsking(true)}>
            <ActionIcon name="bin" />
            {t('characters.delete.button')}
          </Button>
        </div>
      )}
      {isAsking && (
        <>
          <p ref={question} tabIndex={-1} className="m-0 text-ink-muted">
            {isSeriesItem
              ? t('series.items.deleteConfirm', { name })
              : t('characters.delete.confirm', { name })}
          </p>
          <div className="flex flex-wrap gap-3">
            <Button variant="destructive" onClick={() => void confirm()}>
              {t('characters.delete.yes')}
            </Button>
            <Button variant="secondary" onClick={() => setIsAsking(false)}>
              {t('characters.delete.keep', { name })}
            </Button>
          </div>
        </>
      )}
      <div aria-live="polite">
        {failed && <Notice tone="error">{t('characters.delete.failed')}</Notice>}
      </div>
    </section>
  );
}
