/**
 * Adds the relationship map's own words (the "castMap" namespace) when the map first renders
 * (story S1-E17-39). They stand apart from atlas.json, because the map with faces is the website's
 * own: the apps draw their map another way.
 *
 * Who calls it: RelationshipMap and CastCard, through the hook. What it calls:
 * src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/castMap.json';
import romanianText from '@/locales/ro/castMap.json';

const castMapTranslations = createNamespaceTranslations('castMap', romanianText, englishText);

/** The translation hook for the map: registers the texts first, then reads them. */
export const useCastMapTranslation = castMapTranslations.useNamespaceTranslation;
