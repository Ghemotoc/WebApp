/**
 * SampleSpaceJoin: the join button of the Book clubs page's space (S1-E11-98) and the line beside
 * it. It says what a member sees on a real space (SpaceJoinActions): with "At once" a press joins
 * and a second one leaves; with "By request" it sends a request that can be taken back. It changes
 * only this box: nothing is stored or sent.
 * Who shows it: TrySpaceSample. What it calls: the spaces' texts.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import type { SpaceJoining } from '@/features/spaces/api/spaces';
import { useSpacesTranslation } from '@/features/spaces/registerSpacesTranslations';

/** The button's words and the line beside it, before and after the press, for each way to join. */
const joinWords = {
  open: { before: 'join.noteOpen', pressed: 'join.joined', after: 'join.noteMember' },
  approve: { before: 'join.noteApprove', pressed: 'join.cancelRequest', after: 'join.notePending' },
} as const satisfies Record<SpaceJoining, unknown>;

/**
 * Renders the button and its line.
 *
 * @param props.joining - how people join
 * @param props.ownerName - whose space it is, for "inkwolf sees the request"
 * @returns the row
 */
export function SampleSpaceJoin({
  joining,
  ownerName,
}: {
  joining: SpaceJoining;
  ownerName: string;
}) {
  const { t } = useSpacesTranslation();
  const [hasPressed, setHasPressed] = useState(false);
  const words = joinWords[joining];
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
      <Button variant="secondary" onClick={() => setHasPressed(!hasPressed)}>
        {t(hasPressed ? words.pressed : 'join.join')}
      </Button>
      <p aria-live="polite" className="m-0 type-meta text-ink-muted">
        {t(hasPressed ? words.after : words.before, { owner: ownerName })}
      </p>
    </div>
  );
}
