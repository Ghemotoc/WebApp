/**
 * inlineListClasses: the classes of a list written as one line of text, its items one after the
 * other with a middot between them ("Chapter 1: Furtuna point of view · Chapter 3: Plecarea
 * present"), as board E23 writes "Appears in" and "Mentioned in" (NEWLOOK-8a).
 *
 * The middot is drawn by CSS, so it isn't part of an item's text for screen readers or tests.
 * Who uses it: CharacterAppearancesSection and CharacterMentionsList. What it calls: nothing.
 */

/** The list: no bullets, items flowing on one line and wrapping. */
export const inlineListClassName = 'm-0 flex list-none flex-wrap gap-x-2 gap-y-1 p-0 type-body';

/** One item: a middot before every item but the first. */
export const inlineItemClassName =
  "inline-flex flex-wrap items-baseline gap-x-1 not-first:before:pr-1 not-first:before:text-ink-muted not-first:before:content-['·']";
