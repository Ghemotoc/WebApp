/**
 * FindNameLink: "Find a name" under the name of a new character, to the names' pages (S1-E21-10).
 *
 * It shows only while the character still has the name every new character starts with. The link
 * remembers the character, so "Use this name" comes back to this sheet.
 * Who shows it: CharacterIdentityFields. What it calls: lib/characterWithoutName.ts.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useNamesLinks } from '@/features/names/hooks/useNamesLinks';
import { useNamesTranslation } from '@/features/names/registerNamesTranslations';

import { rememberCharacterWithoutName } from '../lib/characterWithoutName';

/**
 * Renders the link.
 *
 * @param props.storySlug - the character's story
 * @param props.characterId - the character
 * @returns the link
 */
export function FindNameLink(props: { storySlug: string; characterId: string }) {
  const { t } = useNamesTranslation();
  const linkTo = useNamesLinks();
  return (
    <Link
      to={linkTo()}
      onClick={() => rememberCharacterWithoutName(props)}
      className={buttonClassName({ variant: 'text' }, 'self-start')}
    >
      {t('use.findName')}
    </Link>
  );
}
