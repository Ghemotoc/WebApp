/**
 * DeletionEffectsList: what a deletion takes besides the account, in the delete dialog (story
 * S1-E13-16).
 *
 * Forum posts stay; a class the person teaches and a space they own lose their owner; an entry in a
 * contest still open goes. Only the lines that are true for this account show, so most people read
 * one. When the counts can't be read, the lines about other people say so in general words.
 * Who shows it: DeleteAccountDialog. What it calls: useDeletionEffects.
 */
import { useDeletionEffects } from '../hooks/useDeleteAccountNow';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

/**
 * Renders the lines.
 *
 * @param props.canDeleteNow - whether Delete now is on; the counts come with it
 * @returns a list of short lines
 */
export function DeletionEffectsList({ canDeleteNow }: { canDeleteNow: boolean }) {
  const { t } = useAccountDeletionTranslation();
  const effects = useDeletionEffects(canDeleteNow);
  const counted = effects.data;
  return (
    <ul className="m-0 flex list-none flex-col gap-1 p-0 type-meta text-ink-muted">
      <li>{t('confirm.forumPosts')}</li>
      {counted !== undefined && counted.classes > 0 && (
        <li>{t('confirm.effects.classes', { count: counted.classes })}</li>
      )}
      {counted !== undefined && counted.spaces > 0 && (
        <li>{t('confirm.effects.spaces', { count: counted.spaces })}</li>
      )}
      {counted !== undefined && counted.contestEntries > 0 && (
        <li>{t('confirm.effects.contestEntries', { count: counted.contestEntries })}</li>
      )}
      {effects.isError && <li>{t('confirm.effects.unknown')}</li>}
    </ul>
  );
}
