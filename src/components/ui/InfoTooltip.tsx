/**
 * InfoTooltip: the one tooltip pattern for short explanations, such as why sign-up asks for the
 * year of birth (story S1-E2-02; Definition of Done, design rules, tooltip pattern; WCAG 2.2, 1.4.13).
 *
 * How it behaves:
 * - a 32 px "i" button (above the 24 px minimum target) opens it on hover, on keyboard focus and
 *   on tap; it stays open while the pointer is over the button or the tooltip;
 * - Escape closes it without moving focus;
 * - its text is always in the page and the field points at it with aria-describedby (pass
 *   tooltipId to the field), so screen readers read it with the field even when it is closed;
 * - it never holds the only copy of something a person needs to finish the task.
 * Board values (design/boards/Main.dc.html): #26142E background, #FBF7EC text, 260 px wide.
 * Where it opens: under the row that holds the button, from the row's left edge; that row needs
 * the class `relative`.
 * Who uses it: DateOfBirthField (src/features/auth/components/) and
 * PictureRulesNote (src/features/pictures/components/), on every picture upload, and FactTip
 * (the 24 px "i" after a short fact, canvas Version 41).
 */
import { useState, type KeyboardEvent } from 'react';

/** What the tooltip needs. */
export interface InfoTooltipProps {
  /** The tooltip's id; the field it explains lists it in aria-describedby. */
  tooltipId: string;
  /** The button's accessible name, for example "Why we ask for your year of birth". */
  buttonLabel: string;
  /** The explanation itself. */
  text: string;
  /**
   * The 20 px "i" inside a fact box (NEWLOOK-5a; kit `.tip`, board B01's rating); its touch area
   * reaches 28 px (rule 9). Left out, the 32 px button beside a field.
   */
  isSmall?: boolean;
  /**
   * The 24 px "i" after a short fact (NEWLOOK canvas Version 41, kit `.hjtip` and `.itipbox`): a
   * light box (the box surface with its line) opens under it instead of the dark tooltip. Used
   * through FactTip.
   */
  isFact?: boolean;
  /**
   * A fact "i" that sits after a label part-way across a row (the date of birth legend, DOB-1):
   * its box opens from the row's left edge instead of from the "i", so it never runs off a 390 px
   * screen. The row needs the class `relative`.
   */
  opensFromRow?: boolean;
}

/** The 32 px "i" beside a field. */
const buttonClassName =
  'inline-flex size-8 items-center justify-center rounded-full border border-control-border bg-surface font-heading type-body font-bold text-ink-heading';

/** The 20 px "i" inside a fact box; the ::after layer widens the touch area to 28 px. */
const smallButtonClassName =
  "relative inline-flex size-5 items-center justify-center rounded-full border border-control-border bg-field font-body type-kicker font-semibold normal-case tracking-normal text-ink-heading after:absolute after:-inset-1 after:content-['']";

/**
 * The 24 px "i" after a short fact (kit .hjtip: 1 px control edge, 12 px Inter 600). The kicker
 * type capitalises and spaces its letters, so normal-case and tracking-normal keep the board's
 * lower-case "i" (the staff sign-in check, NEWLOOK-14, found a capital "I").
 */
const factButtonClassName =
  'ml-2 inline-flex size-6 shrink-0 items-center justify-center rounded-full border border-control-border bg-field font-body type-kicker font-semibold normal-case tracking-normal text-ink';

/** The dark tooltip beside a field or in a fact box. */
const darkBoxClassName =
  'absolute top-full left-0 z-20 w-[260px] max-w-[calc(100vw-48px)] rounded-card bg-ink px-4 py-3 type-meta leading-normal font-normal text-on-primary shadow-popover';

/** The light box after a fact (kit .itipbox: the box surface, 12 px corners, 300 px at most). */
const factBoxClassName =
  'absolute top-full left-0 z-20 mt-2 w-max max-w-[min(300px,calc(100vw-48px))] rounded-field border border-border bg-surface px-4 py-3 type-meta font-normal text-ink normal-case tracking-normal shadow-popover';

/** Picks the button's classes for the three looks. */
function buttonClassFor(isSmall: boolean, isFact: boolean): string {
  if (isFact) return factButtonClassName;
  return isSmall ? smallButtonClassName : buttonClassName;
}

/**
 * Renders the button and its tooltip.
 *
 * @returns the "i" button with the tooltip under it when open
 */
export function InfoTooltip({
  tooltipId,
  buttonLabel,
  text,
  isSmall = false,
  isFact = false,
  opensFromRow = false,
}: InfoTooltipProps) {
  const [isOpen, setIsOpen] = useState(false);

  /**
   * Escape closes the tooltip and leaves focus where it is (WCAG 2.2, 1.4.13 "dismissible").
   * While the tooltip is open, that Escape is used up here, so a dialog around it (the chapter
   * picture dialog, PICTURES-1) stays open; a second Escape then closes the dialog as usual.
   */
  function handleKeyDown(event: KeyboardEvent) {
    if (event.key !== 'Escape' || !isOpen) return;
    event.preventDefault();
    event.stopPropagation();
    setIsOpen(false);
  }

  return (
    // No positioning here: the tooltip opens under the row that holds the button (which must be
    // `relative`), lined up with the field, so it never runs off a 390 px screen.
    // A fact's tip opens under its own "i" (the wrapper is the anchor), as the kit's .itip does.
    <span className={isFact && !opensFromRow ? 'relative inline-flex' : 'inline-flex'}>
      <button
        type="button"
        aria-label={buttonLabel}
        aria-describedby={isFact ? tooltipId : undefined}
        aria-expanded={isOpen}
        onMouseEnter={() => setIsOpen(true)}
        onMouseLeave={() => setIsOpen(false)}
        onFocus={() => setIsOpen(true)}
        onBlur={() => setIsOpen(false)}
        onKeyDown={handleKeyDown}
        onClick={() => setIsOpen((current) => !current)}
        className={buttonClassFor(isSmall, isFact)}
      >
        i
      </button>
      {/* The tooltip listens for the pointer only so it stays open while the pointer is over it
          (WCAG 2.2, 1.4.13 "hoverable"); it takes no clicks or keys, so this is not a hidden control. */}
      {/* eslint-disable-next-line jsx-a11y/no-noninteractive-element-interactions */}
      <span
        id={tooltipId}
        role="tooltip"
        hidden={!isOpen}
        onMouseEnter={() => setIsOpen(true)}
        onMouseLeave={() => setIsOpen(false)}
        className={isFact ? factBoxClassName : darkBoxClassName}
      >
        {text}
      </span>
    </span>
  );
}
