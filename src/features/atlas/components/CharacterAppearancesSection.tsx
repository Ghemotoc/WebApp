/**
 * CharacterAppearancesSection: "Appears in" on a character sheet (story S1-E17-12: "given chapters
 * where the character is the POV or marked present, when I view the sheet, then 'Appears in'
 * lists them"; "when I choose an item, then it opens with one click").
 *
 * One line of the sheet's "Where they are" group (board E23, NEWLOOK-8a): "Appears in" in bold,
 * then each chapter as a link to its editor with whether the character is the point of view,
 * present or both, one after the other with a middot between them.
 * Who uses it: CharacterWhereSection. What it calls: useCharacterAppearances →
 * character_appearances().
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import type { CharacterAppearance } from '../api/chapterPlans';
import { useCharacterAppearances } from '../hooks/useCharacterAppearances';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { inlineItemClassName, inlineListClassName } from './inlineListClasses';

/** The words for how the character is in one chapter. */
function roleKey(appearance: CharacterAppearance): string {
  if (appearance.isPov && appearance.isPresent) return 'chapterPlan.appearsIn.povAndPresent';
  if (appearance.isPov) return 'chapterPlan.appearsIn.pov';
  return 'chapterPlan.appearsIn.present';
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's address, for the chapter links
 * @param props.characterId - the character's ID
 * @returns the line with the chapters, a note when there is none yet, or a plain message
 */
export function CharacterAppearancesSection({
  slug,
  characterId,
}: {
  slug: string;
  characterId: string;
}) {
  const { t } = useAtlasTranslation();
  const { appearances, loadFailed } = useCharacterAppearances(characterId, slug);
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t('chapterPlan.appearsIn.heading')}
      </p>
      {loadFailed && <Notice tone="error">{t('chapterPlan.appearsIn.loadFailed')}</Notice>}
      {appearances?.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('chapterPlan.appearsIn.none')}</p>
      )}
      {appearances !== undefined && appearances !== null && appearances.length > 0 && (
        <ul className={inlineListClassName} data-testid="atlas-appears-in">
          {appearances.map((appearance) => (
            <li key={appearance.code} className={inlineItemClassName}>
              <Link to={`/write/s/${slug}/c/${appearance.code}`} className="text-link underline">
                {t('chapterPlan.appearsIn.chapter', {
                  number: appearance.position,
                  title: appearance.title === '' ? t('chapterPlan.untitled') : appearance.title,
                })}
              </Link>{' '}
              <span className="text-ink-muted">{t(roleKey(appearance))}</span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
