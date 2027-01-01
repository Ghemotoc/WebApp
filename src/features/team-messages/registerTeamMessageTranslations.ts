/**
 * Adds the words around a message from the team (the "teamMessage" namespace) to the translations
 * when its panel first renders (story S1-E10-41).
 *
 * Why not with the rest: few members ever open one, so the words travel with the panel.
 * Who calls it: TeamMessagePanel, through useTeamMessageTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishTeamMessage from '@/locales/en/teamMessage.json';
import romanianTeamMessage from '@/locales/ro/teamMessage.json';

const teamMessageTranslations = createNamespaceTranslations(
  'teamMessage',
  romanianTeamMessage,
  englishTeamMessage,
);

/**
 * The translation hook for this folder: registers the words first, then reads them.
 *
 * @returns useTranslation('teamMessage')
 */
export const useTeamMessageTranslation = teamMessageTranslations.useNamespaceTranslation;
