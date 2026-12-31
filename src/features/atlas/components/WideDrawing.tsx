/**
 * WideDrawing: the tinted box round a drawing that can be wider than the page, the family
 * tree (story S1-E17-16; the buttons S1-E17-38). The relationship map had it too until S1-E17-39,
 * whose map always fits its box.
 *
 * The drawing scrolls sideways inside the box, so the page itself never does. No scrollbar shows on
 * the site (Robert, 23 Nov 2026), so a wide drawing looked cut off and a mouse could not move it
 * (Robert, 30 Dec 2026, on Hamlet's map). While the drawing is wider than its box, Previous and
 * Next stand above it: the same two buttons as a row of covers. They show on phones too, because a
 * drawing has no half cover at its edge that says there is more. The box can also be focused and
 * scrolled with the arrow keys.
 * Who uses it: FamilyTreeDrawing. What it calls: useShelfScroll and ShelfArrow.
 */
import type { ReactNode, RefObject } from 'react';
import { useTranslation } from 'react-i18next';

import { ChevronLeftIcon } from '@/components/icons/ChevronLeftIcon';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { ShelfArrow } from '@/components/ui/ShelfArrows';
import { useShelfScroll } from '@/components/ui/useShelfScroll';

/** What the box needs. */
export interface WideDrawingProps {
  /** The scrolling box, held by the caller, which may scroll it to a place of its own. */
  regionRef: RefObject<HTMLDivElement | null>;
  /** The box's name for screen readers. */
  label: string;
  /** What the drawing is called in the buttons' names: "Next in Relationship map". */
  name: string;
  /** The drawing's width in pixels; a new width measures the box again. */
  drawingWidth: number;
  /** Room inside the box, where the drawing has none of its own. */
  className?: string;
  testId: string;
  children: ReactNode;
}

/**
 * Renders the two buttons, when they are needed, and the scrolling box.
 *
 * @returns the box with the drawing in it
 */
export function WideDrawing({
  regionRef,
  label,
  name,
  drawingWidth,
  className = '',
  testId,
  children,
}: WideDrawingProps) {
  const { t } = useTranslation();
  const { state, scrollByPage } = useShelfScroll(regionRef, drawingWidth);
  return (
    <div className="flex min-w-0 flex-col gap-2">
      {state.overflows && (
        <div className="flex justify-end gap-2">
          <ShelfArrow
            label={t('shelf.previousIn', { title: name })}
            isDisabled={state.atStart}
            onPress={() => scrollByPage('back')}
          >
            <ChevronLeftIcon size={18} />
          </ShelfArrow>
          <ShelfArrow
            label={t('shelf.nextIn', { title: name })}
            isDisabled={state.atEnd}
            onPress={() => scrollByPage('forward')}
          >
            <ChevronRightIcon size={18} />
          </ShelfArrow>
        </div>
      )}
      <div
        ref={regionRef}
        role="region"
        aria-label={label}
        tabIndex={0}
        className={`max-w-full overflow-x-auto rounded-card bg-surface-solid ${className}`}
        data-testid={testId}
      >
        {children}
      </div>
    </div>
  );
}
