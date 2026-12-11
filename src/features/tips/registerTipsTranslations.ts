/**
 * Adds the text of the tips for new members (the "tips" namespace, keys onboarding.homeTips and
 * onboarding.hints, as the brief names them) when a tip first renders (board A16).
 *
 * Why not with the rest: the tips load in their own chunk, only for signed-in members, so their
 * text stays out of every visitor's first download. Staff can still override every line from
 * Interface text (S1-E11-18).
 * Who calls it: HomeTips and MemberHint, through useTipsTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishTips from '@/locales/en/tips.json';
import romanianTips from '@/locales/ro/tips.json';

const tipsTranslations = createNamespaceTranslations('tips', romanianTips, englishTips);

/**
 * useTranslation('tips'), after making sure the texts are registered.
 *
 * @returns what useTranslation('tips') returns: t and the i18n instance
 */
export const useTipsTranslation = tipsTranslations.useNamespaceTranslation;
