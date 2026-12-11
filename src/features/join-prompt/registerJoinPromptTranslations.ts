/**
 * Adds the text of the join prompt for visitors (the "joinPrompt" namespace, board A19) when the
 * dialog first renders.
 *
 * Why not with the rest: the prompt loads in its own chunk, only for visitors who aren't logged
 * in, so its text stays out of every member's first download. Staff can still override every line
 * from Interface text (S1-E11-18).
 * Who calls it: JoinPromptDialog, through useJoinPromptTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishJoinPrompt from '@/locales/en/joinPrompt.json';
import romanianJoinPrompt from '@/locales/ro/joinPrompt.json';

const joinPromptTranslations = createNamespaceTranslations(
  'joinPrompt',
  romanianJoinPrompt,
  englishJoinPrompt,
);

/**
 * useTranslation('joinPrompt'), after making sure the texts are registered.
 *
 * @returns what useTranslation('joinPrompt') returns: t and the i18n instance
 */
export const useJoinPromptTranslation = joinPromptTranslations.useNamespaceTranslation;
