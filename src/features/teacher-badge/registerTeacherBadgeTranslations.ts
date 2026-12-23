/**
 * Adds the text of the Teacher badge (the "teacherBadge" namespace) to the translations when one of
 * its screens first renders (S1-E2-11; moved out of the account namespace in FOOTER-SEO-1).
 *
 * Why not with the rest: the account namespace is in every page's first download, the chapter
 * reader's included, but these words only show in Settings, the confirm page and the profile's
 * pill, so they travel with those screens. That made room in the reader's script budget
 * (e2e/reader-performance.spec.ts) for the footer's new closing lines.
 * Who calls it: every component in this folder, through useTeacherBadgeTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishTeacherBadge from '@/locales/en/teacherBadge.json';
import romanianTeacherBadge from '@/locales/ro/teacherBadge.json';

const teacherBadgeTranslations = createNamespaceTranslations(
  'teacherBadge',
  romanianTeacherBadge,
  englishTeacherBadge,
);

/**
 * Registers the texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerTeacherBadgeTranslations = teacherBadgeTranslations.register;

/**
 * The translation hook for this folder: registers the texts first, then reads them.
 *
 * @returns useTranslation('teacherBadge')
 */
export const useTeacherBadgeTranslation = teacherBadgeTranslations.useNamespaceTranslation;
