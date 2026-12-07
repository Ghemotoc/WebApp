/**
 * QuoteShareBar: "Share quote" for the passage a reader selects (story S1-E4-07, first and third
 * criteria; board 3.6, "Menu for selected text").
 *
 * When the reader selects text in the chapter, a small bar appears at the bottom of the screen:
 * "Share quote" with "n of 280 characters", or, past 280, how many to drop. A fixed bar rather
 * than a menu beside the selection, so it never covers the text and works at every width and with
 * the keyboard. Pressing the button doesn't clear the selection (its mouse-down is held back).
 * It never appears when the writer switched quote cards off, for a visitor, or on a chapter the
 * reader can't read (quote_card_state() says not allowed).
 * Since S1-E4-11 it also has "Copy link to this passage" (PassageLinkButton), at any length up to
 * five blocks. Both share the writer's passage switch, which is off for 16+ and 18+ stories.
 * IDEAS-3f adds "Discuss in the forums" (DiscussPassageButton, IDEA-20261102-10) for a public story,
 * asked with usePassageDiscussion.
 * NEWLOOK-5b (board B12): with a mouse, when the comments' bar floats over the selection, the
 * buttons sit in that bar instead ("Quote card" with its icon, beside "Add a note"; through
 * lib/selectionBarSlot), and the bar at the foot is left out. It stays at the foot where there is
 * no floating bar: comments off or paused, or a touch screen.
 * Who uses it: QuoteShareWatcher, which fetches this file on the first selection. What it calls: useQuoteCardState,
 * useQuoteSelection and, on the first press, LoadedQuoteDialog (fetched then, for the reader's
 * 40 KB script budget).
 */
import { lazy, Suspense, useEffect, useState, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { useSelectionBarSlot } from '@/lib/selectionBarSlot';

import { usePassageDiscussion } from '../hooks/usePassageDiscussion';
import { useQuoteCardState } from '../hooks/useQuoteCardState';
import { useQuoteSelection } from '../hooks/useQuoteSelection';
import type { QuoteSelection } from '../lib/quoteSelection';
import type { SharedChapter } from '../lib/sharedChapter';
import { registerSharingTranslations } from '../registerSharingTranslations';

import { DiscussPassageButton } from './DiscussPassageButton';
import { PassageLinkButton } from './PassageLinkButton';

/** The card and the limit pop-up with their texts, fetched on the first press. */
const LoadedQuoteDialog = lazy(async () => {
  const module = await import('./LoadedQuoteDialog');
  return { default: module.LoadedQuoteDialog };
});

/** The passage being made into a card, and whether the limit was already reached then. */
interface OpenQuote {
  passage: string;
  isAlreadyMade: boolean;
}

/**
 * The quote part of the bar: the count and "Share quote", or how far over 280 the passage is.
 *
 * @param props.selection - what is selected
 * @param props.onQuote - opens the card
 * @returns the count and button, or the too-long line
 */
function QuotePart({ selection, onQuote }: { selection: QuoteSelection; onQuote: () => void }) {
  const { t } = useTranslation('sharing');
  if (!selection.fits) {
    return (
      <p className="m-0 py-3 type-body text-ink-muted">
        {t('button.quoteTooLong', { count: selection.length })}
      </p>
    );
  }
  return (
    <>
      <span className="type-body text-ink-muted">
        {t('button.quoteCount', { count: selection.length })}
      </span>
      <Button onMouseDown={(event) => event.preventDefault()} onClick={onQuote}>
        {t('button.quoteButton')}
      </Button>
    </>
  );
}

/** The look of a button in the floating bar (src/styles/index.css, board B12). */
const inBarButton = 'tmc-select-pill__button';

/**
 * The buttons inside the floating bar (board B12): "Quote card" with its icon while the passage
 * fits a card, then the passage link and Discuss, as in the bar at the foot.
 *
 * @returns the buttons
 */
function BarButtons(props: {
  chapter: SharedChapter;
  selection: QuoteSelection;
  mayDiscuss: boolean;
  onQuote: () => void;
}) {
  const { t } = useTranslation('sharing');
  const { chapter, selection } = props;
  return (
    <>
      {selection.fits ? (
        <button
          type="button"
          className={inBarButton}
          onMouseDown={(event) => event.preventDefault()}
          onClick={props.onQuote}
        >
          <ActionIcon name="quote" size={16} />
          {t('button.quoteButton')}
        </button>
      ) : (
        <p>{t('button.quoteTooLong', { count: selection.length })}</p>
      )}
      <PassageLinkButton
        address={chapter.address}
        blocks={selection.blocks}
        className={inBarButton}
      />
      {props.mayDiscuss && (
        <DiscussPassageButton chapter={chapter} selection={selection} className={inBarButton} />
      )}
    </>
  );
}

/**
 * True once `isWanted` has held for a short while: the bar at the foot waits that long for the
 * floating bar, which comes 150 ms after the mouse lets go, so it never flashes up first.
 *
 * @param isWanted - whether the foot bar would show now
 * @returns whether to show it
 */
function useAfterAWhile(isWanted: boolean): boolean {
  const [hasWaited, setHasWaited] = useState(false);
  useEffect(() => {
    if (!isWanted) return undefined;
    const timer = window.setTimeout(() => setHasWaited(true), 300);
    // Starting again (a new selection, or the floating bar went) waits again.
    return () => {
      window.clearTimeout(timer);
      setHasWaited(false);
    };
  }, [isWanted]);
  return isWanted && hasWaited;
}

/**
 * The bar at the foot, used where no floating bar is drawn.
 *
 * @returns the bar
 */
function FootBar({ children }: { children: ReactNode }) {
  return (
    <div className="tmc-quote-share-bar fixed inset-x-0 bottom-4 z-30 flex justify-center px-4">
      <div className="flex max-w-full flex-wrap items-center gap-3 rounded-card border border-border bg-surface px-4 py-2 shadow-popover">
        {children}
      </div>
    </div>
  );
}

/**
 * Renders the bar while a passage is selected, and the dialog once pressed.
 *
 * @returns the bar, the dialog, or nothing
 */
export function QuoteShareBar({ chapter }: { chapter: SharedChapter }) {
  const { i18n } = useTranslation('sharing');
  registerSharingTranslations(i18n);
  const state = useQuoteCardState(chapter.address);
  const selection = useQuoteSelection(state.allowed);
  const mayDiscuss = usePassageDiscussion(chapter.address);
  // The dialog keeps the passage and the limit as they were when the reader pressed the button.
  const [openQuote, setOpenQuote] = useState<OpenQuote | null>(null);
  const [isOpen, setIsOpen] = useState(false);
  const slot = useSelectionBarSlot();
  const isShown = selection !== null && !isOpen;
  const isFootShown = useAfterAWhile(isShown && slot === null);
  /** Opens the card with the passage as it is now. */
  function onQuote() {
    if (selection === null) return;
    setOpenQuote({ passage: selection.passage, isAlreadyMade: state.alreadyMade });
    setIsOpen(true);
  }
  return (
    <>
      {isShown &&
        slot !== null &&
        createPortal(
          <BarButtons
            chapter={chapter}
            selection={selection}
            mayDiscuss={mayDiscuss}
            onQuote={onQuote}
          />,
          slot,
        )}
      {isFootShown && selection !== null && (
        <FootBar>
          <QuotePart selection={selection} onQuote={onQuote} />
          <PassageLinkButton address={chapter.address} blocks={selection.blocks} />
          {mayDiscuss && <DiscussPassageButton chapter={chapter} selection={selection} />}
        </FootBar>
      )}
      {openQuote !== null && (
        <Suspense fallback={null}>
          <LoadedQuoteDialog
            isOpen={isOpen}
            onClose={() => setIsOpen(false)}
            chapter={chapter}
            passage={openQuote.passage}
            isAlreadyMade={openQuote.isAlreadyMade}
          />
        </Suspense>
      )}
    </>
  );
}
