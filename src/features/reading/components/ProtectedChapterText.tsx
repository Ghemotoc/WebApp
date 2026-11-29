/**
 * ProtectedChapterText: the chapter text with right-click, copy, cut and dragging turned off
 * (story S1-E4-06a; decided 16 Oct 2026, late evening, Q35: right-click and copy off on the web).
 *
 * What it does: on the chapter text only, the browser's context menu, copying, cutting and
 * dragging text out are prevented. Everything else on the page (the title, the bar, the notice)
 * copies as usual.
 * What it deliberately doesn't do: it doesn't set `user-select: none`. Readers can still select
 * text (to keep their place, or to use the browser's find), screen readers still read and move
 * through it, and zoom and text size are untouched (S1-E4-06 criterion; WCAG 2.2). This makes
 * copying harder; it can't stop screenshots, and the notice under the chapter says so (Q9: never
 * promise "can't be copied").
 * Classics (CLASSIC-COPY; Robert, 28 Nov 2026): a public-domain classic is free to copy, so with
 * `allowCopy` the text draws with nothing turned off. Writers' stories keep the protection.
 * Who uses it: ChapterReaderPage. What it calls: ChapterText.
 */
import { useEffect, useRef } from 'react';

import { ChapterText, type ChapterTextProps } from './ChapterText';

/** The browser events this turns off on the chapter text. */
const blockedEvents = ['contextmenu', 'copy', 'cut', 'dragstart'] as const;

/** What the wrapper needs: the same as ChapterText, plus whether copying stays on. */
export type ProtectedChapterTextProps = ChapterTextProps & {
  /** True for a public-domain classic: right-click, copy, cut and dragging work as anywhere. */
  allowCopy?: boolean;
};

/**
 * Stops the browser's own handling of the event (the menu, the copy, the cut or the drag),
 * except inside a paragraph's comment thread (S1-E6-06): those are readers' words and their own
 * comment box, which copy and paste as anywhere else.
 */
function preventDefault(event: Event) {
  const target = event.target instanceof Element ? event.target : null;
  if (target?.closest('[data-paragraph-thread]') != null) return;
  event.preventDefault();
}

/**
 * Renders the protected text, or the plain text for a classic.
 *
 * @param props - the chapter text's props and allowCopy
 * @returns the chapter text inside an element that stops the four events (or lets them through)
 */
export function ProtectedChapterText({ allowCopy = false, ...props }: ProtectedChapterTextProps) {
  const wrapperRef = useRef<HTMLDivElement>(null);

  // Native listeners rather than JSX handlers: they only cancel the browser's defaults and add
  // nothing to click or focus, so the wrapper stays a plain, non-interactive element. A classic
  // adds none (CLASSIC-COPY).
  useEffect(() => {
    const wrapper = wrapperRef.current;
    if (wrapper === null || allowCopy) return;
    for (const eventName of blockedEvents) wrapper.addEventListener(eventName, preventDefault);
    return () => {
      for (const eventName of blockedEvents) wrapper.removeEventListener(eventName, preventDefault);
    };
  }, [allowCopy]);

  return (
    // data-protected-text marks the chapter text for the passage tools and the tests, so it stays
    // on a classic too; data-copy-allowed says the four events are left on.
    <div ref={wrapperRef} data-protected-text="" data-copy-allowed={allowCopy ? '' : undefined}>
      <ChapterText {...props} />
    </div>
  );
}
