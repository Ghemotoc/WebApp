/**
 * AtlasMapSample: Story Atlas's own relationship map with a sample story from the CMS
 * (S1-E11-93). It is the same component writers use, so a change there shows here too. The
 * names and the chips work; nothing is saved, and a person's card has no link, because there is no
 * real story behind it. The ties are also written out for screen readers, as Story Atlas lists them.
 * Who shows it: AtlasMapBlock, as a lazy chunk (it brings Story Atlas's texts with it). What it
 * calls: RelationshipMap, useRelationshipWords and atlasSampleCast.
 */
import { useMemo } from 'react';

import { RelationshipMap } from '@/features/atlas/components/RelationshipMap';
import { useRelationshipWords } from '@/features/atlas/hooks/useRelationshipWords';

import { atlasSampleCast } from '../../lib/atlasSampleCast';

/** What the sample needs: the block's lines. */
interface AtlasMapSampleProps {
  people: string;
  ties: string;
}

/**
 * Renders the map.
 *
 * @returns the map and its ties in words
 */
export default function AtlasMapSample({ people, ties }: AtlasMapSampleProps) {
  // Built once for these words, so a new render doesn't place everybody again.
  const cast = useMemo(() => atlasSampleCast(people, ties), [people, ties]);
  const words = useRelationshipWords(cast);
  return (
    <>
      <RelationshipMap addressOf={() => null} cast={cast} words={words} />
      <ul className="sr-only">
        {cast.relationships.map((tie) => (
          <li key={tie.id}>{words.sentence(tie)}</li>
        ))}
      </ul>
    </>
  );
}
