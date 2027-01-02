/**
 * WordMeaningCard: what one chosen word means, grown from the selection bar (story S1-E4-18a;
 * board B30-ReaderWord).
 *
 * The card shows the base word, up to three meanings, the source with its licence (Laura, 1 Jan
 * 2027) and, under a line, today's buttons. With a mouse it stands 8 px under the word, or over it
 * when there is no room; on a touch screen it sits at the foot, because the phone's own menu
 * stands at the word. Escape or the cross closes it.
 * Who uses it: SelectionComment. What it calls: useWordMeaning.
 */
import { useEffect, useLayoutEffect, useRef, type ReactNode, type RefObject } from 'react';

import { CrossIcon } from '@/components/icons/CrossIcon';

import { useWordMeaning, type WordLookUp } from '../hooks/useWordMeaning';
import { useWordMeaningTranslation } from '../registerWordMeaningTranslations';

/** The card's room from the window's edges and from the word (board B30). */
const EDGE = 16;
const GAP = 8;

/** The word's own box in the window. */
export interface WordBox {
  top: number;
  bottom: number;
  left: number;
}

/** What the card's top line needs. */
interface CardHeadProps {
  lookUp: WordLookUp;
  word: string;
  onClose: () => void;
}

/** What the card needs: the word, where it is (null on a touch screen) and today's buttons. */
interface WordMeaningCardProps {
  word: string;
  at: WordBox | null;
  onClose: () => void;
  children: ReactNode;
}

/**
 * Places the card under the word, or over it, inside the window. The card sits in the stanza's
 * slot, where an element around the text may make "fixed" count from itself, so it is placed,
 * measured and moved by the difference (as the bar is).
 *
 * @param at - the word's box, or null to leave the stylesheet's place at the foot
 * @returns the ref for the card
 */
function usePlaceBesideWord(at: WordBox | null) {
  const cardRef = useRef<HTMLDivElement>(null);
  // On every drawing, because the card grows when the answer arrives.
  useLayoutEffect(() => {
    const card = cardRef.current;
    if (card === null || at === null) return;
    const { width, height } = card.getBoundingClientRect();
    const under = at.bottom + GAP;
    const fitsUnder = under + height <= window.innerHeight - EDGE;
    const top = fitsUnder ? under : Math.max(EDGE, at.top - GAP - height);
    const left = Math.max(EDGE, Math.min(at.left, window.innerWidth - EDGE - width));
    card.style.top = `${String(top)}px`;
    card.style.left = `${String(left)}px`;
    const box = card.getBoundingClientRect();
    card.style.top = `${String(top + top - box.top)}px`;
    card.style.left = `${String(left + left - box.left)}px`;
  });
  return cardRef;
}

/**
 * Keeps the chosen words chosen: a press on the card must not clear them. Listened on the element
 * itself, because the card is a group, not a control.
 */
function useKeptSelection(cardRef: RefObject<HTMLDivElement | null>) {
  useEffect(() => {
    const card = cardRef.current;
    /** Stops the press from moving the selection. */
    function keep(event: Event) {
      event.preventDefault();
    }
    card?.addEventListener('mousedown', keep);
    return () => card?.removeEventListener('mousedown', keep);
  }, [cardRef]);
}

/** Closes the card on Escape. */
function useEscape(onClose: () => void) {
  useEffect(() => {
    /** Escape closes the card; the chosen words stay chosen. */
    function onKeyDown(event: KeyboardEvent) {
      if (event.key === 'Escape') onClose();
    }
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  }, [onClose]);
}

/** The meanings under their kinds, numbered through (board B30, "Found"). */
function Meanings({ lookUp }: { lookUp: WordLookUp }) {
  const { t } = useWordMeaningTranslation();
  if (lookUp.state !== 'answered' || lookUp.answer.word === null) return null;
  const { groups } = lookUp.answer;
  return (
    <div className="tmc-word-card__body">
      {groups.map((group, index) => (
        <div key={group.kind}>
          {groups.length > 1 && <div className="tmc-word-card__kind">{t(group.kind)}</div>}
          <ol
            className="tmc-word-card__list"
            lang="en"
            start={1 + groups.slice(0, index).reduce((sum, one) => sum + one.meanings.length, 0)}
          >
            {group.meanings.map((meaning) => (
              <li key={meaning}>{meaning}</li>
            ))}
          </ol>
        </div>
      ))}
    </div>
  );
}

/** The line for "looking", "no definition" and "couldn't look it up" (board B30, states 3 to 5). */
function StateLine({ lookUp, tryAgain }: { lookUp: WordLookUp; tryAgain: () => void }) {
  const { t, i18n } = useWordMeaningTranslation();
  if (lookUp.state === 'looking') {
    return <div className="tmc-word-card__body">{t('looking')}</div>;
  }
  if (lookUp.state === 'failed') {
    return (
      <div className="tmc-word-card__body">
        {t('failed')}{' '}
        <button type="button" className="tmc-word-card__retry" onClick={tryAgain}>
          {i18n.t('common:errorPage.tryAgain')}
        </button>
      </div>
    );
  }
  if (lookUp.state === 'answered' && lookUp.answer.word === null) {
    return <div className="tmc-word-card__body">{t('none')}</div>;
  }
  return null;
}

/** The source and its licence, under the meanings (Laura, 1 Jan 2027). */
function SourceLine() {
  const { t } = useWordMeaningTranslation();
  return (
    <div className="tmc-word-card__source">
      <a href="https://en-word.net/" target="_blank" rel="noopener noreferrer">
        Open English WordNet
      </a>
      , {t('basedOn')},{' '}
      <a
        href="https://creativecommons.org/licenses/by/4.0/"
        target="_blank"
        rel="noopener noreferrer"
      >
        CC BY 4.0
      </a>
    </div>
  );
}

/** What a screen reader hears once: the word, its kind and the first meaning, or the state. */
function useSpokenAnswer(lookUp: WordLookUp): string {
  const { t } = useWordMeaningTranslation();
  if (lookUp.state === 'failed') return t('failed');
  if (lookUp.state !== 'answered') return '';
  const group = lookUp.answer.groups[0];
  if (lookUp.answer.word === null || group === undefined) return t('none');
  return `${lookUp.answer.word}, ${t(group.kind)}: ${group.meanings[0] ?? ''}`;
}

/** The base word (or the chosen one until it is known), its only kind and the cross. */
function CardHead({ lookUp, word, onClose }: CardHeadProps) {
  const { t, i18n } = useWordMeaningTranslation();
  const answer = lookUp.state === 'answered' ? lookUp.answer : null;
  const onlyKind = answer?.groups.length === 1 ? answer.groups[0]?.kind : undefined;
  return (
    <div className="tmc-word-card__head">
      <span className="tmc-word-card__word" lang="en">
        {answer?.word ?? word}
      </span>
      {onlyKind !== undefined && <span className="tmc-word-card__kind">{t(onlyKind)}</span>}
      <button
        type="button"
        className="tmc-word-card__close"
        aria-label={i18n.t('common:sheet.close')}
        onClick={onClose}
      >
        <CrossIcon size={18} />
      </button>
    </div>
  );
}

/**
 * Renders the card.
 *
 * @param props - see WordMeaningCardProps
 * @returns the card
 */
export function WordMeaningCard({ word, at, onClose, children }: WordMeaningCardProps) {
  const { t, i18n } = useWordMeaningTranslation();
  const { lookUp, tryAgain } = useWordMeaning(word);
  const spoken = useSpokenAnswer(lookUp);
  const cardRef = usePlaceBesideWord(at);
  useKeptSelection(cardRef);
  useEscape(onClose);
  const answer = lookUp.state === 'answered' ? lookUp.answer : null;
  const heading = answer?.word ?? word;
  return (
    <div
      ref={cardRef}
      role="group"
      aria-label={t('label', { word: heading })}
      lang={i18n.language}
      className={at === null ? 'tmc-word-card tmc-word-card--foot' : 'tmc-word-card'}
    >
      <CardHead lookUp={lookUp} word={word} onClose={onClose} />
      <Meanings lookUp={lookUp} />
      <StateLine lookUp={lookUp} tryAgain={tryAgain} />
      {answer !== null && answer.word !== null && <SourceLine />}
      <div role="status" className="sr-only">
        {spoken}
      </div>
      <div className="tmc-word-card__actions">{children}</div>
    </div>
  );
}
