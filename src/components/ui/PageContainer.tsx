/**
 * PageContainer: the centred column every page and the footer sit in (story S1-E1-03).
 *
 * The column is narrower than the floating navigation bar above it, so the bar reads as floating
 * over the page instead of sharing its edges (GLASS-4; Robert, 12 Nov 2026). Since CALM-9
 * (Robert's canvas comments of 23 Nov 2026) the bar (TopBar) is up to 1376 px wide with side
 * space of clamp(16px, 2.2vw, 32px). Since NEWLOOK-4b the column is up to 1312 px wide, so at
 * 1440 px its content starts and ends 64 px from the window, under the new look's bar (64 px side
 * space) and exactly where every new-look board puts it (kit/ag.css `.pg`: padding 64 px, no
 * narrower column; it was 1280 px, 16 px further in on each side). Its side space is on the
 * design books' spacing steps (user stories Section 1: 64 px gutter at 1440 px): 24 px on phones,
 * 32 px from 768 px and 64 px from 1024 px. Nothing touches the screen edge (CLAUDE.md rule 21).
 * The same three steps are `--page-column-side` in src/styles/index.css, which the reader's
 * chapter bar and phone paper use to reach past this space; change both together.
 * A page with one column and nothing on the right (the waiting list's holding page, board H08)
 * passes `narrow`: the column is then at most 760 px wide and centred, so on a desktop the text
 * doesn't run along the left edge with an empty band beside it (flat themes bundle, part 2;
 * design books review, 23 Nov 2026).
 * Who uses it: AppLayout, Footer and the pages.
 */
import type { HTMLAttributes } from 'react';

import { cn } from '@/lib/utils';

/** What the column takes: any div attribute, plus whether it is the narrow single column. */
interface PageContainerProps extends HTMLAttributes<HTMLDivElement> {
  /** True for a single-column page: at most 760 px wide, centred. */
  narrow?: boolean;
}

/**
 * Renders the column around its children.
 *
 * @param props.narrow - true for a single-column page (760 px, centred)
 * @returns the container
 */
export function PageContainer({ className, narrow = false, ...divProps }: PageContainerProps) {
  // The widest the column grows: 1312 px for a normal page (the boards' 1440 px less 64 px each
  // side), 760 px for a single column.
  const widthClass = narrow ? 'max-w-[760px]' : 'max-w-[1312px]';
  return (
    <div
      // Lets the layout test find the column and measure it against the bar (GLASS-4).
      data-page-column
      className={cn('mx-auto box-content px-6 md:px-8 lg:px-16', widthClass, className)}
      {...divProps}
    />
  );
}
