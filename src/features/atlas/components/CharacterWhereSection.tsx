/**
 * CharacterWhereSection: "Where they are" on a character sheet (board E23 "Where she is",
 * NEWLOOK-8a; story S1-E17-12). One group of the sheet with two lines: "Appears in" (the chapters
 * from each chapter's plan) and "Mentioned in" (the places that link to the character).
 *
 * The board writes the heading with the character's pronoun; the sheet can't know it, so it says
 * "Where they are" (docs/board-fixes.md).
 * Who uses it: CharacterSheet. What it calls: SheetSection, CharacterAppearancesSection and
 * CharacterMentionsList.
 */
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterAppearancesSection } from './CharacterAppearancesSection';
import { CharacterMentionsList } from './CharacterMentionsList';
import { SheetSection } from './SheetSection';

/**
 * Renders the group.
 *
 * @param props.slug - the story's address, for the links
 * @param props.characterId - the character's ID
 * @returns the group with both lines
 */
export function CharacterWhereSection({
  slug,
  characterId,
}: {
  slug: string;
  characterId: string;
}) {
  const { t } = useAtlasTranslation();
  return (
    <SheetSection title={t('characters.where')} contentClassName="gap-4">
      <CharacterAppearancesSection slug={slug} characterId={characterId} />
      <CharacterMentionsList slug={slug} characterId={characterId} />
    </SheetSection>
  );
}
