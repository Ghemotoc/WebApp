/**
 * MemberHint: one hint in place for new members (board A16, "Hints in place"; H1 to H7 of the
 * doc "Content: tips for new members", approved by Robert on 5 Dec 2026).
 *
 * A small plum note with white words (violet at night), a bold first line, one plain line, an
 * optional link and one white Got it button. It is a note in the page (role="note"), never a
 * dialog or a toast, never covers what it explains and never times out (WCAG 2.2, 1.4.13).
 * The control it explains points to it with aria-describedby, and Got it moves the focus there.
 * It shows on at most three visits (days) until answered, one hint on screen at a time.
 * Who shows it: HintSlot, lazily, on Read, story settings, Story stats, the chapter editor, the
 * reader's comment box, another member's profile and Write.
 * What it calls: useMemberHints (the state, counting a day, Got it), useHintTurn (one at a time)
 * and lib/hintRules.ts.
 */
import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';

import type { InPlaceHintKey } from '../api/memberHints';
import { useHintTurn } from '../hooks/useHintTurn';
import { useCloseHint, useMemberHints, useNoteHintShown } from '../hooks/useMemberHints';
import { isHintDue, shouldCountToday } from '../lib/hintRules';
import { useTipsTranslation } from '../registerTipsTranslations';

/** What a hint needs. */
export interface MemberHintProps {
  /** Which hint (H1 to H7). */
  hintKey: InPlaceHintKey;
  /** The id of the control it explains: linked with aria-describedby, focused after Got it. */
  controlId: string;
  /** A link the hint offers (H5 Community guidelines, H7 Writing guides), or nothing. */
  linkTo?: string;
  /** Extra classes for the hint's place in the page (a top margin, a width). */
  className?: string;
  /**
   * True once the member already did what the hint explains (a chapter published): the hint
   * closes for good without showing.
   */
  isDone?: boolean;
}

/**
 * Adds or removes one id in an element's aria-describedby, keeping the ids already there.
 *
 * @param controlId - the element's id
 * @param noteId - the hint's id
 * @param isLinked - true to add, false to remove
 */
function linkDescription(controlId: string, noteId: string, isLinked: boolean) {
  const control = document.getElementById(controlId);
  if (control === null) return;
  const ids = (control.getAttribute('aria-describedby') ?? '').split(' ').filter(Boolean);
  const others = ids.filter((id) => id !== noteId);
  const next = isLinked ? [...others, noteId] : others;
  if (next.length === 0) control.removeAttribute('aria-describedby');
  else control.setAttribute('aria-describedby', next.join(' '));
}

/** What can take the focus inside a control's wrapper. */
const focusableInside = 'select, input:checked, input, button, a[href], textarea, [tabindex]';

/**
 * Puts the focus on the control a hint explained: the element itself when it takes focus, or the
 * first control inside it (a group of chips, a list of shelves).
 *
 * @param controlId - the control's id
 */
function focusControl(controlId: string) {
  const control = document.getElementById(controlId);
  if (control === null) return;
  const target = control.matches(focusableInside)
    ? control
    : control.querySelector<HTMLElement>(focusableInside);
  if (target !== null) {
    target.focus();
    return;
  }
  // Nothing inside takes the focus: the wrapper takes it, for this once.
  control.setAttribute('tabindex', '-1');
  control.focus();
}

/**
 * While the hint shows, the control it explains names it as its description (aria-describedby).
 *
 * @param isShowing - true while the hint is on screen
 * @param controlId - the control's id
 * @param noteId - the hint's id
 */
function useDescribedControl(isShowing: boolean, controlId: string, noteId: string) {
  useEffect(() => {
    if (!isShowing) return undefined;
    linkDescription(controlId, noteId, true);
    // A control that sets its own description (a counter that comes and goes) can drop the
    // hint's id when it draws again, so the id is put back each time.
    const control = document.getElementById(controlId);
    const watcher = new MutationObserver(() => {
      const ids = (control?.getAttribute('aria-describedby') ?? '').split(' ');
      if (!ids.includes(noteId)) linkDescription(controlId, noteId, true);
    });
    if (control !== null) {
      watcher.observe(control, { attributes: true, attributeFilter: ['aria-describedby'] });
    }
    return () => {
      watcher.disconnect();
      linkDescription(controlId, noteId, false);
    };
  }, [isShowing, controlId, noteId]);
}

/**
 * Decides whether the hint is on screen now, and counts today once when it is.
 *
 * @param hintKey - which hint
 * @param place - the element the hint sits in
 * @param isDone - true once the member did what the hint explains
 * @returns true while the hint shows
 */
function useHintShowing(
  hintKey: InPlaceHintKey,
  place: HTMLElement | null,
  isDone: boolean,
): boolean {
  const { state } = useMemberHints();
  const noteShown = useNoteHintShown();
  const closeHint = useCloseHint();
  const isDue = state !== null && !isDone && isHintDue(state, hintKey);
  const isOpen = state !== null && state.hints[hintKey]?.isClosed !== true;
  useEffect(() => {
    // The member already did what the hint explains: it never needs to show (the stop rules).
    if (isDone && isOpen && state !== null && !state.isStaff && !closeHint.isPending) {
      closeHint.mutate(hintKey);
    }
  }, [isDone, isOpen, state, hintKey, closeHint]);
  const isShowing = useHintTurn(hintKey, place, isDue);
  const hasCounted = useRef(false);
  useEffect(() => {
    // A day counts once, the first time the hint draws that day (the brief's rule 3).
    if (!isShowing || state === null || hasCounted.current) return;
    hasCounted.current = true;
    if (shouldCountToday(state, hintKey)) noteShown.mutate(hintKey);
  }, [isShowing, state, hintKey, noteShown]);
  return isShowing;
}

/**
 * Renders the hint while it is due, and nothing otherwise.
 *
 * @returns the note, or an empty place holder that keeps its place in the page's order
 */
export function MemberHint({
  hintKey,
  controlId,
  linkTo,
  className = '',
  isDone = false,
}: MemberHintProps) {
  const { t } = useTipsTranslation();
  const [place, setPlace] = useState<HTMLDivElement | null>(null);
  const isShowing = useHintShowing(hintKey, place, isDone);
  const closeHint = useCloseHint();
  const noteId = `member-hint-${hintKey}`;
  useDescribedControl(isShowing, controlId, noteId);

  /** Got it: closes the hint for good and puts the focus on what it explained. */
  function answer() {
    closeHint.mutate(hintKey);
    focusControl(controlId);
  }

  return (
    <div ref={setPlace} className={isShowing ? className : 'contents'}>
      {isShowing && (
        <div
          id={noteId}
          role="note"
          className="grid max-w-[360px] justify-items-start gap-2 rounded-[16px_16px_16px_4px] bg-chip-on px-5 py-4 text-chip-on-text"
        >
          <p className="m-0 type-label font-semibold text-chip-on-text">
            {t(`onboarding.hints.${hintKey}.title`)}
          </p>
          <p className="m-0 type-body text-chip-on-text">{t(`onboarding.hints.${hintKey}.text`)}</p>
          {linkTo !== undefined && (
            <Link
              to={linkTo}
              className="font-semibold text-chip-on-text underline"
              // H7's link opens the writing guides, which is what it asks for (its stop rule).
              onClick={hintKey === 'write_guides' ? () => closeHint.mutate(hintKey) : undefined}
            >
              {t(`onboarding.hints.${hintKey}.link`)}
            </Link>
          )}
          <Button
            type="button"
            variant="secondary"
            className="mt-2 border-on-primary bg-on-primary text-ink-on-light"
            onClick={answer}
          >
            {t('onboarding.hints.gotIt')}
          </Button>
        </div>
      )}
    </div>
  );
}

export default MemberHint;
