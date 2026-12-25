/**
 * Breadcrumb: the small trail above a page's title, such as "Settings / Reports and decisions"
 * (user stories bundle 10, boards J04, J15 and J20 to J24: the account pages open with it instead
 * of an eyebrow and a back link).
 *
 * Every step but the last is a link, underlined and at least 24 px tall (CLAUDE.md rule 9). The
 * last step is the page itself: plain text marked aria-current="page". The chevrons are drawn for
 * the eye only (aria-hidden), so a screen reader reads a list of steps.
 * Who shows it: the account pages (reports, support requests, moderator mail) and, since S1-E3-23
 * (Sasha, DESIGN, 25 Dec 2026: always the small chevron), the writing, forum and space pages
 * through WritingBreadcrumb, ForumBreadcrumb and SpaceBreadcrumb. What it calls: React Router's
 * Link and languageAttributes for a title in another language.
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { languageAttributes } from '@/lib/text-direction';

/** One step of the trail: a linked step has an address, the current page has none. */
export interface BreadcrumbStep {
  /** The words, already translated. */
  label: string;
  /** Where the step leads; left out on the last step, the page itself. */
  to?: string;
  /** The step's language, when it is a title in another language than the interface (WCAG 3.1.2). */
  lang?: string;
}

/** What the trail needs. */
export interface BreadcrumbProps {
  /** The navigation's accessible name, already translated ("Where you are"). */
  label: string;
  /** The steps, from the top level down to the page itself. */
  steps: readonly BreadcrumbStep[];
  /**
   * True on a coloured card band (board A15 .pband2 .crumbs): every word, link and chevron takes
   * the card's own text colour (Revolver on sky by day, white at night) instead of muted text.
   */
  isOnCard?: boolean;
}

/**
 * A linked step: muted and underlined, as the new look's `.crumbs` draws it (NEWLOOK-4d), at
 * least 24 px tall, with a larger tap area (hit-target).
 */
const stepLinkClassName =
  'hit-target inline-flex min-h-6 min-w-0 items-center underline underline-offset-3 wrap-anywhere';

/**
 * Renders one step, with the chevron before it when it is not the first.
 *
 * @returns the list item
 */
function BreadcrumbItem({
  step,
  isFirst,
  isOnCard,
}: {
  step: BreadcrumbStep;
  isFirst: boolean;
  isOnCard: boolean;
}) {
  const currentColour = isOnCard ? 'text-on-card' : 'text-ink-heading';
  const linkColour = isOnCard ? 'text-on-card' : 'text-ink-muted';
  return (
    <li className="flex min-w-0 items-center gap-2">
      {/* Step 1: the separator, a small chevron, for the eye only. */}
      {!isFirst && <ChevronRightIcon size={14} />}
      {/* Step 2: a link for a step above this page, plain marked text for the page itself. */}
      {step.to === undefined ? (
        <span
          aria-current="page"
          {...languageAttributes(step.lang)}
          className={`min-w-0 font-semibold wrap-anywhere ${currentColour}`}
        >
          {step.label}
        </span>
      ) : (
        <Link
          to={step.to}
          {...languageAttributes(step.lang)}
          className={`${stepLinkClassName} ${linkColour}`}
        >
          {step.label}
        </Link>
      )}
    </li>
  );
}

/**
 * Renders the trail.
 *
 * @param props.label - the navigation's accessible name
 * @param props.steps - the steps, top level first
 * @param props.isOnCard - true on a coloured card band
 * @returns the breadcrumb navigation
 */
export function Breadcrumb({ label, steps, isOnCard = false }: BreadcrumbProps) {
  // The links and chevrons take the list's colour: muted on the page, the card's own on a band.
  const listColour = isOnCard ? 'text-on-card' : 'text-ink-muted';
  return (
    <nav aria-label={label}>
      <ol className={`m-0 flex list-none flex-wrap items-center gap-2 p-0 type-meta ${listColour}`}>
        {steps.map((step, index) => (
          <BreadcrumbItem
            key={`${index}-${step.label}`}
            step={step}
            isFirst={index === 0}
            isOnCard={isOnCard}
          />
        ))}
      </ol>
    </nav>
  );
}
