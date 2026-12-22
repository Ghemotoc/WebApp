/**
 * Adds the text of a shared link's screens (the "sharedLink" namespace: the teaser, the "No preview"
 * notice and the words of link previews) to the translations when one of them first renders
 * (S1-E4-04; moved out of the reading namespace in FOOTER-SEO-1).
 *
 * Why not with the rest: the reading namespace is in every chapter's first download, but these
 * words only show to visitors who opened a shared link, so they travel with those screens. That
 * made room in the reader's script budget (e2e/reader-performance.spec.ts) for the work's credit
 * under the chapter title.
 * Who calls it: TeaserPage, TeaserStoryCard, SignUpPrompt and NoPreviewNotice, through
 * useSharedLinkTranslation(). The server reads the locale files itself (server/link-preview.ts).
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishSharedLink from '@/locales/en/sharedLink.json';
import romanianSharedLink from '@/locales/ro/sharedLink.json';

/**
 * The translation hook for the shared link's screens: registers the texts first, then reads them.
 *
 * @returns useTranslation('sharedLink')
 */
export const useSharedLinkTranslation = createNamespaceTranslations(
  'sharedLink',
  romanianSharedLink,
  englishSharedLink,
).useNamespaceTranslation;
