/**
 * BookshelfPopover: the "Add to a bookshelf" panel that opens under the story page's library
 * button, as drawn on board C03 (NEWLOOK-6, kit `.pop`): a 440 px box with the popover shadow,
 * the title in the subheading type with a Close × at its right, a meta line under it, then
 * whatever the panel holds.
 *
 * It is a non-modal dialog under its button, not a sheet over the page (the board draws the story
 * page around it): the focus moves to the panel as it opens; Escape, Close × or a press outside
 * it closes it and gives the focus back to the button that opened it.
 * Who uses it: AddToReadingList. What it calls: CrossIcon; the panel's place is `.tmc-shelf-pop`
 * in src/styles/index.css.
 */
import { useCallback, useEffect, useRef, type ReactNode, type RefObject } from 'react';

import { CrossIcon } from '@/components/icons/CrossIcon';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/** What the panel needs. */
export interface BookshelfPopoverProps {
  /** The panel's id, named by the opening button's aria-controls. */
  id: string;
  /** The title, already translated ("Add to a bookshelf"). */
  title: string;
  /** The meta line under the title, or nothing. */
  subline?: string | null;
  /** The button that opened the panel, which takes the focus back when it closes. */
  openerRef: RefObject<HTMLElement | null>;
  onClose: () => void;
  children: ReactNode;
}

/**
 * Closes the panel on Escape anywhere, and on a press outside both the panel and its button.
 *
 * @param panelRef - the panel
 * @param openerRef - the button that opened it (a press there toggles it instead)
 * @param close - closes the panel and gives the focus back
 */
function useCloseFromOutside(
  panelRef: RefObject<HTMLElement | null>,
  openerRef: RefObject<HTMLElement | null>,
  close: () => void,
) {
  useEffect(() => {
    // Step 1: Escape closes it wherever the focus is, as a menu does.
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') close();
    };
    // Step 2: a press outside the panel and its button closes it too.
    const onPointer = (event: PointerEvent) => {
      const target = event.target as Node | null;
      if (target === null) return;
      if (panelRef.current?.contains(target) || openerRef.current?.contains(target)) return;
      close();
    };
    document.addEventListener('keydown', onKey);
    document.addEventListener('pointerdown', onPointer);
    return () => {
      document.removeEventListener('keydown', onKey);
      document.removeEventListener('pointerdown', onPointer);
    };
  }, [panelRef, openerRef, close]);
}

/**
 * Renders the open panel.
 *
 * @returns the dialog
 */
export function BookshelfPopover(props: BookshelfPopoverProps) {
  const { t } = useLibraryTranslation();
  const panelRef = useRef<HTMLDivElement>(null);
  const { openerRef, onClose } = props;

  /** Closes the panel and gives the focus back to the button that opened it. */
  const close = useCallback(() => {
    onClose();
    openerRef.current?.focus();
  }, [onClose, openerRef]);
  useCloseFromOutside(panelRef, openerRef, close);

  // The focus moves into the panel as it opens, so a screen reader reads its title first.
  useEffect(() => {
    panelRef.current?.focus();
  }, []);

  return (
    <div
      ref={panelRef}
      id={props.id}
      role="dialog"
      aria-labelledby={`${props.id}-title`}
      tabIndex={-1}
      className="tmc-shelf-pop flex flex-col rounded-card border border-hairline bg-paper px-5 pt-5 pb-4 shadow-popover outline-none"
    >
      <div className="flex items-start gap-3">
        <div className="flex min-w-0 flex-1 flex-col gap-1">
          <h2 id={`${props.id}-title`} className="m-0 type-subheading text-ink-heading">
            {props.title}
          </h2>
          {props.subline && <p className="m-0 type-meta text-ink-muted">{props.subline}</p>}
        </div>
        <button
          type="button"
          aria-label={t('lists.add.close')}
          onClick={close}
          className="inline-flex size-9 shrink-0 items-center justify-center rounded-field border border-control-border text-ink-heading hover:bg-tint"
        >
          <CrossIcon size={16} />
        </button>
      </div>
      {props.children}
    </div>
  );
}
