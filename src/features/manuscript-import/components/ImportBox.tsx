/**
 * ImportBox: a plain box of the import page, in the main column or at its side (story S1-E3-31,
 * boards D24 to D27: the kit's .lbox).
 *
 * Who uses it: ChooseFileStep and ImportSide.
 */
import type { ReactNode } from 'react';

/**
 * Renders the box.
 *
 * @param props.title - its heading, if any
 * @param props.children - what it holds
 * @returns a section with the heading over its words
 */
export function ImportBox({ title, children }: { title?: string; children: ReactNode }) {
  return (
    <section className="flex min-w-0 flex-col gap-3 rounded-card border border-hairline bg-page p-6">
      {title !== undefined && <h2 className="m-0 type-subheading text-ink-heading">{title}</h2>}
      {children}
    </section>
  );
}
