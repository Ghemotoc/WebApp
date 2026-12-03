/**
 * Adds the staff Guides editor's text (the "guidesAdmin" namespace) to the translations when the
 * page first renders (story GUIDES-4). Only staff open it, so its text stays out of the reader's
 * bundle, as the website editors' text does.
 * Who calls it: GuidesStaffPage, before it renders anything.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishGuidesAdmin from '@/locales/en/guidesAdmin.json';
import romanianGuidesAdmin from '@/locales/ro/guidesAdmin.json';

const guidesAdminTranslations = createNamespaceTranslations(
  'guidesAdmin',
  romanianGuidesAdmin,
  englishGuidesAdmin,
);

/**
 * Registers the editor's texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerGuidesAdminTranslations = guidesAdminTranslations.register;
