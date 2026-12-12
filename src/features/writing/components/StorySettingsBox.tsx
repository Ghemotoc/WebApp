/**
 * StorySettingsBox: one box of Story settings (bundle NEWLOOK-7a, board D07): the Isabelline box
 * with its heading, an optional line under it, a hairline, then its parts, each part split from
 * the next by a hairline as the board draws its rows.
 *
 * The parts are the form's sections (FormSection); inside a box they draw no heading of their
 * own (their legend stays for screen readers, InWizardFormSections), because the box's heading
 * says it. The box's id is what the side menu links to (StorySettingsSide).
 * Who uses it: StorySettingsPage. What it calls: InWizardFormSections.
 */
import type { ReactNode } from 'react';

import { InWizardFormSections } from './FormSection';

/** What a box needs. */
export interface StorySettingsBoxProps {
  /** The section's id, the side menu's link target ("settings-cover"). */
  id: string;
  heading: string;
  /** The line under the heading; left out when the board draws none. */
  hint?: string;
  children: ReactNode;
}

/**
 * Renders the box.
 *
 * @returns a section labelled by its heading
 */
export function StorySettingsBox({ id, heading, hint, children }: StorySettingsBoxProps) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-heading`}
      className="flex min-w-0 scroll-mt-24 flex-col gap-4 rounded-card border border-border bg-surface p-6 md:p-8"
    >
      <div className="flex flex-col gap-1 border-b border-hairline pb-4">
        <h2 id={`${id}-heading`} className="m-0 type-heading text-ink-heading">
          {heading}
        </h2>
        {hint !== undefined && <p className="m-0 type-meta text-ink-muted">{hint}</p>}
      </div>
      {/* Each part after the first starts with a hairline, as the board's rows do. */}
      {/* A hairline between the parts: between the box's own children, and between the parts
          of a section that is one fieldset (its hidden legend doesn't count). */}
      <div className="flex min-w-0 flex-col gap-4 [&>*+*]:border-t [&>*+*]:border-hairline [&>*+*]:pt-4 [&>fieldset>:not(legend)~:not(legend)]:border-t [&>fieldset>:not(legend)~:not(legend)]:border-hairline [&>fieldset>:not(legend)~:not(legend)]:pt-4">
        <InWizardFormSections>{children}</InWizardFormSections>
      </div>
    </section>
  );
}
