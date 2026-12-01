/**
 * Adds the writing guides' interface text (the "guides" namespace) to the translations when a
 * Guides page first renders (bundle GUIDES, story GUIDES-2).
 *
 * Why not with the rest: the Guides pages load only when opened, so their words stay out of every
 * other page's first download (the same pattern as the hub's texts). The guides' own words come
 * from the CMS (CLAUDE.md rule 4); this namespace holds only the labels around them.
 * Who calls it: the components in src/features/guides/components, through useGuidesTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishGuides from '@/locales/en/guides.json';
import romanianGuides from '@/locales/ro/guides.json';

const guidesTranslations = createNamespaceTranslations('guides', romanianGuides, englishGuides);

/**
 * useTranslation('guides'), after making sure the texts are registered.
 *
 * @returns what useTranslation('guides') returns: t and the i18n instance
 */
export const useGuidesTranslation = guidesTranslations.useNamespaceTranslation;
