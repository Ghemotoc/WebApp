/**
 * AtlasMapSample: Story Atlas's own relationship map with a sample story from the CMS
 * (S1-E11-93). It is the same component writers use, so a change there shows here too. The
 * category switches work; nothing is saved, and no card is a link, because there is no real story
 * behind it. The ties are also written out for screen readers, as Story Atlas lists them.
 * Who shows it: AtlasMapBlock, as a lazy chunk (it brings Story Atlas's texts with it). What it
 * calls: RelationshipMap, useRelationshipWords, atlasSampleCast and useTriedValue.
 */
import { RelationshipMap } from '@/features/atlas/components/RelationshipMap';
import { useRelationshipWords } from '@/features/atlas/hooks/useRelationshipWords';
import {
  relationshipCategories,
  type RelationshipCategory,
} from '@/features/atlas/lib/relationshipCategories';

import { useTriedValue } from '../../hooks/useTriedValue';
import { atlasSampleCast } from '../../lib/atlasSampleCast';

/** What the sample needs: the block's lines, and a key that is the same in both languages. */
interface AtlasMapSampleProps {
  sampleKey: string;
  people: string;
  ties: string;
}

/**
 * Renders the map.
 *
 * @returns the switches, the map and its ties in words
 */
export default function AtlasMapSample({ sampleKey, people, ties }: AtlasMapSampleProps) {
  const cast = atlasSampleCast(people, ties);
  const words = useRelationshipWords(cast);
  // The switched-off categories, kept for the tab so a language change doesn't bring them back.
  const [hidden, setHidden] = useTriedValue(`${sampleKey}-hidden`, '');
  const hiddenCategories: RelationshipCategory[] = relationshipCategories.filter((category) =>
    hidden.split(' ').includes(category),
  );
  return (
    <>
      <RelationshipMap
        addressOf={() => null}
        cast={cast}
        words={words}
        hiddenCategories={hiddenCategories}
        onHiddenChange={(categories) => setHidden(categories.join(' '))}
      />
      <ul className="sr-only">
        {cast.relationships.map((tie) => (
          <li key={tie.id}>{words.sentence(tie)}</li>
        ))}
      </ul>
    </>
  );
}
