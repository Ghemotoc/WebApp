/**
 * CharacterMentionsList: "Mentioned in" on a character sheet (story S1-E17-12: "Given bible
 * entries, chapters, ideas or other sheets that link to the character with [[their name]] or an
 * alias, when I view the sheet, then 'Mentioned in' lists them"; "when I choose an item, then it
 * opens with one click").
 *
 * One line of the sheet's "Where they are" group (board E23, NEWLOOK-8a): "Mentioned in" in bold,
 * then each place as a link to it with what kind of place it is in words, a middot between them.
 * Who uses it: CharacterWhereSection. What it calls: useCharacterMentions → character_mentions()
 * and lib/itemAddress.ts.
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import { useCharacterMentions } from '../hooks/useCharacterMentions';
import { itemAddress } from '../lib/itemAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { inlineItemClassName, inlineListClassName } from './inlineListClasses';

/**
 * Renders the list.
 *
 * @param props.slug - the story's address, for the links
 * @param props.characterId - the character's ID
 * @returns the line with the places, a note when there is none yet, or a plain message
 */
export function CharacterMentionsList({
  slug,
  characterId,
}: {
  slug: string;
  characterId: string;
}) {
  const { t } = useAtlasTranslation();
  const { mentions, loadFailed } = useCharacterMentions(characterId, slug);
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t('links.mentionedIn.heading')}
      </p>
      {loadFailed && <Notice tone="error">{t('links.mentionedIn.loadFailed')}</Notice>}
      {mentions?.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('links.mentionedIn.none')}</p>
      )}
      {mentions !== undefined && mentions.length > 0 && (
        <ul className={inlineListClassName} data-testid="atlas-mentions">
          {mentions.map((mention) => (
            <li key={`${mention.kind}-${mention.ref}`} className={inlineItemClassName}>
              <Link to={itemAddress(slug, mention)} className="text-link break-words underline">
                {mention.title.trim() === '' ? t('chapterPlan.untitled') : mention.title}
              </Link>{' '}
              <span className="text-ink-muted">{t(`links.mentionedIn.kinds.${mention.kind}`)}</span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
