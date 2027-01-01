/**
 * LegalSectionCard: one part of a legal document, numbered or not (story S1-E14-01; board J08 of
 * the user stories, bundle 10).
 *
 * Board values (J08-Legal, NEWLOOK-12b; kit `.setcard.lgpart`): each part is a box with the heading
 * "1. Who runs the site", the short version first on the white inner box under the label "In short"
 * (kit `.lgshort`), then a small quiet "Full text" button with a chevron that opens the full text
 * under it. The button is a real <details> summary, so it needs no script and a screen reader says
 * whether it is open; it is 36 px tall (24 px minimum, CLAUDE.md rule 9).
 * Each numbered section has the address part #section-<number>, so a link can open one section,
 * for example Discover's "How ranking works" (/legal/terms#section-10 since Terms 1.0, S1-E5-03; DSA art. 27). The
 * text arrives after the page, so the section scrolls itself into view and opens its full text
 * when the address names it.
 * Drafting notes stay off the page (AUDIT-1, Robert, 28 Nov 2026: "internal notes in public text,
 * hide them now; the lawyer review is separate"): no "Proposed section" or "After the invited test"
 * label, no "draft for lawyer review" on the fold, and a drafting note (the drafts' "Proposed
 * additional sections" introduction) isn't shown. Every other part without a number is approved
 * text and shows where it stands, such as "What we believe" before section 1 (S1-E14-10).
 * A numbered section short enough to need no summary (Terms 1.0, section 13; Community guidelines
 * 1.0, section 5) shows its whole text at once, without a fold (LEGAL-PLAIN-1, 23 Dec 2026).
 * Who uses it: LegalDocumentView, once per section.
 */
import { useEffect, useId, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { LegalSection } from '../lib/parseLegalDocument';

import { LegalMarkdown } from './LegalMarkdown';
import { languageAttributes } from '@/lib/text-direction';

/** What the section needs. */
interface LegalSectionCardProps {
  section: LegalSection;
  /** The language of the legal text, which can differ from the interface (WCAG 2.2, 3.1.2). */
  textLanguage: string;
}

/**
 * The short version on the board's white inner box, under the label "In short" (kit `.lgshort`).
 *
 * @returns the box
 */
function LegalShortBox({ section, textLanguage }: LegalSectionCardProps) {
  const { t } = useTranslation('legal');
  return (
    <div className="flex flex-col gap-2 rounded-field bg-surface-inner px-5 py-4">
      <h3 className="m-0 eyebrow">{t('shortVersion')}</h3>
      <LegalMarkdown markdown={section.shortMarkdown} language={textLanguage} />
    </div>
  );
}

/**
 * The full text, folded under a small quiet "Full text" button with a chevron.
 *
 * @param props.isOpen - true when the address names the section, so it opens by itself
 * @returns the fold
 */
function LegalFullTextFold({
  section,
  textLanguage,
  isOpen,
}: LegalSectionCardProps & { isOpen: boolean }) {
  const { t } = useTranslation('legal');
  return (
    <details open={isOpen || undefined} className="group flex flex-col">
      <summary
        className={buttonClassName(
          { variant: 'secondary', size: 'small' },
          'w-fit cursor-pointer list-none [&::-webkit-details-marker]:hidden',
        )}
      >
        {t('fullText')}
        {/* The chevron turns when the text is open. */}
        <ChevronDownIcon
          size={18}
          className="transition-transform group-open:rotate-180 motion-reduce:transition-none"
        />
      </summary>
      <div className="pt-4">
        <LegalMarkdown markdown={section.fullMarkdown} language={textLanguage} />
      </div>
    </details>
  );
}

/**
 * Scrolls a section into view, and says it should open, when the address's #part names it
 * (S1-E5-03).
 *
 * @param anchor - the section's id, for example "section-5", or null for an unnumbered section
 * @returns the ref to put on the section and whether the address names it
 */
function useScrollWhenNamed(anchor: string | null) {
  const sectionRef = useRef<HTMLElement>(null);
  const { hash } = useLocation();
  const isNamed = anchor !== null && hash === `#${anchor}`;
  useEffect(() => {
    // The browser looks for the id before the text has loaded, so the section does it once it exists.
    if (isNamed) sectionRef.current?.scrollIntoView();
  }, [isNamed]);
  return { sectionRef, isNamed };
}

/**
 * The heading's words: "1. Who we are" as on the board, or the title alone without a number.
 *
 * @returns the heading text
 */
function numberedTitle(section: LegalSection): string {
  if (section.number === null) return section.title;
  return `${section.number}. ${section.title}`;
}

/**
 * Renders one section.
 *
 * @returns a <section> with its heading, short version and folded full text, or nothing for a
 *   drafting note
 */
export function LegalSectionCard({ section, textLanguage }: LegalSectionCardProps) {
  const titleId = useId();
  const anchor = section.number === null ? null : `section-${section.number}`;
  const { sectionRef, isNamed } = useScrollWhenNamed(anchor);
  // A drafting note stays off the page (AUDIT-1).
  if (section.isDraftingNote) return null;
  const hasShortVersion = section.shortMarkdown !== '';

  return (
    <section
      ref={sectionRef}
      id={anchor ?? undefined}
      aria-labelledby={titleId}
      className="flex min-w-0 scroll-mt-6 flex-col gap-3 rounded-card bg-surface px-6 py-6"
    >
      {/* Step 1: the heading, with its number when it has one ("1. Who we are"), as on the board. */}
      <h2
        id={titleId}
        {...languageAttributes(textLanguage)}
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {numberedTitle(section)}
      </h2>
      {/* Step 2: the short version first, then the full text folded under the quiet button; a
          section without a short version shows its text straight away. */}
      {hasShortVersion ? (
        <>
          <LegalShortBox section={section} textLanguage={textLanguage} />
          <LegalFullTextFold section={section} textLanguage={textLanguage} isOpen={isNamed} />
        </>
      ) : (
        <LegalMarkdown markdown={section.fullMarkdown} language={textLanguage} />
      )}
    </section>
  );
}
