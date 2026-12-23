/**
 * PlanPersonRow: one character as Story Atlas's lists draw them: the round face, the name in bold
 * and the line under it (S1-E11-97). CastList's own row is a link into the planner, so this one
 * draws the same look without the link.
 * Who shows it: PlanCharacters and PlanShareBlock. What it calls: CharacterFace.
 */
import type { ReactNode } from 'react';

import { CharacterFace } from '@/features/atlas/components/CharacterFace';

import type { PlanPerson } from '../../../lib/planSample';

/**
 * Renders the row's inside; the caller draws the list item.
 *
 * @param props.place - the character's place, which picks the face's colour
 * @param props.children - what stands at the end of the row, or nothing
 * @returns the face, the name and the line
 */
export function PlanPersonRow({
  person,
  place,
  children,
}: {
  person: PlanPerson;
  place: number;
  children?: ReactNode;
}) {
  return (
    <>
      <CharacterFace
        id={`person-${String(place)}`}
        name={person.name}
        character={null}
        size="medium"
      />
      <span className="flex min-w-0 flex-1 flex-col">
        <span className="type-label font-semibold wrap-anywhere text-ink-heading">
          {person.name}
        </span>
        <span className="type-meta wrap-anywhere text-ink-muted">{person.words}</span>
      </span>
      {children}
    </>
  );
}
