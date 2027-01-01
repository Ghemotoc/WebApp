/**
 * Adds the words of a guide's contents bar (the "guidePage" namespace) when the bar first renders
 * (story S1-E11-123). They stand apart from guides.json, whose words the apps show too, because
 * only the website has this bar.
 *
 * Who calls it: GuideContentsBar, through the hook. What it calls: src/lib/namespace-translations.ts.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishText from '@/locales/en/guidePage.json';
import romanianText from '@/locales/ro/guidePage.json';

const guidePageTranslations = createNamespaceTranslations('guidePage', romanianText, englishText);

/** The translation hook for the bar: registers the texts first, then reads them. */
export const useGuidePageTranslation = guidePageTranslations.useNamespaceTranslation;
