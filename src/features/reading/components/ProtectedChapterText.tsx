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
 * Who uses it: ChapterReaderPage. What it calls: ChapterText and useCopyProtection.
 */
import { useRef } from 'react';

import { useCopyProtection } from '../hooks/useCopyProtection';

import { ChapterText, type ChapterTextProps } from './ChapterText';

/** What the wrapper needs: the same as ChapterText, plus whether copying stays on. */
export type ProtectedChapterTextProps = ChapterTextProps & {
  /** True for a public-domain classic: right-click, copy, cut and dragging work as anywhere. */
  allowCopy?: boolean;
};

/**
 * Renders the protected text, or the plain text for a classic.
 *
 * @param props - the chapter text's props and allowCopy
 * @returns the chapter text inside an element that stops the four events (or lets them through)
 */
export function ProtectedChapterText({ allowCopy = false, ...props }: ProtectedChapterTextProps) {
  const wrapperRef = useRef<HTMLDivElement>(null);

  // Right-click, copy, cut and dragging off, except on a classic (useCopyProtection).
  useCopyProtection(wrapperRef, allowCopy);

  return (
    // data-protected-text marks the chapter text for the passage tools and the tests, so it stays
    // on a classic too; data-copy-allowed says the four events are left on.
    <div ref={wrapperRef} data-protected-text="" data-copy-allowed={allowCopy ? '' : undefined}>
      <ChapterText {...props} />
    </div>
  );
}
