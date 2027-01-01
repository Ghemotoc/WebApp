/**
 * Adds the names of the forum and space icons (the "forumIcons" namespace) when the first icon
 * choice renders (story S1-E20-28). Only the forms that choose an icon need them.
 * Who calls it: IconChoice, through the hook.
 * What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/forumIcons.json';
import romanianText from '@/locales/ro/forumIcons.json';

const forumIconsTranslations = createNamespaceTranslations('forumIcons', romanianText, englishText);

/**
 * useTranslation('forumIcons'), after making sure the texts are registered.
 *
 * @returns the usual translation helpers for the forumIcons namespace
 */
export const useForumIconsTranslation = forumIconsTranslations.useNamespaceTranslation;
