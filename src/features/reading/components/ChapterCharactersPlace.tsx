/**
 * ChapterCharactersPlace: a play's Characters list, opened from the people button in the chapter
 * bar (bundle LAYOUTS-3; board B16-ReaderPlay), so a reader deep in the play can check who is who
 * without scrolling back to the start.
 *
 * It opens where Contents and Reading settings open: from 1024 px at the top of the reader's side
 * column, as its own box; below that in the reader's bottom sheet. It closes with ×, Escape or
 * the button again, and closing gives focus back to the button (WCAG 2.4.3). Opening moves focus
 * to its heading, so the next Tab is inside it.
 * Who uses it: ChapterReading (lazy, fetched on the first press). What it calls: ReaderSheet and
 * PlayCastList.
 */
import { useCallback, useEffect } from 'react';
import { useTranslation } from 'react-i18next';

import { cn } from '@/lib/utils';
import type { CastMember } from '@/schemas/playCast';

import {
  chapterBarMenuId,
  chapterCharactersButtonId,
  chapterCharactersPanelId,
} from './ChapterCharactersControl';
import { PlayCastList } from './PlayCastList';
import { CloseIcon } from './ReaderIcons';
import { ReaderSheet } from './ReaderSheet';

/** What the place needs. */
export interface ChapterCharactersPlaceProps {
  /** True in the panel column (from 1024 px); false in the bottom sheet. */
  isInSideColumn: boolean;
  /** The story's characters. */
  cast: CastMember[];
  /** The story's language. */
  language: string;
  /** Closes the panel; focus goes back to the button here. */
  onClose: () => void;
}

/**
 * Closes the panel and gives focus back to what opened it: the button in the bar or, on a phone,
 * where that button is hidden, the three dots (S1-E4-16).
 *
 * @param onClose - what closes the panel
 * @returns the function to call
 */
function useCloseAndReturn(onClose: () => void) {
  return useCallback(() => {
    onClose();
    document.getElementById(chapterCharactersButtonId)?.focus();
    // A hidden button doesn't take the focus, so the three dots get it.
    if (document.activeElement?.id === chapterCharactersButtonId) return;
    document.getElementById(chapterBarMenuId)?.querySelector('button')?.focus();
  }, [onClose]);
}

/**
 * Escape closes the panel in the panel column (the sheet does it itself, as a dialog).
 *
 * @param isActive - true in the panel column
 * @param close - closes and gives focus back
 */
function useEscapeCloses(isActive: boolean, close: () => void) {
  useEffect(() => {
    if (!isActive) return;
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key === 'Escape') close();
    }
    document.addEventListener('keydown', closeOnEscape);
    return () => document.removeEventListener('keydown', closeOnEscape);
  }, [isActive, close]);
}

/**
 * The panel itself: the heading with ×, then the list.
 *
 * @returns the section
 */
function CharactersPanel(props: ChapterCharactersPlaceProps & { close: () => void }) {
  const { t } = useTranslation('reading');
  const titleId = `${chapterCharactersPanelId}-title`;
  // Opening moves focus to the heading, so the next Tab is inside the panel.
  useEffect(() => {
    document.getElementById(titleId)?.focus();
  }, [titleId]);
  return (
    <section
      id={chapterCharactersPanelId}
      aria-labelledby={titleId}
      // In the panel column it is its own box; in the sheet the sheet is the box, with its padding.
      className={cn('flex flex-col gap-4', props.isInSideColumn && 'box-surface rounded-card p-6')}
    >
      <div className="flex items-center justify-between gap-2">
        <h2
          id={titleId}
          tabIndex={-1}
          className="m-0 type-subheading text-ink-heading outline-none"
        >
          {t('play.characters')}
        </h2>
        <button
          type="button"
          aria-label={t('play.close')}
          onClick={props.close}
          className="-mr-3 inline-flex size-11 items-center justify-center rounded-full text-ink-muted hover:bg-tint"
        >
          <CloseIcon />
        </button>
      </div>
      <div className="max-h-[60dvh] overflow-y-auto">
        <PlayCastList cast={props.cast} language={props.language} />
      </div>
    </section>
  );
}

/**
 * Renders the open list in its place.
 *
 * @param props - where it sits, the cast and how it closes
 * @returns the panel, in the panel column or the sheet
 */
export function ChapterCharactersPlace(props: ChapterCharactersPlaceProps) {
  const { t } = useTranslation('reading');
  const close = useCloseAndReturn(props.onClose);
  useEscapeCloses(props.isInSideColumn, close);
  const panel = <CharactersPanel {...props} close={close} />;
  if (props.isInSideColumn) return panel;
  return (
    <ReaderSheet label={t('play.characters')} onClose={close}>
      {panel}
    </ReaderSheet>
  );
}
