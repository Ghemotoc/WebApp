/**
 * CastCard: the card of the person picked on the relationship map (story S1-E17-39): the face, the
 * name, a short line about them, each of their relationships in words beside a piece of its line,
 * "Open character" and "Show everyone".
 *
 * On a wide screen it stands at the top of the page's right column, when the page has one
 * (CastCardPlaceContext). Everywhere else it is a sheet at the bottom of the screen: the map stays
 * in reach above it, so the reader can go from one name to the next.
 * Who uses it: RelationshipMap. What it calls: useCardMeta, CastFace, LineSample and MaybeLink's
 * rule that a character without a page has no link.
 */
import { useContext, useLayoutEffect, useRef, type RefObject } from 'react';
import { createPortal } from 'react-dom';
import { Link } from 'react-router';

import { useIsNarrowScreen } from '@/app/shell/useIsNarrowScreen';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { StoryCast, StoryCharacter } from '../api/characters';
import { CastCardPlaceContext } from '../hooks/castCardPlaceContext';
import { useCardMeta } from '../hooks/useCardMeta';
import { useClearOfCard } from '../hooks/useClearOfCard';
import { useCloseWithMap } from '../hooks/useCloseWithMap';
import type { RelationshipWords } from '../hooks/useRelationshipWords';
import { categoryOf } from '../lib/relationshipCategories';
import { useCastMapTranslation } from '../registerCastMapTranslations';

import { CastFace } from './CastFace';
import { LineSample } from './LineSample';

/** What the card needs. */
export interface CastCardProps {
  id: string;
  character: StoryCharacter;
  /** The person's family color on the map. */
  family: number | null;
  cast: StoryCast;
  words: RelationshipWords;
  /** The character's page, or null when this reader can't open one. */
  address: string | null;
  onShowEveryone: () => void;
  /** Lets go of the person when the map has left the screen; it must stay the same function. */
  onAway: () => void;
}

/** The card's face, in pixels. */
const cardFace = 56;

/** The card in the right column, and the sheet at the bottom of the screen. */
const columnLook = 'rounded-card border p-6';
const bottomLook =
  'fixed inset-x-0 top-auto bottom-0 z-30 m-0 w-full max-h-[50vh] overflow-y-auto rounded-t-dialog border-t p-5 pb-[calc(20px+env(safe-area-inset-bottom))] shadow-dialog min-[600px]:right-6 min-[600px]:bottom-6 min-[600px]:left-auto min-[600px]:w-[400px] min-[600px]:rounded-dialog min-[600px]:border min-[600px]:p-6';

/**
 * Lifts the sheet over the page (the browser's own "popover"), so it holds to the bottom of the
 * screen whatever the page around it does, while the keyboard still meets it right after the map.
 * A browser without popovers draws it as an ordinary fixed box.
 */
function useSheetOverPage(cardRef: RefObject<HTMLElement | null>, isAtBottom: boolean): void {
  useLayoutEffect(() => {
    const card = cardRef.current;
    if (!isAtBottom || card === null || typeof card.showPopover !== 'function') return undefined;
    card.showPopover();
    return () => card.hidePopover();
  }, [cardRef, isAtBottom]);
}

/** The face, the name and the short line. */
function CardHead({ character, family }: Pick<CastCardProps, 'character' | 'family'>) {
  const meta = useCardMeta()(character);
  return (
    <div className="flex min-w-0 items-center gap-4">
      <CastFace character={character} size={cardFace} family={family} />
      <div className="flex min-w-0 flex-col gap-1">
        <h2 className="m-0 type-heading break-words text-ink-heading">{character.name}</h2>
        {meta !== '' && <p className="m-0 type-meta break-words text-ink-muted">{meta}</p>}
      </div>
    </div>
  );
}

/** Each relationship of the person, in words beside a piece of its line. */
function CardRelationships({
  character,
  cast,
  words,
}: Pick<CastCardProps, 'character' | 'cast' | 'words'>) {
  const theirs = cast.relationships.filter(
    ({ fromId, toId }) => fromId === character.id || toId === character.id,
  );
  return (
    <ul className="m-0 list-none p-0">
      {theirs.map((relationship) => (
        <li
          key={relationship.id}
          className="flex items-center gap-3 border-b border-hairline py-2 last:border-b-0"
        >
          <LineSample category={categoryOf(relationship.kind)} colours={cast.relationshipColours} />
          <span className="min-w-0 type-body break-words text-ink">
            {words.sentence(relationship)}
          </span>
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the card in its place.
 *
 * @returns the card, in the right column or at the bottom of the screen
 */
export function CastCard(props: CastCardProps) {
  const { id, character, family, cast, words, address, onShowEveryone, onAway } = props;
  const { t } = useCastMapTranslation();
  const place = useContext(CastCardPlaceContext);
  const isNarrow = useIsNarrowScreen();
  const isAtBottom = isNarrow || place === null;
  const cardRef = useRef<HTMLElement>(null);
  useSheetOverPage(cardRef, isAtBottom);
  useCloseWithMap(character.id, isAtBottom, onAway);
  useClearOfCard(cardRef, character.id, isAtBottom);
  const card = (
    <section
      ref={cardRef}
      id={id}
      popover={isAtBottom ? 'manual' : undefined}
      aria-label={character.name}
      data-testid="atlas-map-card"
      className={`cast-map-card flex flex-col gap-4 ${isAtBottom ? `is-sheet ${bottomLook}` : columnLook}`}
    >
      <CardHead character={character} family={family} />
      <CardRelationships character={character} cast={cast} words={words} />
      <div className="flex flex-wrap gap-2">
        {address !== null && (
          <Link to={address} className={buttonClassName({ variant: 'secondary' })}>
            {t('openCharacter')}
          </Link>
        )}
        <Button variant="secondary" onClick={onShowEveryone}>
          {t('showEveryone')}
        </Button>
      </div>
    </section>
  );
  return isAtBottom ? card : createPortal(card, place);
}
